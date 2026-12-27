--!strict
-- The crosshair and the hit marker. The lines open with the gun's real spread,
-- kick out a little with each shot and glide back, carry a thin dark edge so
-- they read on a white wall as well as in a dark room, and turn red over an
-- enemy who can be hit. Every part of that can be changed or switched off in
-- Settings, which draws a sample of the same crosshair.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local Settings = require(ReplicatedStorage.Shared.Settings.Settings)

local Outlines = require(script.Parent.Parent.Effects.Outlines)

local CrosshairView = {}

export type Look = { gap: number, color: Color3, visible: boolean }
export type View = {
	lines: { Frame },
	edges: { UIStroke },
	dot: Frame,
	ring: Frame,
	ringStroke: UIStroke,
	ringEdge: UIStroke,
}
export type MarkerKind = "Body" | "Head" | "Kill"

local GLIDE_PER_SECOND = 22 -- how fast the lines follow the spread
local KICK_PIXELS = 5 -- added by a shot
local KICK_LIMIT = 14
local KICK_FADE_PER_SECOND = 14
local EDGE_COLOR = Color3.new()
local EDGE_TRANSPARENCY = 0.35
local ENEMY_COLOR = Color3.fromRGB(255, 64, 56)
local ENEMY_RANGE = 500
local LOOK_SECONDS = 0.05 -- between checks for an enemy under the crosshair
local MARKER_COLORS: { [MarkerKind]: Color3 } = {
	Body = Color3.fromRGB(255, 255, 255),
	Head = Color3.fromRGB(255, 200, 60),
	Kill = Color3.fromRGB(255, 60, 50),
}
local MARKER_SECONDS: { [MarkerKind]: number } = { Body = 0.2, Head = 0.26, Kill = 0.42 }
local MARKER_LENGTH: { [MarkerKind]: number } = { Body = 9, Head = 11, Kill = 14 }
local MARKER_NEAR, MARKER_POP = 8, 7 -- pixels from the middle; how far it jumps out
-- Up, down, left, right. The T style leaves out the first.
local DIRECTIONS = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }

local shownGap: number? = nil
local kick = 0
local enemyAhead = false
local lookedAt = 0
local markerKind: MarkerKind = "Body"
local markerAt = -math.huge

local function frame(parent: Instance, name: string): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.Position = UDim2.fromScale(0.5, 0.5)
	made.BorderSizePixel = 0
	made.Parent = parent
	return made
end

local function stroke(parent: Instance, name: string): UIStroke
	local made = Instance.new("UIStroke")
	made.Name = name
	made.Thickness = 1
	made.Color = EDGE_COLOR
	made.Parent = parent
	return made
end

