--!strict
-- The home screen (docs/M6_DESIGN.md, Home screen). Every player joins here
-- (the server marks them InMenu and does not spawn them) and enters the match
-- with Play. During play, M opens it again as a pause menu (Play resumes).
--   * left: the game's name and the menu (Play, Loadout, Customise,
--     Settings, How to play);
--   * right: the player's calling card, level and the match in progress;
--   * centre: the page chosen from the menu;
--   * behind it: the camera drifts over the current map's menu shots, one
--     after another ("Tour") or the one picked in Settings;
--   * menu music plays while it is open (MusicPlayer).
-- On the test range there is no match: Play just closes the screen.
-- In Studio the local player's "OF_DevHome" attribute drives it for tests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Xp = require(ReplicatedStorage.Shared.Progression.Xp)

local CardView = require(script.Parent.CardView)
local CustomisePanel = require(script.Parent.CustomisePanel)
local SoldierPanel = require(script.Parent.SoldierPanel)
local MusicPlayer = require(script.Parent.Parent.Audio.MusicPlayer)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)
local SettingsPanel = require(script.Parent.SettingsPanel)
local UiKit = require(script.Parent.UiKit)
local WeaponPicker = require(script.Parent.WeaponPicker)

local HomeScreen = {}

type Page = "Home" | "Customise" | "Soldier" | "Settings" | "HowTo"

local SHOT_SECONDS = 9 -- each menu shot in the tour
local DRIFT_STUDS = 14 -- how far the camera glides during one shot
local ORBIT_RADIUS = 150
local ORBIT_HEIGHT = 70
local HOW_TO_PLAY = table.concat({
	"<b>GOAL</b>",
	"Two teams. Every kill scores a point for your team. The first team to the",
	"score limit, or the team ahead when the clock runs out, wins the match.",
	"",
	"<b>MOVE</b>",
	"WASD move  ·  Space jump  ·  Shift sprint (tap it twice for a burst of speed)",
	"C or Ctrl crouch  ·  crouch while sprinting to slide",
	"",
	"<b>FIGHT</b>",
	"Left mouse fire  ·  Right mouse aim  ·  R reload  ·  V fire mode",
	"1 / 2 or mouse wheel switch weapon",
	"",
	"<b>MENUS</b>",
	"B loadout (guns, attachments, skins)  ·  Tab scoreboard  ·  M this menu",
	"",
	"<b>TIPS</b>",
	"Enemies have a red outline. Health comes back 5 seconds after you were",
	"last hit. Kills raise the gun's level, which unlocks its attachments;",
	"your own level unlocks a new gun every level up to 19.",
}, "\n")

local PHASE_NAMES: { [string]: string } = {
	Waiting = "Waiting for players",
	WarmUp = "Warm-up",
	Live = "In progress",
	Results = "Match over",
	Vote = "Voting for the next map",
}

local player = Players.LocalPlayer
local gui: ScreenGui
local backdrop: Frame
local playButton: TextButton
local pages: { [string]: Frame } = {}
local cardHolder: Frame
local rightColumn: Frame
local levelLabel: TextLabel
local matchLabel: TextLabel
local page: Page = "Home"
local isOpen = false
local waitingForPicker = false
local cameraBound = false
local tourStarted = os.clock()

local function inMenu(): boolean
	return player:GetAttribute("InMenu") == true
end

-- Menu shot cframes from the current map, or nil if it has none.
local function menuShots(): { CFrame }
	local shots: { CFrame } = {}
	local map = Workspace:FindFirstChild("Map")
	local folder = map and map:FindFirstChild("MenuShots")
	if folder then
		local parts = folder:GetChildren()
		table.sort(parts, function(a: Instance, b: Instance): boolean
			return a.Name < b.Name
		end)
		for _, part in parts do
			if part:IsA("BasePart") then
				table.insert(shots, part.CFrame)
			end
		end
	end
	return shots
end

