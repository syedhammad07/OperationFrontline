--!strict
-- Buttons for phones and tablets (AUDIT_2026-12-22, B-06: touch players could
-- not shoot). Roblox's own thumbstick and jump button stay; these add fire,
-- aim, reload, crouch, weapon switch and run on the right and left, and the
-- menu, loadout and score buttons at the top left. Dragging a finger that is
-- holding FIRE also turns the view, so a player can track someone while
-- shooting. Shown only while touch is the input the player is using.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local CameraController = require(Client.Camera.CameraController)
local HomeScreen = require(script.Parent.HomeScreen)
local Hud = require(script.Parent.Hud)
local InputController = require(Client.Input.InputController)
local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local MeleeController = require(Client.Melee.MeleeController)
local Scoreboard = require(script.Parent.Scoreboard)
local ReplayLog = require(script.Parent.Parent.Replay.ReplayLog)
local Lobby = require(script.Parent.Lobby)
local UiKit = require(script.Parent.UiKit)
local WeaponPicker = require(script.Parent.WeaponPicker)

local TouchControls = {}

local DEGREES_PER_PIXEL = Vector2.new(0.55, 0.4)
local SMALL_SCREEN = 500 -- Roblox uses the same limit for its jump button's size
local LARGE_SCALE = 1.5
local LARGE_SHIFT = Vector2.new(-20, -90) -- clear of the bigger jump button
local RUN_UP = 226 -- RUN above the thumbstick, from the bottom of the screen
local RUN_TOP = 138 -- but never up over the MENU button
local IDLE_TRANSPARENCY = 0.45
local HELD_TRANSPARENCY = 0.1

local gui: ScreenGui
local right: Frame
local rightScale: UIScale
local aimButton: TextButton
local runButton: TextButton
local itemButton: TextButton
local dropButton: TextButton

