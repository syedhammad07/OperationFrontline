--!strict
-- The loadout screen: opens on death, with B, and from the home screen. The
-- gun being looked at turns in the middle, its real numbers are on the right,
-- and the left column changes with the job in hand:
--   * Guns: every gun by category (WeaponCards). Looking is free; "Equip"
--     sends ChooseWeapon for the next spawn, and a locked gun can be unlocked
--     early with Merits (docs/M5_DESIGN.md);
--   * Attachments: try parts on the gun and compare before "Fit these" sends
--     ChooseAttachments (AttachmentBench);
--   * Skins and crates: cosmetics, challenges and crates (CareerPanel).
-- The server checks every choice again; this screen only reads and asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AttachmentBench = require(script.Parent.AttachmentBench)
local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local Career = require(ReplicatedStorage.Shared.Progression.Career)
local CareerPanel = require(script.Parent.CareerPanel)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local GunPreview = require(script.Parent.GunPreview)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local StatPanel = require(script.Parent.StatPanel)
local UiKit = require(script.Parent.UiKit)
local Unlocks = require(ReplicatedStorage.Shared.Progression.Unlocks)
local WeaponCards = require(script.Parent.WeaponCards)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)
local WeaponStats = require(ReplicatedStorage.Shared.Weapons.WeaponStats)

local WeaponPicker = {}

type Mode = "Guns" | "Attachments" | "Skins"

local MODES: { { id: Mode, text: string, width: number } } = {
	{ id = "Guns", text = "Guns", width = 74 },
	{ id = "Attachments", text = "Attachments", width = 122 },
	{ id = "Skins", text = "Skins and crates", width = 144 },
}
local LARGEST = Vector2.new(1360, 760)
local PANEL_TOP = 76 -- just under the score bar
local COUNTDOWN_CLEARANCE = 110 -- the respawn countdown and save banner below
local SMALL_SCREEN = 560 -- shorter than this, the panel takes the whole height
local SMALL_MARGIN = 6
local WORDS_HEIGHT = 72 -- the gun's name and the two lines under it
local MESSAGE_HEIGHT = 24
local SMALL_SCALE = 0.84 -- text stays readable; the columns scroll instead
local HEADER = 50
local GAP = 16
local ACTION_HEIGHT = 42

local player = Players.LocalPlayer
local gui: ScreenGui
local panel: Frame
local columns: { [string]: Frame } = {} -- the left column of each mode
local middle: Frame
local slotsFrame: Frame
local actions: { [string]: Frame } = {}
local preview: GunPreview.Live
local modeButtons: { [string]: TextButton } = {}
local headerLine: TextLabel
local nameLabel: TextLabel
local classLabel: TextLabel
local summaryLabel: TextLabel
local statusLabel: TextLabel
local equipButton: TextButton
local fitButton: TextButton
local undoButton: TextButton
local compareButton: TextButton
local slotHeight: (width: number) -> number
local chooseRemote: RemoteEvent
local attachmentRemote: RemoteEvent
local unlockRemote: RemoteEvent

local mode: Mode = "Guns"
local viewing = "WardenM5"
local draft: { string } = {} -- attachments being tried on the gun in view
local tryingSkin: string? = nil -- a skin on show that may not be owned
local comparing = false -- showing what is fitted now instead of the draft
local drawn = "" -- what the preview shows, so it is only rebuilt on a change

local function equippedIn(slot: string): string?
	local id = player:GetAttribute(`Loadout{slot}`)
	return if typeof(id) == "string" and Registry.get(id) then id else nil
end

local function savedAttachments(id: string): { string }
	local text = player:GetAttribute(`AttChosen_{id}`)
	return if typeof(text) == "string" then Attachments.decode(text) else {}
end

local function sameSet(a: { string }, b: { string }): boolean
	if #a ~= #b then
		return false
	end
	for _, id in a do
		if not table.find(b, id) then
			return false
		end
	end
	return true
end

local function unlockedPart(attachment: string): boolean
	return #ProfileClient.allowedAttachments(viewing, { attachment }) == 1
end

local function skinColors(skinId: string): GunPreview.Colors?
	local skin = Catalog.get("Skin", skinId)
	return if skin then skin.colors :: any else nil
end

