--!strict
-- Temporary loadout picker until the M6 loadout screen: opens on death and
-- with B. Three columns:
--   * every gun by slot in a scrolling list; a gun not yet unlocked shows the
--     level it unlocks at and its Merit price, and clicking it asks the server
--     to unlock it early (docs/M5_DESIGN.md); an unlocked gun is chosen with
--     ChooseWeapon for the next spawn (LoadoutPrimary / LoadoutSecondary);
--   * attachments for the gun being edited: one button per slot cycles
--     through what fits and is unlocked at that gun's weapon level, and sends
--     ChooseAttachments; the weapon level and a stat comparison are shown;
--   * cosmetics, challenges and crates (CareerPanel).
-- The server checks every choice again; this screen only reads and asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local Career = require(ReplicatedStorage.Shared.Progression.Career)
local CareerPanel = require(script.Parent.CareerPanel)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)
local Unlocks = require(ReplicatedStorage.Shared.Progression.Unlocks)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local WeaponPicker = {}

local LIST_WIDTH = 300
local ROW_HEIGHT = 32
local COLUMN_WIDTH = 232
local SLOT_ROW = 32
local PANEL_SIZE = Vector2.new(830, 580)
local PANEL_TOP = 76 -- just under the score bar
local COUNTDOWN_CLEARANCE = 110 -- the respawn countdown and save banner below
local SMALL_SCREEN = 560 -- shorter than this, the panel takes the whole height and scrolls
local SMALL_MARGIN = 6
local LEAST_SCALE = 0.7 -- below this the text is too small to read

type Row = { button: TextButton, id: string, slot: string, name: string }

local player = Players.LocalPlayer
local gui: ScreenGui
local rows: { Row } = {}
local editing: "Primary" | "Secondary" = "Primary"
local slotButtons: { [string]: TextButton } = {}
local tabButton: TextButton
local levelLine: TextLabel
local statLine: TextLabel
local headerLine: TextLabel
local attachmentRemote: RemoteEvent
local unlockRemote: RemoteEvent

local function editingId(): string?
	local id = player:GetAttribute(`Loadout{editing}`)
	return if typeof(id) == "string" and Registry.get(id) then id else nil
end

local function chosenAttachments(id: string): { string }
	local text = player:GetAttribute(`AttChosen_{id}`)
	return if typeof(text) == "string" then Attachments.decode(text) else {}
end

local function inSlot(ids: { string }, slot: string): string?
	for _, attachmentId in ids do
		local attachment = Attachments.get(attachmentId)
		if attachment and attachment.slot == slot then
			return attachmentId
		end
	end
	return nil
end

local function thousands(value: number): string
	local text = tostring(math.floor(value))
	local out = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end

local function describe(base: WeaponConfig.Config, fitted: WeaponConfig.Config): string
	local function pair(label: string, before: number, after: number, format: string): string
		if math.abs(before - after) < 1e-6 then
			return `{label} {string.format(format, before)}`
		end
		return `{label} {string.format(format, before)}→<b>{string.format(format, after)}</b>`
	end
	return table.concat({
		pair("Damage", base.damage.maxDamage, fitted.damage.maxDamage, "%.0f"),
		pair("ADS", base.adsSeconds, fitted.adsSeconds, "%.2fs"),
		pair("Speed", base.moveSpeedMultiplier, fitted.moveSpeedMultiplier, "%.2f"),
		pair("Recoil", base.recoil.verticalDegrees, fitted.recoil.verticalDegrees, "%.2f°"),
		pair("Range", base.damage.falloffStart, fitted.damage.falloffStart, "%.0f"),
		pair("Mag", base.magazineSize, fitted.magazineSize, "%d"),
	}, "  ·  ")
end

-- Attachment ids for one slot of this gun that its weapon level has unlocked.
local function unlockedOptions(
	id: string,
	base: WeaponConfig.Config,
	slot: Attachments.Slot
): ({ string }, number)
	local all = {}
	for _, attachment in Attachments.allowedFor(base)[slot] or {} do
		table.insert(all, attachment.id)
	end
	local open = ProfileClient.allowedAttachments(id, all)
	return open, #all - #open
