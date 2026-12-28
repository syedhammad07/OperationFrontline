--!strict
-- The in-game HUD: crosshair and hit markers (CrosshairView), ammunition and
-- fire mode, reload state and health. "Large HUD text" scales the corner panels
-- up, health shows a number and turns red when low, and an almost empty
-- magazine turns red.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CrosshairView = require(script.Parent.CrosshairView)
local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)
local UiKit = require(script.Parent.UiKit)

local Hud = {}

export type State = {
	weaponName: string,
	magazine: number,
	magazineSize: number,
	reserve: number,
	mode: string,
	reloading: boolean,
	spreadDegrees: number,
	adsProgress: number,
}

-- Something other than a gun in hand: its name, the blows left (nil: no end)
-- and what the keys do.
export type Held = { name: string, uses: number?, hint: string }

export type MarkerKind = CrosshairView.MarkerKind

local TEXT_COLOR = Color3.fromRGB(235, 235, 230)
local WARNING_COLOR = Color3.fromRGB(255, 90, 70)
local HEALTH_COLOR = Color3.fromRGB(120, 220, 120)
local LOW_HEALTH = 0.35
local HEALTH_SIZE = Vector2.new(240, 12)
local TOUCH_HEALTH_WIDTH = 165 -- stops short of the weapon name in the middle
local LOW_MAGAZINE = 0.25 -- part of the magazine left when the count turns red
local LARGE_SCALE = 1.25

type Elements = {
	gui: ScreenGui,
	scale: UIScale,
	crosshair: CrosshairView.View,
	marker: { Frame },
	ammo: TextLabel,
	info: TextLabel,
	healthBack: Frame,
	health: Frame,
	healthText: TextLabel,
}

local elements: Elements? = nil
local updatedAt = os.clock()

