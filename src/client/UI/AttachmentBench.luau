--!strict
-- The attachment half of the loadout screen. The seven slots sit under the big
-- preview; the chosen slot's options fill the left column, each with a picture
-- of the part, what it really does to the gun, and why it can't be fitted if
-- it can't. Picking one only tries it on: WeaponPicker owns the try-out list
-- and sends it to the server when the player confirms.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local GunModel = require(script.Parent.Parent.Weapons.GunModel)
local GunPreview = require(script.Parent.GunPreview)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local UiKit = require(script.Parent.UiKit)
local WeaponStats = require(ReplicatedStorage.Shared.Weapons.WeaponStats)

local AttachmentBench = {}

export type View = {
	id: string, -- the gun
	draft: { string }, -- what is being tried on
	saved: { string }, -- what the server has
	unlocked: (attachment: string) -> boolean,
}
local SHORT_REASON = 28 -- letters that fit on a card in one line

type SlotView = { button: TextButton, outline: UIStroke, fitted: TextLabel }

local PICTURE = Vector2.new(74, 56)
local LINE = 15
local ROUND = { brass = Color3.fromRGB(196, 152, 72), shell = Color3.fromRGB(150, 40, 34) }
local TIPS: { [string]: Color3 } = {
	Penetrator = Color3.fromRGB(70, 74, 80),
	HollowPoint = Color3.fromRGB(176, 104, 66),
	Subsonic = Color3.fromRGB(70, 110, 170),
	Overpressure = Color3.fromRGB(186, 58, 44),
}

local slotViews: { [string]: SlotView } = {}
local list: ScrollingFrame
local heading: TextLabel
local slot: Attachments.Slot = "Optic"
local shown = "" -- the gun and slot the option cards were made for
local options: { { id: string, button: TextButton, outline: UIStroke, status: TextLabel } } = {}
local onPick: (id: string?) -> ()
local onSlot: (slot: string) -> ()
local current: View?

local function inSlot(ids: { string }, wanted: string): string?
	for _, id in ids do
		local attachment = Attachments.get(id)
		if attachment and attachment.slot == wanted then
			return id
		end
	end
	return nil
end

-- `ids` with this slot holding `id` instead (nil empties it).
function AttachmentBench.swapped(ids: { string }, wanted: string, id: string?): { string }
	local out = {}
	for _, other in ids do
		local attachment = Attachments.get(other)
		if attachment and attachment.slot ~= wanted then
			table.insert(out, other)
		end
	end
	if id then
		table.insert(out, id)
	end
	return out
end

function AttachmentBench.slot(): string
	return slot
end

-- A cartridge, since ammunition is not a part you can see on the gun.
local function cartridge(id: string): { GunModel.Built }
	local tip = TIPS[id]
	local function piece(name: string, shape: Enum.PartType, size: Vector3, z: number, color: Color3)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape
		part.Size = size
		part.Color = color
		part.Material = if color == ROUND.shell then Enum.Material.Plastic else Enum.Material.Metal
		part.CFrame = CFrame.new(0, 0, z) * CFrame.Angles(0, math.pi / 2, 0)
		return { part = part, group = "Gun", rest = part.CFrame, color = color } :: GunModel.Built
	end
	if not tip then -- a shotgun shell
		return {
			piece("Base", Enum.PartType.Cylinder, Vector3.new(0.3, 0.52, 0.52), 0.5, ROUND.brass),
			piece("Case", Enum.PartType.Cylinder, Vector3.new(1, 0.48, 0.48), -0.1, ROUND.shell),
		}
	end
	return {
		piece("Rim", Enum.PartType.Cylinder, Vector3.new(0.08, 0.4, 0.4), 0.78, ROUND.brass),
		piece("Case", Enum.PartType.Cylinder, Vector3.new(1.1, 0.36, 0.36), 0.2, ROUND.brass),
		piece("Neck", Enum.PartType.Cylinder, Vector3.new(0.2, 0.26, 0.26), -0.42, ROUND.brass),
		piece("Bullet", Enum.PartType.Cylinder, Vector3.new(0.3, 0.23, 0.23), -0.62, tip),
		piece("Tip", Enum.PartType.Ball, Vector3.new(0.23, 0.23, 0.23), -0.78, tip),
	}
end

