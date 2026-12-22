--!strict
-- Shows where a hit came from (AUDIT_2026-12-22, B-12): a red arc around the
-- middle of the screen pointing at the shooter, fading over a second or so. It
-- keeps pointing at the same spot in the world while the player turns. A faint
-- red edge flashes with each hit, stronger for bigger hits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local UiKit = require(script.Parent.UiKit)

local DamageArrows = {}

local ARROWS = 4 -- shooters shown at once; the oldest gives way
local SHOW_SECONDS = 1.6
local FADE_SECONDS = 0.6
local SAME_SHOOTER_STUDS = 8 -- hits from this close together share one arc
local RADIUS = 130 -- pixels from the centre
local ARC_PIECES = 7
local ARC_DEGREES = 42
local COLOR = Color3.fromRGB(235, 55, 45)
local EDGE_SECONDS = 0.45
local EDGE_MAX_ALPHA = 0.4

type Arrow = { frame: Frame, pieces: { Frame }, from: Vector3, untilTime: number }

local arrows: { Arrow } = {}
local edges: { Frame } = {}
local edgeAlpha = 0

-- A curved band, built from short bars around the top of a circle.
local function buildArc(parent: Instance): (Frame, { Frame })
	local holder = Instance.new("Frame")
	holder.Name = "DamageArc"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(RADIUS * 2, RADIUS * 2)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = parent
	local pieces: { Frame } = {}
	local step = ARC_DEGREES / ARC_PIECES
	for index = 1, ARC_PIECES do
		local degrees = -ARC_DEGREES / 2 + step * (index - 0.5)
		local angle = math.rad(degrees)
		local piece = Instance.new("Frame")
		piece.Name = "Piece"
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		-- Thickest in the middle, so it reads as an arrow head.
		local middle = 1 - math.abs(degrees) / (ARC_DEGREES / 2)
		piece.Size =
			UDim2.fromOffset(math.ceil(2 * RADIUS * math.sin(math.rad(step) / 2)) + 2, 4 + 9 * middle)
		piece.Position = UDim2.new(0.5, math.sin(angle) * RADIUS, 0.5, -math.cos(angle) * RADIUS)
		piece.Rotation = degrees
		piece.BackgroundColor3 = COLOR
		piece.BorderSizePixel = 0
		piece.Parent = holder
		table.insert(pieces, piece)
	end
	return holder, pieces
end

local function buildEdges(parent: Instance)
	local sides = {
		{ UDim2.fromScale(1, 0.18), UDim2.fromScale(0, 0), 90 },
		{ UDim2.fromScale(1, 0.18), UDim2.fromScale(0, 0.82), 270 },
		{ UDim2.fromScale(0.12, 1), UDim2.fromScale(0, 0), 0 },
		{ UDim2.fromScale(0.12, 1), UDim2.fromScale(0.88, 0), 180 },
	}
	for _, side in sides do
		local edge = Instance.new("Frame")
		edge.Name = "DamageEdge"
		edge.Size = side[1] :: UDim2
		edge.Position = side[2] :: UDim2
		edge.BackgroundColor3 = COLOR
		edge.BackgroundTransparency = 1
		edge.BorderSizePixel = 0
		edge.Parent = parent
		local fade = Instance.new("UIGradient")
		fade.Rotation = side[3] :: number
		fade.Transparency = NumberSequence.new(0, 1)
		fade.Parent = edge
		table.insert(edges, edge)
	end
end

-- Degrees clockwise from straight ahead to a point in the world, as seen from
-- the camera and ignoring height.
local function bearing(camera: Camera, point: Vector3): number
	local view = camera.CFrame
	local flat = Vector3.new(view.LookVector.X, 0, view.LookVector.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(view.UpVector.X, 0, view.UpVector.Z) -- looking straight up or down
	end
	local forward = flat.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local offset = point - view.Position
	return math.deg(math.atan2(offset:Dot(right), offset:Dot(forward)))
end

function DamageArrows.show(from: Vector3, amount: number)
	local untilTime = os.clock() + SHOW_SECONDS
	edgeAlpha = math.max(edgeAlpha, math.clamp(0.12 + amount / 160, 0, EDGE_MAX_ALPHA))
	local oldest = arrows[1]
	for _, arrow in arrows do
		if arrow.untilTime > os.clock() and (arrow.from - from).Magnitude <= SAME_SHOOTER_STUDS then
			arrow.from, arrow.untilTime = from, untilTime
			return
		end
		if arrow.untilTime < oldest.untilTime then
			oldest = arrow
		end
	end
	oldest.from, oldest.untilTime = from, untilTime
end

local function update(dt: number)
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	for _, arrow in arrows do
		local left = arrow.untilTime - now
		arrow.frame.Visible = left > 0 and camera ~= nil
		if left > 0 and camera then
			arrow.frame.Rotation = bearing(camera, arrow.from)
			local transparency = 1 - math.clamp(left / FADE_SECONDS, 0, 1) * 0.85
			for _, piece in arrow.pieces do
				piece.BackgroundTransparency = transparency
			end
		end
	end
	if edgeAlpha > 0 then
		edgeAlpha = math.max(0, edgeAlpha - dt * EDGE_MAX_ALPHA / EDGE_SECONDS)
		for _, edge in edges do
			edge.BackgroundTransparency = 1 - edgeAlpha
		end
	end
end

local function clear()
	for _, arrow in arrows do
		arrow.untilTime = 0
	end
end

function DamageArrows.start()
	local gui = UiKit.screen("DamageArrows", 5)
	buildEdges(gui)
	for _ = 1, ARROWS do
		local frame, pieces = buildArc(gui)
		table.insert(arrows, { frame = frame, pieces = pieces, from = Vector3.zero, untilTime = 0 })
	end
	Remotes.event("DamageTaken").OnClientEvent:Connect(function(from: unknown, amount: unknown)
		if typeof(from) == "Vector3" and typeof(amount) == "number" then
			DamageArrows.show(from, amount)
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(clear) -- a new life starts clean
	RunService.RenderStepped:Connect(update)
end

return DamageArrows