local function stateOf(id: string): WeaponCards.State
	local config = Registry.get(id)
	if config and equippedIn(config.slot) == id then
		return "Equipped"
	end
	return if ProfileClient.canUseWeapon(id) then "Owned" else "Locked"
end

local function status(text: string)
	statusLabel.Text = UiKit.escape(text)
end

local function refreshHeader()
	local profile = ProfileClient.get()
	headerLine.Text =
		`Level <b>{Career.level(profile)}</b>     <b>{UiKit.thousands(profile.merits)}</b> Merits`
	for id, button in modeButtons do
		UiKit.setTab(button, id == mode)
	end
end

local function refreshTitle(config: WeaponConfig.Config)
	nameLabel.Text = UiKit.escape(config.displayName)
	local profile = ProfileClient.get()
	local level, into, needed = Unlocks.weaponLevelFor(Career.weaponXp(profile, config.id))
	local kills = Profile.weapon(profile, config.id).kills
	local progress = if needed > 0
		then `Weapon level {level} ({into} of {needed} XP to the next), {UiKit.thousands(kills)} kills`
		else `Weapon level {level}, the highest, {UiKit.thousands(kills)} kills`
	classLabel.Text = `{WeaponStats.className(config.class)}, {WeaponStats.fireModes(config)}`
	summaryLabel.Text = if mode == "Guns" then WeaponStats.summary(config.id) else progress
end

local function refreshPreview()
	local ids = if comparing or mode ~= "Attachments" then savedAttachments(viewing) else draft
	local skin = (if mode == "Skins" then tryingSkin else nil)
		or ProfileClient.get().equipped.skins[viewing]
		or ""
	local key = `{viewing}|{Attachments.encode(ids)}|{skin}`
	if key ~= drawn then
		drawn = key
		preview.show(viewing, ids, skinColors(skin))
	end
	preview.focus(if mode == "Attachments" then AttachmentBench.slot() else nil)
end

local function refreshStats(config: WeaponConfig.Config)
	local saved = savedAttachments(viewing)
	local fittedNow = Attachments.build(config, saved) or config
	if mode == "Attachments" then
		local tried = Attachments.build(config, draft) or config
		if comparing then
			StatPanel.show(fittedNow, nil, "As fitted now.")
		elseif sameSet(draft, saved) then
			StatPanel.show(
				tried,
				config,
				if #saved > 0 then "Compared with the bare gun." else "With nothing fitted."
			)
		else
			StatPanel.show(tried, fittedNow, "With your changes, compared with what is fitted now.")
		end
		return
	end
	local equippedId = equippedIn(config.slot)
	local equipped = if equippedId then Registry.get(equippedId) else nil
	if equipped and equippedId and equippedId ~= viewing then
		local built = Attachments.build(equipped, savedAttachments(equippedId)) or equipped
		StatPanel.show(fittedNow, built, `Compared with your {equipped.displayName}. Longer bars are better.`)
	else
		StatPanel.show(fittedNow, nil, "Longer bars are better.")
	end
end

local function refreshActions(config: WeaponConfig.Config)
	local state = stateOf(viewing)
	if state == "Equipped" then
		equipButton.Text = "Equipped"
		UiKit.setPrimary(equipButton, false)
	elseif state == "Owned" then
		equipButton.Text = if config.slot == "Primary" then "Equip" else "Equip as sidearm"
		UiKit.setPrimary(equipButton, true)
	else
		local price = Unlocks.meritPrice(viewing) or 0
		local affordable = ProfileClient.get().merits >= price
		equipButton.Text = if affordable
			then `Unlock now for {UiKit.thousands(price)} Merits`
			else `Level {Unlocks.levelFor(viewing) or 0}, or {UiKit.thousands(price)} Merits`
		UiKit.setPrimary(equipButton, affordable)
	end
	local changed = not sameSet(draft, savedAttachments(viewing))
	local needs = 0
	for _, id in draft do
		local attachment = Attachments.get(id)
		if attachment and not unlockedPart(id) then
			needs = math.max(needs, attachment.unlockLevel)
		end
	end
	fitButton.Text = if needs > 0
		then `Needs weapon level {needs}`
		elseif changed then "Fit these"
		else "Fitted"
	UiKit.setPrimary(fitButton, changed and needs == 0)
	undoButton.TextColor3 = if changed then UiKit.TEXT else UiKit.MUTED
	compareButton.TextColor3 = if changed then UiKit.TEXT else UiKit.MUTED
	compareButton.Text = if comparing then "Show changes" else "Show fitted"