local function effectLines(attachment: Attachments.Attachment): { string }
	local lines = {}
	for _, effect in WeaponStats.effects(attachment) do
		local text = UiKit.escape(effect.text)
		if effect.good ~= nil then
			local color = if effect.good then UiKit.GOOD else UiKit.BAD
			text = `<font color="#{color:ToHex()}">{text}</font>`
		end
		table.insert(lines, text)
	end
	return lines
end

local function optionCard(id: string?, title: string, lines: { string }, order: number)
	local pictured = id ~= nil
	local left = if pictured then PICTURE.X + 14 else 10
	local tall = math.max(if pictured then PICTURE.Y + 10 else 44, 28 + #lines * LINE + 20)
	local button = UiKit.button(list, id or "None", UDim2.new(1, -12, 0, tall), UDim2.new(), function()
		onPick(id)
	end)
	button.Text = ""
	button.BackgroundColor3 = UiKit.CARD
	button.LayoutOrder = order
	local function line(name: string, y: number, height: number, size: number): TextLabel
		return UiKit.text(
			button,
			name,
			UDim2.new(1, -left - 4, 0, height),
			UDim2.fromOffset(left, y),
			size,
			Enum.TextXAlignment.Left
		)
	end
	local name = line("OptionName", 4, 22, 16)
	name.Font = UiKit.FONT_DISPLAY
	name.Text = UiKit.escape(title)
	local effects = line("Effects", 26, #lines * LINE, 12)
	effects.TextYAlignment = Enum.TextYAlignment.Top
	effects.Text = table.concat(lines, "\n")
	local status = line("Status", 26 + #lines * LINE, 16, 12)
	table.insert(options, {
		id = id or "",
		button = button,
		outline = UiKit.outline(button),
		status = status,
	})
	if not id then
		return
	end
	local picture =
		GunPreview.slot(button, "Picture", UDim2.fromOffset(PICTURE.X, PICTURE.Y), UDim2.fromOffset(5, 5))
	local gun = if current then current.id else ""
	GunPreview.queue(function()
		if picture.Parent and button.Parent then
			local parts = if slot == "Ammo" then cartridge(id) else GunModel.attachment(gun, id)
			GunPreview.still(picture, parts, PICTURE.X / PICTURE.Y)
		end
	end)
end

local function clearOptions()
	for _, option in options do
		option.button:Destroy()
	end
	table.clear(options)
	shown = ""
end

local function rebuildOptions(view: View)
	clearOptions()
	shown = `{view.id}|{slot}`
	list.CanvasPosition = Vector2.zero
	local base = Registry.get(view.id)
	if not base then
		return
	end
	local allowed = Attachments.allowedFor(base)[slot] or {}
	heading.Text = if #allowed > 0
		then `{slot} <font color="#a0a09b">for the {UiKit.escape(base.displayName)}</font>`
		else `The {UiKit.escape(base.displayName)} takes nothing here`
	if #allowed == 0 then
		return
	end
	optionCard(nil, if slot == "Ammo" then "Standard rounds" else "As it comes", {}, 0)
	for order, attachment in allowed do
		local lines = effectLines(attachment)
		if slot == "Optic" and attachment.zoom == base.adsZoom and next(attachment.mods) == nil then
			table.insert(lines, "Already on this gun")
		end
		optionCard(attachment.id, attachment.displayName, lines, order)
	end
end

-- The same in a few words, for the option's card: picking it says why in full.
local function clashOf(view: View, id: string): string
	local base = Registry.get(view.id)
	for _, other in view.draft do
		local part = Attachments.get(other)
		if base and part and part.slot ~= slot and Attachments.build(base, { id, other }) == nil then
			return `Clashes with the {string.lower(part.slot)}`
		end
	end
	return "Doesn't go with the rest"
end

-- Why this option can't join the others, or nil if it can.
local function problemWith(view: View, id: string): string?
	local base = Registry.get(view.id)
	if not base then
		return "Unknown gun"
	end
	local built, problem = Attachments.build(base, AttachmentBench.swapped(view.draft, slot, id))
	if built then
		return nil
	end
	local text = problem or "It doesn't fit"
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

local function refreshOptions(view: View)
	local fitted = inSlot(view.draft, slot) or ""
	local saved = inSlot(view.saved, slot) or ""
	for _, option in options do
		local chosen = option.id == fitted
		option.outline.Enabled = chosen
		local problem = if option.id == "" or chosen then nil else problemWith(view, option.id)
		local attachment = Attachments.get(option.id)
		local locked = attachment ~= nil and not view.unlocked(option.id)
		option.button.BackgroundTransparency = if problem then 0.6 else 0.1
		if option.id == saved then
			option.status.Text = "✓ Fitted"
			option.status.TextColor3 = UiKit.ACCENT
		elseif locked and attachment then
			option.status.Text = `🔒 Weapon level {attachment.unlockLevel}`
			option.status.TextColor3 = UiKit.MUTED
		elseif problem then
			option.status.Text = if #problem <= SHORT_REASON then problem else clashOf(view, option.id)
			option.status.TextColor3 = UiKit.MUTED
		else
			option.status.Text = if chosen then "Trying it on" else ""
			option.status.TextColor3 = UiKit.TEXT
		end
	end
end

local function refreshSlots(view: View)
	local base = Registry.get(view.id)
	local allowed = if base then Attachments.allowedFor(base) else {}
	for name, slotView in slotViews do
		local id = inSlot(view.draft, name)
		local attachment = id and Attachments.get(id)
		local count = #((allowed :: any)[name] or {})
		slotView.outline.Enabled = name == slot
		slotView.fitted.Text = if attachment
			then UiKit.escape(attachment.displayName)
			elseif count == 0 then "Not on this gun"
			else if count == 1 then "1 option" else `{count} options`
		slotView.fitted.TextColor3 = if attachment then UiKit.ACCENT else UiKit.MUTED
		slotView.button.BackgroundTransparency = if count == 0 then 0.6 else 0.1
	end
end

function AttachmentBench.refresh(view: View)
	current = view
	if shown ~= `{view.id}|{slot}` then
		rebuildOptions(view)
	end
	refreshOptions(view)
	refreshSlots(view)
end

function AttachmentBench.clear()
	clearOptions()
	current = nil
end

-- The slot buttons, laid out in as many rows as the width needs.
function AttachmentBench.buildSlots(parent: Frame): (width: number) -> number
	local grid = Instance.new("UIGridLayout")
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = parent
	for order, name in Attachments.SLOTS do
		local button = UiKit.button(parent, name, UDim2.new(), UDim2.new(), function()
			slot = name
			onSlot(name)
		end)
		button.Text = ""
		button.BackgroundColor3 = UiKit.CARD
		button.LayoutOrder = order
		local label = UiKit.text(button, "SlotName", UDim2.new(1, -8, 0, 20), UDim2.fromOffset(4, 3), 15)
		label.Font = UiKit.FONT_DISPLAY
		label.Text = name
		local fitted = UiKit.text(button, "Fitted", UDim2.new(1, -8, 0, 16), UDim2.fromOffset(4, 23), 12)
		fitted.TextTruncate = Enum.TextTruncate.AtEnd
		slotViews[name] = { button = button, outline = UiKit.outline(button), fitted = fitted }
	end
	-- Fits the cells to `width`; returns the height they need.
	return function(width: number): number
		local columns = if width >= 700 then 7 else 4
		local cell = math.floor((width - (columns - 1) * 6) / columns)
		grid.CellSize = UDim2.fromOffset(cell, 44)
		local rows = math.ceil(#Attachments.SLOTS / columns)
		return rows * 44 + (rows - 1) * 6
	end
end

function AttachmentBench.build(parent: Frame, pick: (id: string?) -> (), slotChosen: (slot: string) -> ())
	onPick, onSlot = pick, slotChosen
	heading =
		UiKit.text(parent, "SlotHeading", UDim2.new(1, 0, 0, 28), UDim2.new(), 18, Enum.TextXAlignment.Left)
	heading.Font = UiKit.FONT_DISPLAY
	list = Instance.new("ScrollingFrame")
	list.Name = "Options"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, 32)
	list.Size = UDim2.new(1, 0, 1, -32)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 5
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = parent
	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, 6)
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Parent = list
	local edge = Instance.new("UIPadding")
	edge.PaddingLeft, edge.PaddingTop, edge.PaddingBottom = UDim.new(0, 2), UDim.new(0, 2), UDim.new(0, 2)
	edge.Parent = list
end

return AttachmentBench