local function cameraFrame(now: number): CFrame
	local shots = menuShots()
	if #shots == 0 then
		local angle = now * 0.05
		local eye = Vector3.new(math.cos(angle) * ORBIT_RADIUS, ORBIT_HEIGHT, math.sin(angle) * ORBIT_RADIUS)
		return CFrame.lookAt(eye, Vector3.zero)
	end
	local choice = SettingsClient.get().homeShot
	local elapsed = now - tourStarted
	local index, progress
	local fixed = tonumber(string.match(choice, "^Shot(%d)$"))
	if fixed then
		index = math.clamp(fixed, 1, #shots)
		-- A fixed shot sways back and forth instead of gliding away.
		progress = (math.sin(elapsed * 0.25) + 1) / 2
	else
		index = (math.floor(elapsed / SHOT_SECONDS) % #shots) + 1
		progress = (elapsed % SHOT_SECONDS) / SHOT_SECONDS
	end
	local shot = shots[index]
	return shot * CFrame.new(DRIFT_STUDS * (progress - 0.5), 0, -DRIFT_STUDS * 0.3 * progress)
end

local function bindCamera()
	if cameraBound then
		return
	end
	cameraBound = true
	tourStarted = os.clock()
	RunService:BindToRenderStep("OF_HomeCamera", Enum.RenderPriority.Camera.Value + 2, function()
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = cameraFrame(os.clock())
		end
	end)
end

local function unbindCamera()
	if not cameraBound then
		return
	end
	cameraBound = false
	RunService:UnbindFromRenderStep("OF_HomeCamera")
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function showPage(name: Page)
	page = name
	for pageName, frame in pages do
		frame.Visible = pageName == name
	end
end

local function refreshCard()
	for _, child in cardHolder:GetChildren() do
		child:Destroy()
	end
	local profile = ProfileClient.get()
	local level, into, needed = Xp.levelFor(profile.xp)
	CardView.render(cardHolder, {
		cardId = profile.equipped.card,
		titleId = profile.equipped.title,
		name = player.DisplayName,
		level = level,
	})
	levelLabel.Text =
		`Level <b>{level}</b>  ·  {into}/{needed} XP  ·  <b>{profile.merits}</b> Merits  ·  {profile.crates} crates`
end

local function refreshMatch()
	local match = ReplicatedStorage:FindFirstChild("Match")
	if Workspace:GetAttribute("OF_TestRange") == true or not match then
		matchLabel.Text = "<b>TEST RANGE</b>\nEverything is unlocked here."
		return
	end
	local teams = string.split(tostring(match:GetAttribute("Teams") or ""), ",")
	local scores = {}
	for _, team in teams do
		if team ~= "" then
			table.insert(scores, `{team} {match:GetAttribute(`Score_{team}`) or 0}`)
		end
	end
	matchLabel.Text = string.format(
		"<b>%s</b>  ·  %s\nFirst to %s  ·  %s\n%s",
		UiKit.escape(tostring(match:GetAttribute("Map") or "?")),
		UiKit.escape(tostring(match:GetAttribute("Mode") or "Team Deathmatch")),
		tostring(match:GetAttribute("ScoreLimit") or "?"),
		UiKit.escape(PHASE_NAMES[tostring(match:GetAttribute("Phase"))] or "Waiting for players"),
		table.concat(scores, "  –  ")
	)
end

local function refresh()
	local deployed = player.Character ~= nil and not inMenu()
	playButton.Text = if deployed then "RESUME" else "PLAY"
	refreshCard()
	refreshMatch()
end

-- Roblox's chat window sits where the menu's title is; hide it while open.
local function setChatVisible(visible: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, visible)
	end)
end

local function setOpen(open: boolean)
	isOpen = open
	setChatVisible(not open)
	gui.Enabled = open
	-- Not deployed: a dark wash would hide the map, so only the left fades.
	backdrop.BackgroundTransparency = if inMenu() then 1 else 0.35
	MusicPlayer.setInMenu(open)
	if open then
		showPage("Home")
		refresh()
		if inMenu() then
			bindCamera()
		end
	else
		unbindCamera()
	end
end

local function onPlay()
	if inMenu() and Workspace:GetAttribute("OF_TestRange") ~= true then
		Remotes.event("Deploy"):FireServer()
	end
	setOpen(false)
end

local function onLoadout()
	waitingForPicker = true
	gui.Enabled = false
	WeaponPicker.setOpen(true)
end

local function menuButton(parent: Instance, label: string, order: number, onClick: () -> ()): TextButton
	local button =
		UiKit.button(parent, label, UDim2.fromOffset(260, 48), UDim2.fromOffset(0, 120 + order * 56), onClick)
	button.Text = label
	button.TextSize = 20
	button.Font = UiKit.FONT_BOLD
	button.TextXAlignment = Enum.TextXAlignment.Left
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 18)
	padding.Parent = button
	return button
