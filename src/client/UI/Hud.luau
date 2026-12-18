--!strict
-- Grey-box in-game HUD for M2: crosshair sized to the real spread cone,
-- ammunition and fire mode, reload state, health, and hit markers (white for
-- a body hit, gold for a headshot, red for a kill). Built from code so it is
-- in source control. The designed HUD replaces this in M6.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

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
local LINE_LENGTH = 8
local LINE_WIDTH = 2
local MIN_GAP = 3
local MARKER_DISTANCE = 10

type Elements = {
	gui: ScreenGui,
	crosshair: { Frame },
	marker: { Frame },
	ammo: TextLabel,
	info: TextLabel,
	health: Frame,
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

local function label(parent: Instance, name: string, position: UDim2, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Position = position
	text.AnchorPoint = Vector2.new(1, 1)
	text.Size = UDim2.fromOffset(320, size + 6)
	text.Font = Enum.Font.GothamMedium
	text.TextSize = size
	text.TextColor3 = TEXT_COLOR
	text.TextStrokeTransparency = 0.6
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

	local crosshair: { Frame } = {}
	for index = 1, 4 do
		local vertical = index <= 2
		local size = if vertical
			then UDim2.fromOffset(LINE_WIDTH, LINE_LENGTH)
			else UDim2.fromOffset(LINE_LENGTH, LINE_WIDTH)
		table.insert(crosshair, frame(gui, `Crosshair{index}`, size, TEXT_COLOR))
	end

	local marker: { Frame } = {}
	for index = 1, 4 do
		local angle = math.rad(45 + 90 * index)
		local line = frame(gui, `HitMarker{index}`, UDim2.fromOffset(LINE_WIDTH, 9), TEXT_COLOR)
		line.Rotation = 45 + 90 * index + 90
		line.Position =
			UDim2.new(0.5, math.cos(angle) * MARKER_DISTANCE, 0.5, math.sin(angle) * MARKER_DISTANCE)
		line.Visible = false
		table.insert(marker, line)
	end

	local healthBack = frame(gui, "HealthBack", UDim2.fromOffset(220, 8), Color3.fromRGB(30, 30, 30))
	healthBack.AnchorPoint = Vector2.new(0, 1)
	healthBack.Position = UDim2.new(0, 32, 1, -32)
	healthBack.BackgroundTransparency = 0.4
	local health = frame(healthBack, "Health", UDim2.fromScale(1, 1), TEXT_COLOR)
	health.AnchorPoint = Vector2.zero
	health.Position = UDim2.fromScale(0, 0)

	return {
		gui = gui,
		crosshair = crosshair,
		marker = marker,
		ammo = label(gui, "Ammo", UDim2.new(1, -32, 1, -58), 34),
		info = label(gui, "Info", UDim2.new(1, -32, 1, -32), 16),
		health = health,
	}
end

-- Pixels from screen centre to the edge of the spread cone.
local function coneGapPixels(spreadDegrees: number, camera: Camera): number
	local halfFov = math.rad(camera.FieldOfView) / 2
	local halfHeight = camera.ViewportSize.Y / 2
	return math.tan(math.rad(spreadDegrees)) / math.tan(halfFov) * halfHeight
end

local function placeCrosshair(ui: Elements, state: State, camera: Camera)
	local gap = math.max(MIN_GAP, coneGapPixels(state.spreadDegrees, camera))
	local offset = gap + LINE_LENGTH / 2
	local positions =
		{ Vector2.new(0, -offset), Vector2.new(0, offset), Vector2.new(-offset, 0), Vector2.new(offset, 0) }
	local visible = state.adsProgress < 0.5
	for index, line in ui.crosshair do
		line.Position = UDim2.new(0.5, positions[index].X, 0.5, positions[index].Y)
		line.Visible = visible
	end
end

function Hud.start()
	elements = build()
end

function Hud.update(state: State)
	local ui = elements
	local camera = Workspace.CurrentCamera
	if not ui or not camera then
		return
	end
	placeCrosshair(ui, state, camera)
	ui.ammo.Text = `{state.magazine}  <font transparency="0.4">/ {state.reserve}</font>`
	ui.info.Text = if state.reloading
		then `{state.weaponName}  ·  RELOADING`
		else `{state.weaponName}  ·  {string.upper(state.mode)}`
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local fraction = if humanoid and humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 0
	ui.health.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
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
