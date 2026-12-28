--!strict
-- Breaking windows, lanterns, pots, boxes and the like. The server breaks them
-- (GlassService) and marks them; this throws the pieces and plays the crash. The
-- player's own shots break things on their screen at once instead of waiting for
-- the server's answer.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Chunks = require(script.Parent.Chunks)
local AudioController = require(script.Parent.Parent.Audio.AudioController)
local Effects = require(script.Parent.Parent.Weapons.Effects)
local Fragile = require(ReplicatedStorage.Shared.Combat.Fragile)
local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local Glass = {}

local SHOWN = "Shattered" -- attribute on this client only: splinters already thrown
local MAX_DISTANCE = 220 -- studs from the camera; further away it just vanishes
local SPLINTERS = 26
local SPLINTER_COLOR = Color3.fromRGB(206, 228, 236)

local SPLINTER_SIZE, SPLINTER_SPEED = 0.28, 7

-- How the pieces of a loose thing fly.
local PIECES: { [string]: Chunks.Pieces } = {
	Glass = { count = 8, size = 0.2, speed = 9 },
	Pottery = { count = 9, size = 0.4, speed = 9 },
	Wood = { count = 8, size = 0.5, speed = 11 },
	Cardboard = { count = 8, size = 0.55, speed = 8 },
	Produce = { count = 10, size = 0.35, speed = 10 },
}

local SOLID_PIECES: Chunks.Pieces = { count = 18, size = 0.85, speed = 12 }

local fragile = Fragile.filter()

-- A window goes to a cloud of glittering splinters.
local function splinters(pane: BasePart)
	local burst = Instance.new("Part")
	burst.Name = "Splinters"
	burst.Anchored = true
	burst.CanCollide, burst.CanQuery, burst.CanTouch = false, false, false
	burst.Transparency = 1
	burst.Size = pane.Size
	burst.CFrame = pane.CFrame
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(SPLINTER_COLOR)
	emitter.LightInfluence = 1
	emitter.Size = NumberSequence.new(SPLINTER_SIZE, SPLINTER_SIZE * 0.45)
	emitter.Transparency = NumberSequence.new(0.1, 0.8)
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Speed = NumberRange.new(2, SPLINTER_SPEED)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-300, 300)
	emitter.Acceleration = Vector3.new(0, -45, 0)
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.Rate = 0
	emitter.Parent = burst
	burst.Parent = Effects.folder()
	emitter:Emit(SPLINTERS)
	Debris:AddItem(burst, 1)
end

local function hide(part: BasePart)
	part:SetAttribute(SHOWN, true)
	part.Transparency = 1
	part.CanQuery = false
	for _, child in part:GetChildren() do
		if child:IsA("Light") then
			child.Enabled = false
		end
	end
end

local function shatter(hit: BasePart)
	if hit:GetAttribute(SHOWN) then
		return
	end
	local camera = Workspace.CurrentCamera
	local near = camera and (camera.CFrame.Position - hit.Position).Magnitude < MAX_DISTANCE
	local kind = hit:GetAttribute(GlassCast.KIND)
	for _, part in GlassCast.together(hit) do
		if near and type(kind) == "string" then
			Chunks.throw(part, PIECES[kind] or PIECES.Wood)
		elseif near then
			splinters(part)
		end
		hide(part)
	end
	if not near then
		return
	end
	if type(kind) == "string" then
		AudioController.breaking(kind, hit.Position)
	else
		AudioController.glass(hit.Position)
	end
end

-- A crate or a wardrobe the server has broken. Its trim goes with it; the
-- boards fly from the body alone, or one crate would use up every piece.
local function splinter(solid: BasePart)
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - solid.Position).Magnitude > MAX_DISTANCE then
		return
	end
	Chunks.throw(solid, SOLID_PIECES)
	AudioController.breaking("Wood", solid.Position)
end

local function watchSolid(solid: Instance)
	if solid:IsA("BasePart") and solid:GetAttribute(GlassCast.KIND) ~= "Door" then
		solid:GetAttributeChangedSignal(GlassCast.BROKEN):Connect(function()
			splinter(solid)
		end)
	end
end

-- The player has just fired.
function Glass.shot(origin: Vector3, directions: { Vector3 }, range: number)
	local params = fragile()
	local solid = RaycastParams.new()
	solid.FilterDescendantsInstances = { Players.LocalPlayer.Character :: any, Effects.folder() }
	solid.RespectCanCollide = true
	for _, direction in directions do
		GlassCast.along(Workspace, params, solid, origin, direction * range, shatter)
	end
end

local function watch(pane: Instance)
	if not pane:IsA("BasePart") then
		return
	end
	if pane:GetAttribute(GlassCast.BROKEN) then
		pane:SetAttribute(SHOWN, true) -- broken before this player joined
		return
	end
	pane:GetAttributeChangedSignal(GlassCast.BROKEN):Connect(function()
		shatter(pane)
	end)
end

function Glass.start()
	CollectionService:GetInstanceAddedSignal(GlassCast.SOLID_TAG):Connect(watchSolid)
	for _, solid in CollectionService:GetTagged(GlassCast.SOLID_TAG) do
		watchSolid(solid)
	end
	for _, tag in { GlassCast.TAG, GlassCast.LOOSE_TAG } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(watch)
		for _, part in CollectionService:GetTagged(tag) do
			watch(part)
		end
	end
end

return Glass