end

local function refreshAttachments()
	local id = editingId()
	local base = id and Registry.get(id)
	tabButton.Text = `Editing: {if base then base.displayName else "—"}  (switch)`
	if not id or not base then
		return
	end
	local profile = ProfileClient.get()
	local xp = Career.weaponXp(profile, id)
	local level, into, needed = Unlocks.weaponLevelFor(xp)
	levelLine.Text = if needed > 0
		then `Weapon level <b>{level}</b>  ·  {into}/{needed} XP  ·  {Profile.weapon(profile, id).kills} kills`
		else `Weapon level <b>{level}</b> (max)  ·  {Profile.weapon(profile, id).kills} kills`
	local ids = chosenAttachments(id)
	for _, slot in Attachments.SLOTS do
		local button = slotButtons[slot]
		local current = inSlot(ids, slot)
		local attachment = current and Attachments.get(current)
		local open, locked = unlockedOptions(id, base, slot)
		local lockedNote = if locked > 0 then `  <font color="#a0a09b">+{locked} locked</font>` else ""
		local name = if attachment then attachment.displayName elseif #open > 0 then "None" else "—"
		button.Text = `{slot}: {name}{lockedNote}`
		button.TextColor3 = if attachment then UiKit.ACCENT elseif #open > 0 then UiKit.TEXT else UiKit.MUTED
	end
	local fitted = Attachments.build(base, ids)
	statLine.Text = if fitted then describe(base, fitted) else ""
end