local function round(target: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = target
end

function CrosshairView.new(parent: Instance): View
	local lines, edges = {}, {}
	for index = 1, 4 do
		local line = frame(parent, `Crosshair{index}`)
		table.insert(lines, line)
		table.insert(edges, stroke(line, "Edge"))
	end
	local dot = frame(parent, "CrosshairDot")
	round(dot)
	table.insert(edges, stroke(dot, "Edge"))
	local ring = frame(parent, "CrosshairRing")
	ring.BackgroundTransparency = 1
	round(ring)
	-- The ring's dark edge is a second, slightly thicker ring under the first.
	local back = frame(ring, "EdgeRing")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundTransparency = 1
	back.ZIndex = 0
	round(back)
	return {
		lines = lines,
		edges = edges,
		dot = dot,
		ring = ring,
		ringStroke = stroke(ring, "Stroke"),
		ringEdge = stroke(back, "Edge"),
	}
end

function CrosshairView.color(settings: Settings.Settings): Color3
	local rgb = Settings.CROSSHAIR_COLORS[settings.crosshairColor] or { 255, 255, 255 }
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function CrosshairView.draw(view: View, settings: Settings.Settings, look: Look)
	local style = settings.crosshairStyle
	local transparency = 1 - settings.crosshairOpacity
	local thickness, length = settings.crosshairThickness, settings.crosshairSize
	local edge = if settings.crosshairOutline then math.max(EDGE_TRANSPARENCY, transparency) else 1
	for _, item in view.edges do
		item.Transparency = edge
	end
	local hasLines = style == "Cross" or style == "CrossDot" or style == "T"
	local offset = math.floor(look.gap + 0.5) + length / 2
	for index, line in view.lines do
		local direction = DIRECTIONS[index]
		line.Size = if index <= 2
			then UDim2.fromOffset(thickness, length)
			else UDim2.fromOffset(length, thickness)
		line.Position = UDim2.new(0.5, direction.X * offset, 0.5, direction.Y * offset)
		line.BackgroundColor3 = look.color
		line.BackgroundTransparency = transparency
		line.Visible = look.visible and hasLines and not (style == "T" and index == 1)
	end
	local dotSize = thickness + 1
	view.dot.Size = UDim2.fromOffset(dotSize, dotSize)
	view.dot.BackgroundColor3 = look.color
	view.dot.BackgroundTransparency = transparency
	view.dot.Visible = look.visible and (style == "Dot" or style == "CrossDot")
	local diameter = math.max(length, look.gap * 2)
	view.ring.Size = UDim2.fromOffset(diameter, diameter)
	view.ringStroke.Color = look.color
	view.ringStroke.Thickness = thickness
	view.ringStroke.Transparency = transparency
	view.ringEdge.Thickness = thickness + 1
	view.ringEdge.Transparency = edge
	view.ring.Visible = look.visible and style == "Circle"
end

-- Whether the middle of the screen is on an enemy with nothing in the way.
local function overEnemy(camera: Camera): boolean
	local params = RaycastParams.new()
	local own = Players.LocalPlayer.Character
	params.FilterDescendantsInstances = if own then { own, camera } else { camera }
	-- The same ray as a bullet, so a window or a plant does not hide the enemy.
	local reach = camera.CFrame.LookVector * ENEMY_RANGE
	local hit = HitCast.cast(Workspace, camera.CFrame.Position, reach, params)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while model and not model:FindFirstChildOfClass("Humanoid") do
		model = model:FindFirstAncestorOfClass("Model") -- a hat or a pouch: look further up
	end
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and Outlines.isEnemy(model :: Model)
end

-- A shot was fired: the lines jump out and glide back.
function CrosshairView.fired()
	kick = math.min(kick + KICK_PIXELS, KICK_LIMIT)
end

-- One frame of the crosshair in play. `coneGap` is the real spread in pixels.
function CrosshairView.update(
	view: View,
	settings: Settings.Settings,
	coneGap: number,
	visible: boolean,
	dt: number
)
	kick *= math.exp(-KICK_FADE_PER_SECOND * dt)
	local wanted = settings.crosshairGap
	if settings.crosshairMotion then
		wanted = math.max(wanted, coneGap) + kick
	end
	local from = shownGap or wanted
	local gap = from + (wanted - from) * (1 - math.exp(-GLIDE_PER_SECOND * dt))
	shownGap = gap
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	if settings.crosshairEnemy and visible and camera then
		if now - lookedAt >= LOOK_SECONDS then
			lookedAt = now
			enemyAhead = overEnemy(camera)
		end
	else
		enemyAhead = false
	end
	CrosshairView.draw(view, settings, {
		gap = gap,
		color = if enemyAhead then ENEMY_COLOR else CrosshairView.color(settings),
		visible = visible,
	})
end

function CrosshairView.newMarker(parent: Instance): { Frame }
	local marker = {}
	for index = 1, 4 do
		local line = frame(parent, `HitMarker{index}`)
		line.Rotation = 45 + 90 * index + 90
		line.Visible = false
		stroke(line, "Edge")
		table.insert(marker, line)
	end
	return marker
end

-- A hit marker. A kill outranks the body hit that arrives with it.
function CrosshairView.hit(kind: MarkerKind)
	local now = os.clock()
	if markerKind == "Kill" and kind ~= "Kill" and now - markerAt < MARKER_SECONDS.Kill / 2 then
		return
	end
	markerKind, markerAt = kind, now
end

-- The marker jumps out from the middle, settles and fades.
function CrosshairView.updateMarker(marker: { Frame })
	local progress = (os.clock() - markerAt) / MARKER_SECONDS[markerKind]
	local shown = progress < 1
	local distance = MARKER_NEAR + MARKER_POP * math.max(0, 1 - progress * 2.5) ^ 2
	local fade = math.clamp((progress - 0.5) * 2, 0, 1)
	local length = MARKER_LENGTH[markerKind]
	for index, line in marker do
		line.Visible = shown
		if shown then
			local angle = math.rad(45 + 90 * index)
			local reach = distance + length / 2
			line.Position = UDim2.new(0.5, math.cos(angle) * reach, 0.5, math.sin(angle) * reach)
			line.Size = UDim2.fromOffset(2, length)
			line.BackgroundColor3 = MARKER_COLORS[markerKind]
			line.BackgroundTransparency = fade
			local edge = line:FindFirstChildOfClass("UIStroke")
			if edge then
				edge.Transparency = math.max(EDGE_TRANSPARENCY, fade)
			end
		end
	end
end

return CrosshairView
