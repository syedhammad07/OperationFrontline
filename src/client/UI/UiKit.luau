--!strict
-- Shared UI style: dark translucent panels, one font family and a small set
-- of colours, so every screen looks consistent. The accent and panel colours
-- follow the player's colour theme (M6 Settings): anything built with
-- UiKit.panel, or marked with UiKit.accented, is repainted when it changes.
-- Also reads the replicated match state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AudioController = require(script.Parent.Parent.Audio.AudioController)

local UiKit = {}

UiKit.TEXT = Color3.fromRGB(235, 235, 230)
UiKit.MUTED = Color3.fromRGB(160, 160, 155)
UiKit.PANEL = Color3.fromRGB(16, 18, 20)
UiKit.ACCENT = Color3.fromRGB(255, 200, 60)
UiKit.ALLY = Color3.fromRGB(90, 160, 255)
UiKit.ENEMY = Color3.fromRGB(255, 120, 70)
UiKit.FONT = Enum.Font.GothamMedium
UiKit.FONT_BOLD = Enum.Font.GothamBold
UiKit.FONT_DISPLAY = Enum.Font.Oswald -- names and headings
UiKit.GOOD = Color3.fromRGB(126, 206, 128)
UiKit.BAD = Color3.fromRGB(240, 118, 96)
UiKit.CARD = Color3.fromRGB(34, 38, 42)
UiKit.SOLID = 0.05 -- how see-through a panel with a lot to read may be

-- Instances to repaint on a theme change (weak: destroyed ones drop out).
local accentPainted: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
local panelPainted: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local themeListeners: { () -> () } = {}

-- Sets `property` to the accent colour now and after every theme change.
function UiKit.accented(instance: Instance, property: string)
	(instance :: any)[property] = UiKit.ACCENT
	accentPainted[instance] = property
end

-- Called after every theme change (for screens that colour things in code).
function UiKit.onTheme(listener: () -> ())
	table.insert(themeListeners, listener)
end

function UiKit.setTheme(accent: Color3, panel: Color3)
	if accent == UiKit.ACCENT and panel == UiKit.PANEL then
		return
	end
	UiKit.ACCENT = accent
	UiKit.PANEL = panel
	for instance, property in accentPainted do
		(instance :: any)[property] = accent
	end
	for instance in panelPainted do
		(instance :: any).BackgroundColor3 = panel
	end
	for _, listener in themeListeners do
		task.spawn(listener)
	end
end

function UiKit.screen(name: string, order: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = order
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- Screens with buttons the player clicks (home, loadout, results, vote).
local menuScreens: { ScreenGui } = {}

-- A screen that frees the mouse while it is enabled. Modal buttons alone do
-- not: in a match the first-person camera keeps the mouse locked to the centre.
function UiKit.menuScreen(name: string, order: number): ScreenGui
	local gui = UiKit.screen(name, order)
	table.insert(menuScreens, gui)
	return gui
end

-- True while any menu screen is showing (Main frees the mouse then).
function UiKit.menuOpen(): boolean
	for _, gui in menuScreens do
		if gui.Enabled then
			return true
		end
	end
	return false
end

function UiKit.panel(parent: Instance, name: string, size: UDim2, position: UDim2, anchor: Vector2?): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = UiKit.PANEL
	panelPainted[frame] = true
	frame.BackgroundTransparency = 0.25
	frame.BorderSizePixel = 0
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = frame
	return frame
end

-- Shrinks something built for a desktop window so it fits a smaller screen.
-- `width` and `height` are what it needs in all, margins and neighbours
-- included. Never enlarges it.
function UiKit.fit(target: GuiObject, width: number, height: number): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = target
	local function update()
		local camera = Workspace.CurrentCamera
		if camera then
			local view = camera.ViewportSize
			scale.Scale = math.clamp(math.min(view.X / width, view.Y / height), 0.4, 1)
		end
	end
	update()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	return scale
end

-- True while the player is using a touch screen.
function UiKit.touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function UiKit.text(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	textSize: number,
	align: Enum.TextXAlignment?
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.Font = UiKit.FONT
	label.TextSize = textSize
	label.TextColor3 = UiKit.TEXT
	label.TextStrokeTransparency = 0.7
	label.TextXAlignment = align or Enum.TextXAlignment.Center
	label.RichText = true
	label.Text = ""
	label.Parent = parent
	return label
end

-- A button that also frees the mouse while it is visible (Modal), which
-- first-person mode otherwise keeps locked to the centre.
function UiKit.button(
	parent: Instance,
	name: string,
	size: UDim2,
	position: UDim2,
	onClick: () -> ()
): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = size
	button.Position = position
	button.BackgroundColor3 = Color3.fromRGB(40, 44, 48)
	button.BackgroundTransparency = 0.1
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Font = UiKit.FONT
	button.TextSize = 16
	button.TextColor3 = UiKit.TEXT
	button.Modal = true
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = button
	button.MouseEnter:Connect(function()
		AudioController.ui("Hover")
	end)
	button.Activated:Connect(function()
		AudioController.ui("Select")
		onClick()
	end)
	return button
end

-- An outline, for marking what is selected.
function UiKit.outline(parent: GuiObject): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 2
	stroke.Enabled = false
	stroke.Parent = parent
	UiKit.accented(stroke, "Color")
	return stroke
end

-- The one button on a screen that does the main thing: filled with the accent
-- colour, or greyed out while there is nothing for it to do.
function UiKit.setPrimary(button: TextButton, active: boolean)
	button.BackgroundColor3 = if active then UiKit.ACCENT else UiKit.CARD
	button.BackgroundTransparency = if active then 0 else 0.2
	button.TextColor3 = if active then UiKit.PANEL else UiKit.MUTED
	button.AutoButtonColor = active
end

-- One of a row of tabs: the chosen one is raised and in the accent colour.
function UiKit.setTab(button: TextButton, active: boolean)
	button.BackgroundColor3 = UiKit.CARD
	button.BackgroundTransparency = if active then 0 else 1
	button.TextColor3 = if active then UiKit.ACCENT else UiKit.TEXT
end

function UiKit.escape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

function UiKit.now(): number
	return Workspace:GetServerTimeNow()
end

-- "m:ss" for a number of seconds.
function UiKit.clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- The replicated match folder, or nil on the test range (no match runs there;
-- the server reads the same Workspace attribute). Otherwise waits as long as
-- it takes, so a slow join still binds the match screens.
function UiKit.matchFolder(): Folder?
	if Workspace:GetAttribute("OF_TestRange") == true then
		return nil
	end
	local folder: Instance? = ReplicatedStorage:FindFirstChild("Match")
	while folder == nil do
		ReplicatedStorage.ChildAdded:Wait()
		folder = ReplicatedStorage:FindFirstChild("Match")
	end
	return if folder and folder:IsA("Folder") then folder else nil
end

-- True when the match being played has no teams (Free For All).
function UiKit.freeForAll(): boolean
	local match = ReplicatedStorage:FindFirstChild("Match")
	return match ~= nil and match:GetAttribute("Teams") == ""
end

function UiKit.myTeam(): string?
	local team = Players.LocalPlayer.Team
	return if team then team.Name else nil
end

-- Colour for a team name from the local player's point of view.
function UiKit.teamColour(team: string?): Color3
	if team == nil then
		return if UiKit.freeForAll() then UiKit.ENEMY else UiKit.TEXT
	end
	return if team == UiKit.myTeam() then UiKit.ALLY else UiKit.ENEMY
end

-- 50000 as "50,000".
function UiKit.thousands(value: number): string
	local text = tostring(math.floor(value))
	local out = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end

return UiKit