end

local function refresh()
	if not gui.Enabled then
		return
	end
	local config = Registry.get(viewing)
	if not config then
		return
	end
	refreshHeader()
	refreshTitle(config)
	refreshActions(config)
	refreshPreview()
	refreshStats(config)
	if mode == "Guns" then
		WeaponCards.refresh(viewing, stateOf)
	elseif mode == "Attachments" then
		AttachmentBench.refresh({
			id = viewing,
			draft = draft,
			saved = savedAttachments(viewing),
			unlocked = unlockedPart,
		})
	else
		CareerPanel.refresh()
	end
end

local function layout()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local view = camera.ViewportSize
	local small = view.Y < SMALL_SCREEN
	local scale = if small then SMALL_SCALE else 1
	local top = if small then SMALL_MARGIN else PANEL_TOP
	local room = view.Y - top - (if small then SMALL_MARGIN else COUNTDOWN_CLEARANCE)
	local width = math.min(LARGEST.X, (view.X - 2 * SMALL_MARGIN) / scale)
	local height = math.min(LARGEST.Y, room / scale)
	local fit = panel:FindFirstChildOfClass("UIScale")
	if fit then
		fit.Scale = scale
	end
	panel.Size = UDim2.fromOffset(width, height)
	panel.Position = UDim2.new(0.5, 0, 0, top + (room - height * scale) / 2)
	local narrow = width < 1000
	local left, right = if narrow then 244 else 286, if narrow then 214 else 270
	local bodyTop, bodyHeight = HEADER + 8, height - HEADER - 8 - GAP
	for _, column in columns do
		column.Position = UDim2.fromOffset(GAP, bodyTop)
		column.Size = UDim2.fromOffset(left, bodyHeight)
	end
	local stats = panel:FindFirstChild("Stats") :: Frame
	stats.Position = UDim2.fromOffset(width - GAP - right, bodyTop)
	stats.Size = UDim2.fromOffset(right, bodyHeight)
	local across = width - left - right - 4 * GAP
	middle.Position = UDim2.fromOffset(left + 2 * GAP, bodyTop)
	middle.Size = UDim2.fromOffset(across, bodyHeight)
	local slots = if mode == "Attachments" then slotHeight(across) + 8 else 0
	slotsFrame.Visible = slots > 0
	slotsFrame.Size = UDim2.fromOffset(across, slots)
	slotsFrame.Position = UDim2.new(0, 0, 1, -ACTION_HEIGHT - slots)
	local below = if mode == "Skins" then 0 else ACTION_HEIGHT + slots
	local message = if mode == "Skins" then 0 else MESSAGE_HEIGHT
	preview.frame.Position = UDim2.fromOffset(0, WORDS_HEIGHT)
	preview.frame.Size = UDim2.new(1, 0, 1, -below - WORDS_HEIGHT - message)
	statusLabel.Position = UDim2.new(0, 0, 1, -below - MESSAGE_HEIGHT)
end

local function setMode(wanted: Mode)
	mode = wanted
	comparing = false
	tryingSkin = nil
	CareerPanel.stopTrying()
	status("")
	for id, column in columns do
		column.Visible = id == mode
	end
	for id, bar in actions do
		bar.Visible = id == mode
	end
	layout()
	refresh()
end

local function look(id: string)
	if id ~= viewing then
		status("")
	end
	viewing = id
	draft = savedAttachments(id)
	comparing = false
	refresh()
end

local toggleListeners: { (open: boolean) -> () } = {}

local function setOpen(open: boolean)
	local changed = gui.Enabled ~= open
	gui.Enabled = open
	if changed and open then
		viewing = equippedIn("Primary") or viewing
		draft = savedAttachments(viewing)
		drawn = ""
		preview.start()
		setMode("Guns")
		WeaponCards.draw()
	elseif changed then
		GunPreview.clearQueue()
		preview.stop()
		WeaponCards.clear()
		AttachmentBench.clear()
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

function WeaponPicker.isOpen(): boolean
	return gui.Enabled
end

-- Called with true/false whenever the picker opens or closes.
function WeaponPicker.onToggle(listener: (open: boolean) -> ())
	table.insert(toggleListeners, listener)
end