end

local function buildLeft()
	local left = Instance.new("Frame")
	left.Name = "Menu"
	left.BackgroundTransparency = 1
	left.Size = UDim2.new(0, 300, 1, -80)
	left.Position = UDim2.fromOffset(48, 110)
	left.Parent = gui
	local title =
		UiKit.text(left, "Title", UDim2.fromOffset(520, 48), UDim2.new(), 40, Enum.TextXAlignment.Left)
	title.Font = UiKit.FONT_BOLD
	title.Text = "OPERATION"
	local title2 = UiKit.text(
		left,
		"Title2",
		UDim2.fromOffset(520, 48),
		UDim2.fromOffset(0, 44),
		40,
		Enum.TextXAlignment.Left
	)
	title2.Font = UiKit.FONT_BOLD
	title2.Text = "FRONTLINE"
	UiKit.accented(title2, "TextColor3")
	playButton = menuButton(left, "PLAY", 0, onPlay)
	UiKit.accented(playButton, "TextColor3")
	menuButton(left, "LOADOUT", 1, onLoadout)
	menuButton(left, "CUSTOMISE", 2, function()
		showPage("Customise")
	end)
	menuButton(left, "SOLDIER", 3, function()
		showPage("Soldier")
	end)
	menuButton(left, "SETTINGS", 4, function()
		showPage("Settings")
	end)
	menuButton(left, "HOW TO PLAY", 5, function()
		showPage("HowTo")
	end)
	local hint = UiKit.text(
		left,
		"Hint",
		UDim2.fromOffset(420, 20),
		UDim2.new(0, 0, 1, -20),
		13,
		Enum.TextXAlignment.Left
	)
	hint.TextColor3 = UiKit.MUTED
	hint.Text = "M: open or close this menu during a match"
end

local function buildRight()
	local right = Instance.new("Frame")
	rightColumn = right
	right.Name = "Player"
	right.BackgroundTransparency = 1
	right.AnchorPoint = Vector2.new(1, 0)
	right.Size = UDim2.fromOffset(380, 260)
	right.Position = UDim2.new(1, -40, 0, 90)
	right.Parent = gui
	cardHolder = Instance.new("Frame")
	cardHolder.Name = "CardHolder"
	cardHolder.BackgroundTransparency = 1
	cardHolder.Size = UDim2.fromOffset(380, 92)
	cardHolder.Parent = right
	levelLabel = UiKit.text(
		right,
		"Level",
		UDim2.fromOffset(380, 20),
		UDim2.fromOffset(0, 98),
		14,
		Enum.TextXAlignment.Left
	)
	local matchPanel =
		UiKit.panel(right, "Match", UDim2.fromOffset(380, 92), UDim2.fromOffset(0, 128), Vector2.zero)
	matchLabel = UiKit.text(
		matchPanel,
		"Info",
		UDim2.new(1, -24, 1, -16),
		UDim2.fromOffset(12, 8),
		15,
		Enum.TextXAlignment.Left
	)
	matchLabel.TextYAlignment = Enum.TextYAlignment.Top
	matchLabel.TextWrapped = true
end