local function frame(parent: Instance, name: string, size: UDim2, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function round(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = target
end

local function label(parent: Instance, name: string, position: UDim2, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Position = position
	text.AnchorPoint = Vector2.new(1, 1)
	text.Size = UDim2.fromOffset(360, size + 6)
	text.Font = Enum.Font.GothamBold
	text.TextSize = size
	text.TextColor3 = TEXT_COLOR
	text.TextStrokeTransparency = 0.4
	text.TextXAlignment = Enum.TextXAlignment.Right
	text.RichText = true
	text.Parent = parent
	return text
end

local function build(): Elements
	local gui = Instance.new("ScreenGui")
	gui.Name = "HUD"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- The corner panels scale with "Large HUD text"; the crosshair does not.
	local corners = Instance.new("Frame")
	corners.Name = "Corners"
	corners.BackgroundTransparency = 1
	corners.Size = UDim2.fromScale(1, 1)
	corners.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = corners

	local crosshair = CrosshairView.new(gui)
	local marker = CrosshairView.newMarker(gui)

	local healthBack = frame(
		corners,
		"HealthBack",
		UDim2.fromOffset(HEALTH_SIZE.X, HEALTH_SIZE.Y),
		Color3.fromRGB(20, 20, 20)
	)
	healthBack.AnchorPoint = Vector2.new(0, 1)
	healthBack.Position = UDim2.new(0, 32, 1, -40)
	healthBack.BackgroundTransparency = 0.35
	round(healthBack)
	local health = frame(healthBack, "Health", UDim2.fromScale(1, 1), HEALTH_COLOR)
	health.AnchorPoint = Vector2.zero
	health.Position = UDim2.fromScale(0, 0)
	round(health)
	local healthText = label(corners, "HealthText", UDim2.new(0, 32, 1, -56), 22)
	healthText.AnchorPoint = Vector2.new(0, 1)
	healthText.TextXAlignment = Enum.TextXAlignment.Left

	return {
		gui = gui,
		scale = scale,
		crosshair = crosshair,
		marker = marker,
		ammo = label(corners, "Ammo", UDim2.new(1, -32, 1, -62), 38),
		info = label(corners, "Info", UDim2.new(1, -32, 1, -36), 17),
		healthBack = healthBack,
		health = health,
		healthText = healthText,
	}
end

-- Pixels from screen centre to the edge of the spread cone.
local function coneGapPixels(spreadDegrees: number, camera: Camera): number
	local halfFov = math.rad(camera.FieldOfView) / 2
	local halfHeight = camera.ViewportSize.Y / 2
	return math.tan(math.rad(spreadDegrees)) / math.tan(halfFov) * halfHeight
end

function Hud.start()
	local ui = build()
	elements = ui
	SettingsClient.onChanged(function(settings)
		ui.scale.Scale = if settings.largeText then LARGE_SCALE else 1
	end)
end

-- On a touch screen the bottom corners are under the player's thumbs, so the
-- health and ammunition move in beside the middle.
function Hud.setTouch(touch: boolean)
	local ui = elements
	if not ui then
		return
	end
	if touch then
		ui.healthBack.Size = UDim2.fromOffset(TOUCH_HEALTH_WIDTH, HEALTH_SIZE.Y)
		ui.healthBack.Position = UDim2.new(0.5, -260, 1, -14)
		ui.healthText.Position = UDim2.new(0.5, -260, 1, -30)
		ui.ammo.Position = UDim2.new(0.5, 90, 1, -30)
		ui.info.Position = UDim2.new(0.5, 90, 1, -8)
		return
	end
	ui.healthBack.Size = UDim2.fromOffset(HEALTH_SIZE.X, HEALTH_SIZE.Y)
	ui.healthBack.Position = UDim2.new(0, 32, 1, -40)
	ui.healthText.Position = UDim2.new(0, 32, 1, -56)
	ui.ammo.Position = UDim2.new(1, -32, 1, -62)
	ui.info.Position = UDim2.new(1, -32, 1, -36)
end

function Hud.update(state: State, held: Held?)
	local ui = elements
	local camera = Workspace.CurrentCamera
	if not ui or not camera then
		return
	end
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- Nothing to show on the home screen, while dead or once the match is over.
	local match = ReplicatedStorage:FindFirstChild("Match")
	local phase = match and match:GetAttribute("Phase")
	local over = phase == "Results" or phase == "Vote"
	ui.gui.Enabled = humanoid ~= nil and humanoid.Health > 0 and not over and not UiKit.menuOpen()
	local clock = os.clock()
	CrosshairView.update(
		ui.crosshair,
		SettingsClient.get(),
		coneGapPixels(state.spreadDegrees, camera),
		ui.gui.Enabled and state.adsProgress < 0.5,
		math.min(clock - updatedAt, 0.1)
	)
	updatedAt = clock
	CrosshairView.updateMarker(ui.marker)
	local magazineColor = if state.magazine <= state.magazineSize * LOW_MAGAZINE then "#ff5a46" else "#ebebe6"
	ui.ammo.Text =
		`<font color="{magazineColor}">{state.magazine}</font>  <font transparency="0.4">/ {state.reserve}</font>`
	ui.info.Text = if state.reloading
		then `{state.weaponName}  <font color="#ffc83c">Reloading</font>`
		else `{state.weaponName}  <font color="#a0a09b">{state.mode}</font>`
	if held then
		ui.ammo.Text = if held.uses then `x{held.uses}` else held.name
		ui.info.Text = if held.uses
			then `{held.name}  <font color="#a0a09b">{held.hint}</font>`
			else `<font color="#a0a09b">{held.hint}</font>`
	end
	local fraction = if humanoid and humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 0
	fraction = math.clamp(fraction, 0, 1)
	ui.health.Size = UDim2.fromScale(fraction, 1)
	ui.health.BackgroundColor3 = if fraction <= LOW_HEALTH then WARNING_COLOR else HEALTH_COLOR
	ui.healthText.Text = if humanoid then `{math.ceil(humanoid.Health)}` else ""
	ui.healthText.TextColor3 = if fraction <= LOW_HEALTH then WARNING_COLOR else TEXT_COLOR
end

function Hud.hitMarker(kind: MarkerKind)
	CrosshairView.hit(kind)
end

return Hud