local function onEquip()
	local config = Registry.get(viewing)
	if not config then
		return
	end
	local state = stateOf(viewing)
	if state == "Owned" then
		chooseRemote:FireServer(config.slot, viewing)
		status(`{config.displayName} equipped. You'll have it from your next spawn.`)
	elseif state == "Locked" then
		local price = Unlocks.meritPrice(viewing) or 0
		local short = price - ProfileClient.get().merits
		if short > 0 then
			status(`{UiKit.thousands(short)} more Merits needed. Matches and level-ups earn them.`)
		else
			unlockRemote:FireServer(viewing)
		end
	end
end

local function onFit()
	if sameSet(draft, savedAttachments(viewing)) then
		return
	end
	for _, id in draft do
		if not unlockedPart(id) then
			status("Kills with this gun raise its weapon level and unlock more parts.")
			return
		end
	end
	attachmentRemote:FireServer(viewing, draft)
	status("Fitted. You'll have it from your next spawn.")
end

-- Tries a part on (nil takes the slot's part off), if the rest allows it.
local function onPick(id: string?)
	local config = Registry.get(viewing)
	if not config then
		return
	end
	local slot = AttachmentBench.slot()
	local wanted = if id and table.find(draft, id) then nil else id -- a second click takes it off
	local candidate = AttachmentBench.swapped(draft, slot, wanted)
	local built, problem = Attachments.build(config, candidate)
	comparing = false
	if built then
		draft = candidate
		status("")
	else
		status(`Can't do that: {problem or "those parts don't go together"}.`)
	end
	refresh()
end

local function column(id: string): Frame
	local frame = Instance.new("Frame")
	frame.Name = id
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = panel
	return frame
end

local function actionBar(id: string): Frame
	local bar = Instance.new("Frame")
	bar.Name = `{id}Actions`
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.new(1, 0, 0, ACTION_HEIGHT)
	bar.Position = UDim2.new(0, 0, 1, -ACTION_HEIGHT)
	bar.Visible = false
	bar.Parent = middle
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.Padding = UDim.new(0, 8)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = bar
	actions[id] = bar
	return bar
end

local function action(bar: Frame, id: string, share: number, order: number, onClick: () -> ()): TextButton
	local button = UiKit.button(bar, id, UDim2.new(share, -6, 1, 0), UDim2.new(), onClick)
	button.LayoutOrder = order
	button.Font = UiKit.FONT_BOLD
	button.TextSize = 16
	return button
end

local function buildHeader()
	local title = UiKit.text(
		panel,
		"Title",
		UDim2.fromOffset(110, 34),
		UDim2.fromOffset(GAP, 8),
		28,
		Enum.TextXAlignment.Left
	)
	title.Font = UiKit.FONT_DISPLAY
	title.Text = "Loadout"
	local x = GAP + 118
	for _, item in MODES do
		local button = UiKit.button(
			panel,
			`Mode{item.id}`,
			UDim2.fromOffset(item.width, 34),
			UDim2.fromOffset(x, 9),
			function()
				setMode(item.id)
			end
		)
		button.Text = item.text
		modeButtons[item.id] = button
		x += item.width + 6
	end
	local back = UiKit.button(
		panel,
		"Close",
		UDim2.fromOffset(86, 34),
		UDim2.new(1, -86 - GAP, 0, 9),
		function()
			setOpen(false)
		end
	)
	back.Text = "Back"
	headerLine = UiKit.text(
		panel,
		"Header",
		UDim2.fromOffset(240, 34),
		UDim2.new(1, -86 - GAP * 2 - 240, 0, 9),
		15,
		Enum.TextXAlignment.Right
	)
end

local function buildMiddle()
	middle = Instance.new("Frame")
	middle.Name = "Middle"
	middle.BackgroundTransparency = 1
	middle.Parent = panel
	preview = GunPreview.live(middle, "Preview", UDim2.fromScale(1, 1), UDim2.new())
	local function line(name: string, y: number, height: number, size: number): TextLabel
		local label = UiKit.text(
			middle,
			name,
			UDim2.new(1, 0, 0, height),
			UDim2.fromOffset(0, y),
			size,
			Enum.TextXAlignment.Left
		)
		label.TextTruncate = Enum.TextTruncate.AtEnd
		return label
	end
	nameLabel = line("GunName", -4, 38, 36)
	nameLabel.Font = UiKit.FONT_DISPLAY
	classLabel = line("Class", 34, 18, 14)
	classLabel.TextColor3 = UiKit.MUTED
	summaryLabel = line("Summary", 52, 18, 14)
	statusLabel = line("Status", 0, 22, 14)
	statusLabel.TextXAlignment = Enum.TextXAlignment.Center
	UiKit.accented(statusLabel, "TextColor3")
	slotsFrame = Instance.new("Frame")
	slotsFrame.Name = "Slots"
	slotsFrame.BackgroundTransparency = 1
	slotsFrame.Parent = middle
	slotHeight = AttachmentBench.buildSlots(slotsFrame)
	local guns = actionBar("Guns")
	equipButton = action(guns, "Equip", 0.62, 1, onEquip)
	action(guns, "Customise", 0.38, 2, function()
		setMode("Attachments")
	end).Text = "Attachments"
	local bench = actionBar("Attachments")
	fitButton = action(bench, "Fit", 0.44, 1, onFit)
	compareButton = action(bench, "Compare", 0.3, 2, function()
		if not sameSet(draft, savedAttachments(viewing)) then
			comparing = not comparing
			refresh()
		end
	end)
	undoButton = action(bench, "Undo", 0.26, 3, function()
		draft = savedAttachments(viewing)
		comparing = false
		status("")
		refresh()
	end)
	undoButton.Text = "Undo"
end

local function buildColumns()
	columns.Guns = column("Guns")
	WeaponCards.build(columns.Guns, look)
	columns.Attachments = column("Attachments")
	AttachmentBench.build(columns.Attachments, onPick, function()
		status("")
		refresh()
	end)
	columns.Skins = column("Skins")
	local page = Instance.new("ScrollingFrame")
	page.Name = "Page"
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Size = UDim2.fromScale(1, 1)
	page.ScrollBarThickness = 5
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.Parent = columns.Skins
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Parent = page
	local tall = CareerPanel.build(content, UDim2.new(), function(): string?
		return viewing
	end, function(skinId: string)
		tryingSkin = skinId
		refreshPreview()
	end)
	content.Size = UDim2.new(1, 0, 0, tall)
	page.CanvasSize = UDim2.fromOffset(0, tall)
end

local function connect()
	unlockRemote.OnClientEvent:Connect(function(weaponId: unknown, ok: unknown, message: unknown)
		local config = if typeof(weaponId) == "string" then Registry.get(weaponId) else nil
		local name = if config then config.displayName else "That gun"
		status(
			if ok == true
				then `{name} unlocked. Equip it to use it.`
				else (if typeof(message) == "string" then message else "Couldn't unlock it. Try again.")
		)
	end)
	ProfileClient.onChanged(refresh)
	player.AttributeChanged:Connect(function(name: string)
		if name == `AttChosen_{viewing}` then
			comparing = false
			draft = savedAttachments(viewing)
			refresh()
		elseif name == "LoadoutPrimary" or name == "LoadoutSecondary" then
			refresh()
		end
	end)
	UiKit.onTheme(refresh)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then
			setOpen(not gui.Enabled)
		end
	end)
	-- Closed on spawning; Killcam opens it after a death.
	player.CharacterAdded:Connect(function()
		setOpen(false)
	end)
	local function watchView()
		local camera = Workspace.CurrentCamera
		if camera then
			camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
			layout()
		end
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchView)
	watchView()
end

function WeaponPicker.start()
	gui = UiKit.menuScreen("WeaponPicker", 25)
	gui.Enabled = false
	chooseRemote = Remotes.event("ChooseWeapon")
	attachmentRemote = Remotes.event("ChooseAttachments")
	unlockRemote = Remotes.event("UnlockWeapon")
	panel = UiKit.panel(gui, "Panel", UDim2.new(), UDim2.new(), Vector2.new(0.5, 0))
	panel.BackgroundTransparency = 0 -- the map behind would muddle the gun
	Instance.new("UIScale").Parent = panel
	buildHeader()
	buildMiddle()
	buildColumns()
	local stats = Instance.new("Frame")
	stats.Name = "Stats"
	stats.BackgroundTransparency = 1
	stats.Parent = panel
	StatPanel.build(stats, Registry.get(viewing) :: WeaponConfig.Config)
	connect()
end

return WeaponPicker