local function buildPages()
	local area = UiKit.panel(
		gui,
		"Pages",
		UDim2.fromOffset(760, 480),
		UDim2.new(0.5, 80, 0.5, 40),
		Vector2.new(0.5, 0.5)
	)
	local function pageFrame(name: string): Frame
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.BackgroundTransparency = 1
		frame.Size = UDim2.new(1, -32, 1, -32)
		frame.Position = UDim2.fromOffset(16, 16)
		frame.Visible = false
		frame.Parent = area
		pages[name] = frame
		return frame
	end
	SettingsPanel.build(pageFrame("Settings"))
	CustomisePanel.build(pageFrame("Customise"))
	SoldierPanel.build(pageFrame("Soldier"))
	local howTo = pageFrame("HowTo")
	local text = UiKit.text(howTo, "Text", UDim2.fromScale(1, 1), UDim2.new(), 16, Enum.TextXAlignment.Left)
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.TextWrapped = true
	text.Text = HOW_TO_PLAY
	-- The pages panel only shows when a page is open.
	local function sync()
		area.Visible = page ~= "Home"
		-- The card and match panel give the page the room it needs.
		rightColumn.Visible = page == "Home"
	end
	for _, frame in pages do
		frame:GetPropertyChangedSignal("Visible"):Connect(sync)
	end
	sync()
end

local function buildBackdrop()
	backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.BorderSizePixel = 0
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.Parent = gui
	local leftFade = Instance.new("Frame")
	leftFade.Name = "LeftFade"
	leftFade.BorderSizePixel = 0
	leftFade.BackgroundColor3 = Color3.new(0, 0, 0)
	leftFade.Size = UDim2.new(0, 560, 1, 0)
	leftFade.Parent = gui
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new(0.2, 1)
	gradient.Parent = leftFade
end

-- Studio-only test hook: "Play", "Loadout", "Customise", "Soldier", "Settings", "HowTo",
-- "Home", "Toggle", "Step:<setting>:<±1>", "Tab:<Kind>", "Page:<Sound|...>".
local function onDevCommand()
	local command = player:GetAttribute("OF_DevHome")
	if typeof(command) ~= "string" or command == "" then
		return
	end
	player:SetAttribute("OF_DevHome", nil)
	local verb, a, b = string.match(command, "^(%a+):?([%w]*):?([%-%d]*)$")
	if verb == "Play" then
		onPlay()
	elseif verb == "Loadout" then
		onLoadout()
	elseif verb == "Toggle" then
		setOpen(not isOpen)
	elseif verb == "Step" and a then
		SettingsPanel.devStep(a, tonumber(b) or 1)
	elseif verb == "Tab" and a then
		CustomisePanel.showTab(a)
	elseif verb == "Page" and a then
		showPage("Settings")
		SettingsPanel.showPage(a)
	elseif
		verb == "Customise"
		or verb == "Soldier"
		or verb == "Settings"
		or verb == "HowTo"
		or verb == "Home"
	then
		if not isOpen then
			setOpen(true)
		end
		showPage(verb :: Page)
	end
end

function HomeScreen.isOpen(): boolean
	return isOpen
end

-- True while gameplay input should be ignored (the menu is up).
function HomeScreen.blocksInput(): boolean
	return isOpen
end

function HomeScreen.start()
	gui = UiKit.menuScreen("Home", 40)
	gui.IgnoreGuiInset = true
	buildBackdrop()
	buildLeft()
	buildRight()
	buildPages()
	setOpen(true)
	ProfileClient.onChanged(function()
		if isOpen then
			refreshCard()
		end
	end)
	player:GetAttributeChangedSignal("InMenu"):Connect(function()
		if inMenu() and not isOpen then
			setOpen(true)
		end
		if isOpen then
			refresh()
			-- InMenu can replicate after start: drift the camera once it does.
			backdrop.BackgroundTransparency = if inMenu() then 1 else 0.35
			if inMenu() then
				bindCamera()
			end
		end
	end)
	WeaponPicker.onToggle(function(open: boolean)
		if not open and waitingForPicker then
			waitingForPicker = false
			gui.Enabled = isOpen
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.M then
			return
		end
		if isOpen and page ~= "Home" then
			showPage("Home")
		elseif not inMenu() then
			setOpen(not isOpen)
		end
	end)
	task.spawn(function()
		while true do
			if isOpen then
				refreshMatch()
			end
			task.wait(1)
		end
	end)
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("OF_DevHome"):Connect(onDevCommand)
	end
end

return HomeScreen