local function circle(parent: Instance, name: string, text: string, size: number, centre: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = text
	button.Font = UiKit.FONT_BOLD
	button.TextSize = math.floor(size * 0.22)
	button.TextColor3 = UiKit.TEXT
	button.AutoButtonColor = false
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.fromOffset(size, size)
	button.Position = centre
	button.BackgroundColor3 = Color3.fromRGB(20, 24, 28)
	button.BackgroundTransparency = IDLE_TRANSPARENCY
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Transparency = 0.5
	stroke.Thickness = 2
	stroke.Parent = button
	return button
end

local function isTouch(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch
		or input.UserInputType == Enum.UserInputType.MouseButton1 -- Studio's device simulator
end

-- `onPress` when a finger lands, `onRelease` when that same finger lifts,
-- wherever it is by then; `onDrag` as it moves.
local function hold(
	button: TextButton,
	onPress: () -> (),
	onRelease: (() -> ())?,
	onDrag: ((delta: Vector2) -> ())?
)
	button.InputBegan:Connect(function(input)
		if not isTouch(input) or input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		button.BackgroundTransparency = HELD_TRANSPARENCY
		onPress()
		local last = Vector2.new(input.Position.X, input.Position.Y)
		local connection: RBXScriptConnection
		connection = input.Changed:Connect(function()
			local ended = input.UserInputState == Enum.UserInputState.End
				or input.UserInputState == Enum.UserInputState.Cancel
			if ended then
				connection:Disconnect()
				button.BackgroundTransparency = IDLE_TRANSPARENCY
				if onRelease then
					onRelease()
				end
				return
			end
			local here = Vector2.new(input.Position.X, input.Position.Y)
			if onDrag then
				onDrag(here - last)
			end
			last = here
		end)
	end)
end

local function look(delta: Vector2)
	CameraController.look(-delta.Y * DEGREES_PER_PIXEL.Y, delta.X * DEGREES_PER_PIXEL.X)
end

-- Only on screen while the player carries a knife, a stick or a bottle.
local function buildItem(at: (number, number) -> UDim2)
	itemButton = circle(right, "Item", "ITEM", 52, at(-206, -168))
	hold(itemButton, function()
		InputController.touch("Item", true)
	end)
	dropButton = circle(right, "Drop", "DROP", 44, at(-262, -164))
	hold(dropButton, function()
		InputController.touch("Drop", true)
	end)
end

local function buildRight()
	right = Instance.new("Frame")
	right.Name = "Right"
	right.BackgroundTransparency = 1
	right.AnchorPoint = Vector2.new(1, 1)
	right.Size = UDim2.fromOffset(300, 220)
	right.Parent = gui
	rightScale = Instance.new("UIScale")
	rightScale.Parent = right
	local function at(x: number, y: number): UDim2
		return UDim2.new(1, x, 1, y)
	end
	hold(circle(right, "Fire", "FIRE", 78, at(-160, -92)), function()
		InputController.touch("Fire", true)
	end, function()
		InputController.touch("Fire", false)
	end, look)
	aimButton = circle(right, "Aim", "AIM", 60, at(-68, -138))
	hold(aimButton, function()
		InputController.touch("Aim", true)
	end, nil, look)
	hold(circle(right, "Reload", "RELOAD", 52, at(-140, -172)), function()
		InputController.touch("Reload", true)
	end)
	hold(circle(right, "Crouch", "CROUCH", 52, at(-236, -36)), function()
		InputController.touch("Crouch", true)
	end)
	hold(circle(right, "Switch", "SWAP", 52, at(-236, -104)), function()
		InputController.touch("Switch", true)
	end)
	buildItem(at)
end

local function buildLeft()
	runButton = circle(gui, "Run", "RUN", 60, UDim2.new(0, 72, 1, -RUN_UP))
	hold(runButton, function()
		InputController.touch("Run", true)
	end)
	local function bar(name: string, text: string, order: number, onClick: () -> ()): TextButton
		local button =
			UiKit.button(gui, name, UDim2.fromOffset(76, 40), UDim2.fromOffset(12 + order * 80, 60), onClick)
		button.Text = text
		button.TextSize = 13
		button.Modal = false -- it would free the mouse on a laptop with a touch screen
		button.BackgroundTransparency = IDLE_TRANSPARENCY
		return button
	end
	bar("Menu", "MENU", 0, HomeScreen.toggle)
	bar("Loadout", "LOADOUT", 1, function()
		WeaponPicker.setOpen(true)
	end)
	local scores = bar("Scores", "SCORES", 2, function() end)
	hold(scores, function()
		Scoreboard.setVisible(true)
	end, function()
		Scoreboard.setVisible(false)
	end)
end

local function place()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local view = camera.ViewportSize
	local small = math.min(view.X, view.Y) <= SMALL_SCREEN
	rightScale.Scale = if small then 1 else LARGE_SCALE
	local shift = if small then Vector2.zero else LARGE_SHIFT
	right.Position = UDim2.new(1, shift.X, 1, shift.Y)
	runButton.Position = UDim2.fromOffset(72, math.max(view.Y - RUN_UP, RUN_TOP))
end

-- True while the player is using a touch screen.
function TouchControls.active(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function refresh()
	local touch = TouchControls.active()
	Hud.setTouch(touch)
	if touch then
		-- Closes the chat window over the buttons; Roblox's chat icon reopens it.
		pcall(function()
			StarterGui:SetCore("ChatActive", false)
		end)
	end
	if not touch then
		gui.Enabled = false
		InputController.releaseTouch()
	end
end

function TouchControls.update()
	if not TouchControls.active() then
		return
	end
	local shown = Lobby.state() ~= "Joining" and not UiKit.menuOpen() and not GuiService.MenuIsOpen
	if gui.Enabled ~= shown then
		gui.Enabled = shown
		InputController.releaseTouch() -- a finger may lift while the buttons are away
	end
	-- Nothing to fire while the death replay plays; a tap anywhere skips it.
	local fighting = not ReplayLog.isPlaying()
	right.Visible, runButton.Visible = fighting, fighting
	local character = Players.LocalPlayer.Character
	local carrying = character ~= nil and character:GetAttribute(Melee.ATTRIBUTES.ITEM) ~= nil
	itemButton.Visible, dropButton.Visible = carrying, carrying
	aimButton.Text = if MeleeController.canThrow() then "THROW" else "AIM"
	aimButton.TextColor3 = if InputController.touchAiming() then UiKit.ACCENT else UiKit.TEXT
	runButton.TextColor3 = if InputController.touchRunning() then UiKit.ACCENT else UiKit.TEXT
end

function TouchControls.start()
	gui = UiKit.screen("Touch", 6)
	gui.Enabled = false
	buildRight()
	buildLeft()
	place()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	refresh()
end

return TouchControls
