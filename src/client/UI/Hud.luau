--!strict
-- The in-game HUD: crosshair sized to the real spread cone, ammunition and
-- fire mode, reload state, health, and hit markers (white for a body hit,
-- gold for a headshot, red for a kill). Built from code so it is in source
-- control. M6: the crosshair follows the player's settings (style, colour,
-- size, gap, thickness, opacity), "Large HUD text" scales the corner panels
-- up, health shows a number and turns red when low, and an almost empty
-- magazine turns red.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Settings = require(ReplicatedStorage.Shared.Settings.Settings)

local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)

local Hud = {}

export type State = {
	weaponName: string,
	magazine: number,
	reserve: number,
	mode: string,
	reloading: boolean,
	spreadDegrees: number,
	adsProgress: number,
}

export type MarkerKind = "Body" | "Head" | "Kill"

local MARKER_SECONDS = 0.18
local MARKER_COLORS: { [MarkerKind]: Color3 } = {
	Body = Color3.fromRGB(255, 255, 255),
	Head = Color3.fromRGB(255, 200, 60),
	Kill = Color3.fromRGB(235, 60, 50),
}
local TEXT_COLOR = Color3.fromRGB(235, 235, 230)
local WARNING_COLOR = Color3.fromRGB(255, 90, 70)
local HEALTH_COLOR = Color3.fromRGB(120, 220, 120)
local LOW_HEALTH = 0.35
local LOW_MAGAZINE = 5 -- rounds left before the count turns red
local MARKER_DISTANCE = 10
local LARGE_SCALE = 1.25

type Elements = {
	gui: ScreenGui,
	scale: UIScale,
	lines: { Frame },
	dot: Frame,
	ring: Frame,
	ringStroke: UIStroke,
	marker: { Frame },
	ammo: TextLabel,
	info: TextLabel,
	health: Frame,
	healthText: TextLabel,
}

local elements: Elements? = nil
local markerUntil = 0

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

local function buildCrosshair(gui: ScreenGui): ({ Frame }, Frame, Frame, UIStroke)
	local lines: { Frame } = {}
	for index = 1, 4 do
		table.insert(lines, frame(gui, `Crosshair{index}`, UDim2.fromOffset(2, 8), TEXT_COLOR))
	end
	local dot = frame(gui, "CrosshairDot", UDim2.fromOffset(4, 4), TEXT_COLOR)
	round(dot)
	local ring = frame(gui, "CrosshairRing", UDim2.fromOffset(20, 20), TEXT_COLOR)
	ring.BackgroundTransparency = 1
	round(ring)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = TEXT_COLOR
	stroke.Parent = ring
	return lines, dot, ring, stroke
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

	local lines, dot, ring, ringStroke = buildCrosshair(gui)

	local marker: { Frame } = {}
	for index = 1, 4 do
		local angle = math.rad(45 + 90 * index)
		local line = frame(gui, `HitMarker{index}`, UDim2.fromOffset(2, 9), TEXT_COLOR)
		line.Rotation = 45 + 90 * index + 90
		line.Position =
			UDim2.new(0.5, math.cos(angle) * MARKER_DISTANCE, 0.5, math.sin(angle) * MARKER_DISTANCE)
		line.Visible = false
		table.insert(marker, line)
	end

	local healthBack = frame(corners, "HealthBack", UDim2.fromOffset(240, 12), Color3.fromRGB(20, 20, 20))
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
		lines = lines,
		dot = dot,
		ring = ring,
		ringStroke = ringStroke,
		marker = marker,
		ammo = label(corners, "Ammo", UDim2.new(1, -32, 1, -62), 38),
		info = label(corners, "Info", UDim2.new(1, -32, 1, -36), 17),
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

local function crosshairColor(settings: Settings.Settings): Color3
	local rgb = Settings.CROSSHAIR_COLORS[settings.crosshairColor] or { 255, 255, 255 }
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function placeCrosshair(ui: Elements, state: State, camera: Camera)
	local settings = SettingsClient.get()
	local style = settings.crosshairStyle
	local visible = state.adsProgress < 0.5
	local color = crosshairColor(settings)
	local transparency = 1 - settings.crosshairOpacity
	local thickness = settings.crosshairThickness
	local length = settings.crosshairSize
	-- The lines open with the real spread, never closer than the chosen gap.
	local gap = math.max(settings.crosshairGap, coneGapPixels(state.spreadDegrees, camera))
	local offset = gap + length / 2
	local showLines = visible and (style == "Cross" or style == "CrossDot")
	local positions =
		{ Vector2.new(0, -offset), Vector2.new(0, offset), Vector2.new(-offset, 0), Vector2.new(offset, 0) }
	for index, line in ui.lines do
		local vertical = index <= 2
		line.Size = if vertical
			then UDim2.fromOffset(thickness, length)
			else UDim2.fromOffset(length, thickness)
		line.Position = UDim2.new(0.5, positions[index].X, 0.5, positions[index].Y)
		line.BackgroundColor3 = color
		line.BackgroundTransparency = transparency
		line.Visible = showLines
	end
	local dotSize = thickness + 2
	ui.dot.Size = UDim2.fromOffset(dotSize, dotSize)
	ui.dot.BackgroundColor3 = color
	ui.dot.BackgroundTransparency = transparency
	ui.dot.Visible = visible and (style == "Dot" or style == "CrossDot")
	local diameter = math.max(length, gap * 2)
	ui.ring.Size = UDim2.fromOffset(diameter, diameter)
	ui.ringStroke.Color = color
	ui.ringStroke.Thickness = thickness
	ui.ringStroke.Transparency = transparency
	ui.ring.Visible = visible and style == "Circle"
end

function Hud.start()
	local ui = build()
	elements = ui
	SettingsClient.onChanged(function(settings)
		ui.scale.Scale = if settings.largeText then LARGE_SCALE else 1
	end)
end

function Hud.update(state: State)
	local ui = elements
	local camera = Workspace.CurrentCamera
	if not ui or not camera then
		return
	end
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	-- Nothing to show on the home screen or while dead.
	ui.gui.Enabled = humanoid ~= nil and humanoid.Health > 0
	placeCrosshair(ui, state, camera)
	local magazineColor = if state.magazine <= LOW_MAGAZINE then "#ff5a46" else "#ebebe6"
	ui.ammo.Text =
		`<font color="{magazineColor}">{state.magazine}</font>  <font transparency="0.4">/ {state.reserve}</font>`
	ui.info.Text = if state.reloading
		then `{state.weaponName}  ·  RELOADING`
		else `{state.weaponName}  ·  {string.upper(state.mode)}`
	local fraction = if humanoid and humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 0
	fraction = math.clamp(fraction, 0, 1)
	ui.health.Size = UDim2.fromScale(fraction, 1)
	ui.health.BackgroundColor3 = if fraction <= LOW_HEALTH then WARNING_COLOR else HEALTH_COLOR
	ui.healthText.Text = if humanoid then `{math.ceil(humanoid.Health)}` else ""
	ui.healthText.TextColor3 = if fraction <= LOW_HEALTH then WARNING_COLOR else TEXT_COLOR
	local showMarker = os.clock() < markerUntil
	for _, line in ui.marker do
		line.Visible = showMarker
	end
end

function Hud.hitMarker(kind: MarkerKind)
	local ui = elements
	if not ui then
		return
	end
	markerUntil = os.clock() + MARKER_SECONDS
	for _, line in ui.marker do
		line.BackgroundColor3 = MARKER_COLORS[kind]
	end
end

return Hud
