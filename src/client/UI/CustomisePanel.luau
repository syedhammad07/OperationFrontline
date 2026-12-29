--!strict
-- The Customise page of the home screen (docs/M6_DESIGN.md, Customisation):
-- calling cards, titles, kill effects, gun charms and sight colours (outfits and headgear are on
-- the Soldier page, next to the soldier wearing them). Each tab lists every
-- item of its kind: owned ones can be equipped with a click (clicking an
-- equipped kill effect or charm takes it off); locked ones say how to get
-- them (a level, a career challenge, supply crates or a price in Merits, where a
-- second click buys). The top shows the
-- player's card as others will see it, and picking a kill effect plays it in
-- front of the camera. The server decides every equip (CareerService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Xp = require(ReplicatedStorage.Shared.Progression.Xp)

local CardView = require(script.Parent.CardView)
local ItemSource = require(script.Parent.ItemSource)
local KillEffects = require(script.Parent.Parent.Effects.KillEffects)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local UiKit = require(script.Parent.UiKit)

local CustomisePanel = {}

type Tab = { kind: Catalog.Kind, label: string, field: string }

local TABS: { Tab } = {
	{ kind = "Card", label = "Cards", field = "card" },
	{ kind = "Title", label = "Titles", field = "title" },
	{ kind = "KillEffect", label = "Kill effects", field = "killEffect" },
	{ kind = "Charm", label = "Charms", field = "charm" },
	{ kind = "Sight", label = "Sight colours", field = "sight" },
}
local RARITY_COLOURS: { [string]: Color3 } = {
	Common = Color3.fromRGB(200, 200, 195),
	Rare = Color3.fromRGB(90, 160, 255),
	Epic = Color3.fromRGB(190, 120, 255),
	Legendary = Color3.fromRGB(255, 200, 60),
}
local RARITY_ORDER: { [string]: number } = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }
local CELL = Vector2.new(170, 62)
local EFFECT_PREVIEW_DISTANCE = 12

local current: Tab = TABS[1]
local preview: Frame
local grid: ScrollingFrame
local statusLabel: TextLabel
local tabButtons: { [string]: TextButton } = {}
local equipRemote: RemoteEvent
local buyRemote: RemoteEvent
local confirming: string? = nil -- the priced item clicked once

local function itemsOf(kind: Catalog.Kind): { Catalog.Item }
	local list = {}
	for _, item in Catalog.all() do
		if item.kind == kind then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a: Catalog.Item, b: Catalog.Item): boolean
		if RARITY_ORDER[a.rarity] ~= RARITY_ORDER[b.rarity] then
			return RARITY_ORDER[a.rarity] < RARITY_ORDER[b.rarity]
		end
		return a.displayName < b.displayName
	end)
	return list
end

local function equippedId(field: string): string
	local equipped = ProfileClient.get().equipped :: any
	return equipped[field] or ""
end

local function redrawPreview()
	for _, child in preview:GetChildren() do
		child:Destroy()
	end
	local profile = ProfileClient.get()
	CardView.render(preview, {
		cardId = profile.equipped.card,
		titleId = profile.equipped.title,
		name = Players.LocalPlayer.DisplayName,
		level = (Xp.levelFor(profile.xp)),
	})
end

local function playEffectPreview(effectId: string)
	local camera = Workspace.CurrentCamera
	if camera then
		local spot = camera.CFrame.Position + camera.CFrame.LookVector * EFFECT_PREVIEW_DISTANCE
		KillEffects.play(effectId, spot - Vector3.new(0, 2, 0))
	end
end

-- A priced item: the first click says what it costs, the second buys it.
local function onPricedClicked(item: Catalog.Item, price: number)
	local name = UiKit.escape(item.displayName)
	local short = price - ProfileClient.get().merits
	if short > 0 then
		confirming = nil
		statusLabel.Text =
			`{name} costs {UiKit.thousands(price)} Merits. You need {UiKit.thousands(short)} more.`
	elseif confirming ~= item.id then
		confirming = item.id
		statusLabel.Text = `Click {name} again to buy it for {UiKit.thousands(price)} Merits.`
	else
		confirming = nil
		buyRemote:FireServer(item.kind, item.id)
		statusLabel.Text = `Buying {name}`
	end
end

local function onItemClicked(item: Catalog.Item, owned: boolean, equipped: boolean)
	if not owned and item.price then
		onPricedClicked(item, item.price)
		return
	end
	confirming = nil
	if not owned then
		statusLabel.Text = `{UiKit.escape(item.displayName)}: {UiKit.escape(ItemSource.describe(item))}`
		return
	end
	if item.kind == "KillEffect" then
		playEffectPreview(item.id)
	end
	local id = item.id
	if equipped then
		if not Catalog.OPTIONAL_KINDS[item.kind] then
			return
		end
		id = "" -- take it off
	end
	equipRemote:FireServer(item.kind, id)
	statusLabel.Text = if id == ""
		then `Took off {UiKit.escape(item.displayName)}`
		else `Equipped {UiKit.escape(item.displayName)}`