-- Moves one slot to its next unlocked option that fits with the others.
local function cycle(slot: Attachments.Slot)
	local id = editingId()
	local base = id and Registry.get(id)
	if not id or not base then
		return
	end
	local ids = chosenAttachments(id)
	local current = inSlot(ids, slot)
	local others: { string } = {}
	for _, attachmentId in ids do
		if attachmentId ~= current then
			table.insert(others, attachmentId)
		end
	end
	local options: { string } = { "" } -- "" is the empty slot
	for _, attachmentId in (unlockedOptions(id, base, slot)) do
		table.insert(options, attachmentId)
	end
	local start = table.find(options, current or "") or 1
	for step = 1, #options do
		local option = options[(start - 1 + step) % #options + 1]
		local candidate = table.clone(others)
		if option ~= "" then
			table.insert(candidate, option)
		end
		if Attachments.build(base, candidate) then
			attachmentRemote:FireServer(id, candidate)
			return
		end
	end
	CareerPanel.status("No other option fits with what's fitted")
end

local function refreshRows()
	local profile = ProfileClient.get()
	for _, row in rows do
		local chosen = player:GetAttribute(`Loadout{row.slot}`) == row.id
		if ProfileClient.canUseWeapon(row.id) then
			row.button.Text = (if chosen then "✓ " else "") .. row.name
			row.button.TextColor3 = if chosen then UiKit.ACCENT else UiKit.TEXT
		else
			local level = Unlocks.levelFor(row.id) or 0
			local price = Unlocks.meritPrice(row.id) or 0
			local affordable = profile.merits >= price
			row.button.Text =
				`🔒 {row.name}  <font color="#a0a09b">Lv {level} · {thousands(price)} Merits</font>`
			row.button.TextColor3 = if affordable then UiKit.TEXT else UiKit.MUTED
		end
	end
	local level = Career.level(profile)
	headerLine.Text =
		`Level <b>{level}</b>  ·  <b>{thousands(profile.merits)}</b> Merits  ·  {profile.crates} crates`
end

local function refresh()
	refreshRows()
	refreshAttachments()
	CareerPanel.refresh()
end

local toggleListeners: { (open: boolean) -> () } = {}

local function setOpen(open: boolean)
	local changed = gui.Enabled ~= open
	gui.Enabled = open
	if open then
		refresh()
	end
	if changed then
		for _, listener in toggleListeners do
			task.spawn(listener, open)
		end
	end
end

-- Opens or closes the picker (the home screen's Loadout button).
function WeaponPicker.setOpen(open: boolean)
	setOpen(open)
end

-- Called with true/false whenever the picker opens or closes.
function WeaponPicker.onToggle(listener: (open: boolean) -> ())
	table.insert(toggleListeners, listener)
end

local function onRowClicked(row: Row, chooseRemote: RemoteEvent)
	if ProfileClient.canUseWeapon(row.id) then
		chooseRemote:FireServer(row.slot, row.id)
	else
		unlockRemote:FireServer(row.id)
	end
end

-- Fits the panel to the screen's width, leaving room below for the respawn
-- countdown (MatchHud). What does not fit in the height scrolls: shrinking it
-- all to fit made the text about 6 pixels tall on a phone (B-26).
local function fitToScreen(panel: Frame)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function update()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local view = camera.ViewportSize
		local small = view.Y < SMALL_SCREEN
		local top = if small then SMALL_MARGIN else PANEL_TOP
		local room = view.Y - top - (if small then SMALL_MARGIN else COUNTDOWN_CLEARANCE)
		local wide = math.min(1, (view.X - 32) / PANEL_SIZE.X)
		-- As large as the width allows, but no taller than needed to show it all.
		scale.Scale = math.clamp(math.min(wide, math.max(room / PANEL_SIZE.Y, LEAST_SCALE)), 0.4, 1)
		panel.Position = UDim2.new(0.5, 0, 0, top)
		panel.Size = UDim2.fromOffset(PANEL_SIZE.X, math.min(PANEL_SIZE.Y, room / scale.Scale))
	end
	update()
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(update)
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
end

local function heading(parent: Instance, text: string, order: number)
	local label = UiKit.text(parent, `Heading{order}`, UDim2.new(1, -8, 0, 22), UDim2.new(), 14)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = `<b>{text}</b>`
	label.LayoutOrder = order
end

local function buildList(panel: Instance)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Weapons"
	list.Size = UDim2.fromOffset(LIST_WIDTH, 440)
	list.Position = UDim2.fromOffset(16, 64)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local chooseRemote = Remotes.event("ChooseWeapon")
	heading(list, "PRIMARY", 0)
	heading(list, "SECONDARY", 1000)
	for _, config in Registry.all() do
		local slot = config.slot
		local unlockLevel = Unlocks.levelFor(config.id) or 0
		local row: Row = { button = nil :: any, id = config.id, slot = slot, name = config.displayName }
		local button = UiKit.button(list, config.id, UDim2.new(1, -10, 0, ROW_HEIGHT), UDim2.new(), function()
			onRowClicked(row, chooseRemote)
		end)
		button.RichText = true
		button.TextSize = 15
		button.TextXAlignment = Enum.TextXAlignment.Left
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 10)
		padding.Parent = button
		-- Ordered by slot, then by the level each gun unlocks at.
		button.LayoutOrder = (if slot == "Primary" then 0 else 1000) + 1 + unlockLevel
		row.button = button
		table.insert(rows, row)
	end
end

local function buildAttachments(panel: Instance)
	local x = 16 + LIST_WIDTH + 16
	local title =
		UiKit.text(panel, "AttachmentsTitle", UDim2.fromOffset(COLUMN_WIDTH, 24), UDim2.fromOffset(x, 40), 16)
	title.Text = "<b>ATTACHMENTS</b>"
	tabButton = UiKit.button(
		panel,
		"EditTab",
		UDim2.fromOffset(COLUMN_WIDTH, 30),
		UDim2.fromOffset(x, 66),
		function()
			editing = if editing == "Primary" then "Secondary" else "Primary"
			refreshAttachments()
			CareerPanel.refresh()
		end
	)
	tabButton.TextSize = 14
	levelLine =
		UiKit.text(panel, "WeaponLevel", UDim2.fromOffset(COLUMN_WIDTH, 20), UDim2.fromOffset(x, 100), 14)
	for index, slot in Attachments.SLOTS do
		local button = UiKit.button(
			panel,
			`Slot{slot}`,
			UDim2.fromOffset(COLUMN_WIDTH, 28),
			UDim2.fromOffset(x, 92 + index * SLOT_ROW),
			function()
				cycle(slot)
			end
		)
		button.RichText = true
		button.TextSize = 14
		slotButtons[slot] = button
	end
	local note = UiKit.text(
		panel,
		"AttachmentNote",
		UDim2.fromOffset(COLUMN_WIDTH, 44),
		UDim2.fromOffset(x, 92 + (#Attachments.SLOTS + 1) * SLOT_ROW),
		13
	)
	note.TextWrapped = true
	note.Text =
		`<font color="#a0a09b">Up to {Attachments.MAX_GAMEPLAY} fitted. Kills with this gun raise its weapon level and unlock more.</font>`
end

function WeaponPicker.start()
	gui = UiKit.menuScreen("WeaponPicker", 25)
	gui.Enabled = false
	local panel = UiKit.panel(
		gui,
		"Panel",
		UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y),
		UDim2.new(0.5, 0, 0, PANEL_TOP),
		Vector2.new(0.5, 0)
	)
	fitToScreen(panel)
	local page = Instance.new("ScrollingFrame")
	page.Name = "Page"
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Position = UDim2.fromOffset(0, 40)
	page.Size = UDim2.new(1, 0, 1, -40)
	page.CanvasSize = UDim2.fromOffset(0, PANEL_SIZE.Y - 40)
	page.ScrollBarThickness = 6
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.Parent = panel
	local content = Instance.new("Frame") -- keeps the panel's own coordinates
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromOffset(0, -40)
	content.Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y)
	content.Parent = page
	local close = UiKit.button(panel, "Close", UDim2.fromOffset(110, 30), UDim2.new(1, -122, 0, 6), function()
		setOpen(false)
	end)
	close.Text = "◀ BACK"
	local title = UiKit.text(panel, "Title", UDim2.fromOffset(400, 28), UDim2.fromOffset(16, 8), 20)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = '<b>LOADOUT</b>  <font color="#a0a09b">(from your next spawn)</font>'
	headerLine = UiKit.text(panel, "Header", UDim2.fromOffset(330, 28), UDim2.new(1, -464, 0, 8), 16)
	headerLine.TextXAlignment = Enum.TextXAlignment.Right
	local listTitle =
		UiKit.text(content, "ListTitle", UDim2.fromOffset(LIST_WIDTH, 22), UDim2.fromOffset(16, 40), 14)
	listTitle.TextXAlignment = Enum.TextXAlignment.Left
	listTitle.Text = '<font color="#a0a09b">A new gun every level, or early with Merits.</font>'
	attachmentRemote = Remotes.event("ChooseAttachments")
	unlockRemote = Remotes.event("UnlockWeapon")
	buildList(content)
	buildAttachments(content)
	CareerPanel.build(content, UDim2.fromOffset(16 + LIST_WIDTH + 16 + COLUMN_WIDTH + 16, 40), editingId)
	statLine = UiKit.text(content, "Stats", UDim2.new(1, -32, 0, 36), UDim2.new(0, 16, 1, -46), 15)
	statLine.TextWrapped = true
	unlockRemote.OnClientEvent:Connect(function(weaponId: unknown, ok: unknown, message: unknown)
		local config = if typeof(weaponId) == "string" then Registry.get(weaponId) else nil
		local name = if config then config.displayName else "that gun"
		CareerPanel.status(
			if ok == true
				then `Unlocked {UiKit.escape(name)}`
				else UiKit.escape(if typeof(message) == "string" then message else "couldn't unlock")
		)
	end)
	ProfileClient.onChanged(function()
		if gui.Enabled then
			refreshRows()
			refreshAttachments()
		end
	end)
	player.AttributeChanged:Connect(function(name: string)
		if string.sub(name, 1, 10) == "AttChosen_" then
			refreshAttachments()
		end
	end)
	player:GetAttributeChangedSignal("LoadoutPrimary"):Connect(refresh)
	player:GetAttributeChangedSignal("LoadoutSecondary"):Connect(refresh)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then
			setOpen(not gui.Enabled)
		end
	end)
	-- Closed on spawning; Killcam opens it after a death.
	player.CharacterAdded:Connect(function()
		setOpen(false)
	end)
end

return WeaponPicker