end

local function cell(item: Catalog.Item, order: number, owned: boolean, equipped: boolean)
	local button = UiKit.button(grid, item.id, UDim2.fromOffset(CELL.X, CELL.Y), UDim2.new(), function()
		onItemClicked(item, owned, equipped)
	end)
	button.LayoutOrder = order
	button.Text = ""
	button.BackgroundTransparency = if owned then 0.1 else 0.55
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = if equipped then 2 else 1
	stroke.Color = if equipped then UiKit.ACCENT else RARITY_COLOURS[item.rarity]
	stroke.Transparency = if equipped then 0 else 0.5
	stroke.Parent = button
	local swatch = item.colors.a or item.colors.main or item.colors.text
	if swatch then
		local chip = Instance.new("Frame")
		chip.BorderSizePixel = 0
		chip.BackgroundColor3 = Color3.fromRGB(swatch[1], swatch[2], swatch[3])
		chip.Size = UDim2.new(0, 6, 1, -12)
		chip.Position = UDim2.fromOffset(6, 6)
		chip.Parent = button
	end
	local name = UiKit.text(
		button,
		"Name",
		UDim2.new(1, -22, 0, 20),
		UDim2.fromOffset(18, 6),
		15,
		Enum.TextXAlignment.Left
	)
	name.Font = UiKit.FONT_BOLD
	name.TextColor3 = RARITY_COLOURS[item.rarity]
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = UiKit.escape(if item.kind == "Title" and item.text then item.text else item.displayName)
	local state = UiKit.text(
		button,
		"State",
		UDim2.new(1, -22, 0, 18),
		UDim2.fromOffset(18, 32),
		12,
		Enum.TextXAlignment.Left
	)
	state.TextColor3 = if equipped then UiKit.ACCENT else UiKit.MUTED
	state.Text = if equipped
		then "✓ Equipped"
		elseif owned then item.rarity
		elseif item.price then `Buy for {UiKit.thousands(item.price)} Merits`
		else `🔒 {UiKit.escape(ItemSource.describe(item))}`
	state.TextTruncate = Enum.TextTruncate.AtEnd
end

local function redrawGrid()
	for _, child in grid:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
	local profile = ProfileClient.get()
	local wearing = equippedId(current.field)
	for order, item in itemsOf(current.kind) do
		local owned = Career.owns(profile, Catalog.key(item.kind, item.id))
		cell(item, order, owned, wearing == item.id)
	end
	for _, tab in TABS do
		local button = tabButtons[tab.kind]
		if button then
			UiKit.setTab(button, tab.kind == current.kind)
		end
	end
end

local function redraw()
	redrawPreview()
	redrawGrid()
end

function CustomisePanel.showTab(kind: string)
	for _, tab in TABS do
		if tab.kind == kind then
			current = tab
			confirming = nil
			redrawGrid()
		end
	end
end

-- Builds the page inside `parent` (fills it).
function CustomisePanel.build(parent: Frame)
	equipRemote = Remotes.event("EquipCosmetic")
	buyRemote = Remotes.event("BuyCosmetic")
	buyRemote.OnClientEvent:Connect(function(ok: unknown, message: unknown)
		statusLabel.Text = if ok == true
			then "Bought. It's on your sights now."
			else `Not bought: {UiKit.escape(tostring(message or "try again"))}`
	end)
	preview = Instance.new("Frame")
	preview.Name = "Preview"
	preview.BackgroundTransparency = 1
	preview.Size = UDim2.fromOffset(360, 84)
	preview.Parent = parent
	statusLabel = UiKit.text(
		parent,
		"Status",
		UDim2.new(1, -376, 0, 40),
		UDim2.fromOffset(376, 22),
		14,
		Enum.TextXAlignment.Left
	)
	statusLabel.TextWrapped = true
	statusLabel.Text = "Click an item you own to equip it."
	local x = 0
	for _, tab in TABS do
		local button = UiKit.button(
			parent,
			`Tab{tab.kind}`,
			UDim2.fromOffset(132, 30),
			UDim2.fromOffset(x, 96),
			function()
				CustomisePanel.showTab(tab.kind)
			end
		)
		button.Text = tab.label
		tabButtons[tab.kind] = button
		x += 138
	end
	grid = Instance.new("ScrollingFrame")
	grid.Name = "Items"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.Position = UDim2.fromOffset(0, 134)
	grid.Size = UDim2.new(1, 0, 1, -134)
	grid.ScrollBarThickness = 6
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new()
	grid.Parent = parent
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(CELL.X, CELL.Y)
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	ProfileClient.onChanged(function()
		if parent.Visible then
			redraw()
		end
	end)
	parent:GetPropertyChangedSignal("Visible"):Connect(function()
		if parent.Visible then
			redraw()
		end
	end)
	redraw()
end

return CustomisePanel
