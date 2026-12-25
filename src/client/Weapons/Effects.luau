--!strict
-- Placeholder shot effects made from plain parts and lights: muzzle flash,
-- tracer and impact marks (GDD, Visual: muzzle flashes, bullet impacts). No
-- outside assets: impacts throw a small puff with Roblox's built-in particle,
-- coloured by surface (dust, sparks, splinters, glass, sand, water). Flash
-- hiders shrink the flash and suppressors all but remove it. Everything is
-- client-only, non-colliding and kept in one folder that raycasts ignore.
-- Parts are re-used rather than made and destroyed for every shot: a firefight
-- is hundreds of shots a second, and making that many parts causes hitches.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)

local Effects = {}

local FLASH_SECONDS = 0.05
local IMPACT_SECONDS = 6 -- a bullet hole; the oldest is re-used when they run out
local HOLE_STUDS, BODY_MARK_STUDS = 0.13, 0.06
local CASE_SECONDS = 0.7
local CASE_SPIN = 30 -- radians a second
local BODY_IMPACT_SECONDS = 0.08 -- gone before it can hide the target (B-23)
local TRACER_WIDTH = 0.07
local FLASH_COLOR = Color3.fromRGB(255, 214, 140)
local TRACER_COLOR = Color3.fromRGB(255, 236, 180)
local IMPACT_WORLD = Color3.fromRGB(28, 27, 26)
local CASE_COLOR = Color3.fromRGB(196, 152, 72)
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local IMPACT_CHARACTER = Color3.fromRGB(150, 145, 135) -- dust off the uniform; no blood (GDD, Positioning)
local PUFF_PARTICLES = 5
local SPARK_PARTICLES = 7
local BURST_PARTICLES = 3
-- Puff colour by surface (SoundBank.surface groups Roblox materials).
local SURFACE_PUFF: { [string]: Color3 } = {
	Concrete = Color3.fromRGB(170, 165, 158),
	Metal = Color3.fromRGB(255, 210, 120), -- sparks
	Wood = Color3.fromRGB(120, 90, 60),
	Glass = Color3.fromRGB(200, 225, 235),
	Dirt = Color3.fromRGB(190, 165, 120),
	Grass = Color3.fromRGB(110, 120, 80),
	Water = Color3.fromRGB(200, 220, 230),
}

export type FlashStyle = "Normal" | "Hidden" | "Suppressed"

local folder: Folder? = nil

local function effectPart(name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

function Effects.folder(): Folder
	local existing = folder
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "ClientEffects"
	created.Parent = Workspace
	folder = created
	return created
end

-- Spare parts of one kind. Resting parts sit far below the map, which is far
-- cheaper than parenting them in and out for every shot.
type Pool = { free: { Part }, count: number, limit: number, make: () -> Part }

local REST = CFrame.new(0, -5000, 0)
local MAX_FLASHES, MAX_TRACERS, MAX_IMPACTS, MAX_CASES = 40, 220, 120, 24

local function take(pool: Pool): Part?
	local spare = table.remove(pool.free)
	if spare then
		return spare
	end
	if pool.count >= pool.limit then
		return nil -- too many at once to see anyway
	end
	pool.count += 1
	local made = pool.make()
	made.CFrame = REST
	made.Parent = Effects.folder()
	return made
end

local function giveBack(pool: Pool, part: Part)
	part.CFrame = REST
	table.insert(pool.free, part)
end

local flashes: Pool = {
	free = {},
	count = 0,
	limit = MAX_FLASHES,
	make = function(): Part
		local flash = effectPart("MuzzleFlash", Vector3.new(0.25, 0.25, 0.5), FLASH_COLOR, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Name = "Light"
		light.Color = FLASH_COLOR
		light.Enabled = false
		light.Parent = flash
		-- A brief starburst round the core, from Roblox's bundled sparkle.
		local burst = Instance.new("ParticleEmitter")
		burst.Name = "Burst"
		burst.Texture = SPARK_TEXTURE
		burst.Color = ColorSequence.new(FLASH_COLOR)
		burst.LightEmission = 1
		burst.Size = NumberSequence.new(1.1, 0.3)
		burst.Transparency = NumberSequence.new(0.15, 1)
		burst.Lifetime = NumberRange.new(0.03, 0.06)
		burst.Speed = NumberRange.new(4, 9)
		burst.SpreadAngle = Vector2.new(12, 12)
		burst.Rotation = NumberRange.new(0, 360)
		burst.EmissionDirection = Enum.NormalId.Front
		burst.Rate = 0
		burst.Parent = flash
		-- A thin wisp left hanging at the muzzle.
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "Smoke"
		smoke.Texture = SMOKE_TEXTURE
		smoke.Color = ColorSequence.new(Color3.fromRGB(200, 200, 200))
		smoke.Size = NumberSequence.new(0.2, 0.9)
		smoke.Transparency = NumberSequence.new(0.86, 1)
		smoke.Lifetime = NumberRange.new(0.25, 0.45)
		smoke.Speed = NumberRange.new(1, 3)
		smoke.Rotation = NumberRange.new(0, 360)
		smoke.EmissionDirection = Enum.NormalId.Front
		smoke.Rate = 0
		smoke.Parent = flash
		return flash
	end,
}

local tracers: Pool = {
	free = {},
	count = 0,
	limit = MAX_TRACERS,
	make = function(): Part
		return effectPart(
			"Tracer",
			Vector3.new(TRACER_WIDTH, TRACER_WIDTH, 1),
			TRACER_COLOR,
			Enum.Material.Neon
		)
	end,
}

-- Empty cases thrown from the gun on screen. They fall under gravity.
local cases: Pool = {
	free = {},
	count = 0,
	limit = MAX_CASES,
	make = function(): Part
		local case = effectPart("Case", Vector3.new(0.13, 0.045, 0.045), CASE_COLOR, Enum.Material.Metal)
		case.Shape = Enum.PartType.Cylinder
		return case
	end,
}

local function puff(parent: Instance, name: string, texture: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = texture
	emitter.EmissionDirection = Enum.NormalId.Front -- the mark looks out of the surface
	emitter.Rate = 0
	emitter.Parent = parent
	return emitter
end

-- Bullet holes: a flat dark disc, with dust or sparks thrown off the surface.
type Mark = { part: Part, disc: SpecialMesh, dust: ParticleEmitter, sparks: ParticleEmitter, shot: number }
local marks: { Mark } = {}
local nextMark = 1

local function newMark(): Mark
	local part = effectPart("Impact", Vector3.new(0.2, 0.2, 0.05), IMPACT_WORLD, Enum.Material.Slate)
	part.CFrame = REST
	local disc = Instance.new("SpecialMesh")
	disc.MeshType = Enum.MeshType.Sphere -- squashed flat: a round hole
	disc.Parent = part
	local dust = puff(part, "Dust", SMOKE_TEXTURE)
	dust.Size = NumberSequence.new(0.25, 1.1)
	dust.Transparency = NumberSequence.new(0.45, 1)
	dust.Lifetime = NumberRange.new(0.3, 0.6)
	dust.Speed = NumberRange.new(2, 6)
	dust.Drag = 4
	dust.SpreadAngle = Vector2.new(28, 28)
	dust.Rotation = NumberRange.new(0, 360)
	local sparks = puff(part, "Sparks", SPARK_TEXTURE)
	sparks.Size = NumberSequence.new(0.16, 0.02)
	sparks.Transparency = NumberSequence.new(0, 1)
	sparks.Lifetime = NumberRange.new(0.12, 0.3)
	sparks.Speed = NumberRange.new(10, 20)
	sparks.Acceleration = Vector3.new(0, -40, 0)
	sparks.SpreadAngle = Vector2.new(45, 45)
	sparks.LightEmission = 1
	part.Parent = Effects.folder()
	return { part = part, disc = disc, dust = dust, sparks = sparks, shot = 0 }
end

local function takeMark(): Mark
	local mark = marks[nextMark]
	if not mark then
		mark = newMark()
		marks[nextMark] = mark
	end
	nextMark = nextMark % MAX_IMPACTS + 1
	mark.shot += 1
	return mark
end

-- Throws an empty case out of the gun on screen, to the right of `from`.
function Effects.eject(from: CFrame, carried: Vector3)
	local case = take(cases)
	if not case then
		return
	end
	local random = math.random
	case.CFrame = from * CFrame.Angles(0, math.pi / 2, 0)
	case.Anchored = false
	case.AssemblyLinearVelocity = carried
		+ from:VectorToWorldSpace(Vector3.new(7 + random() * 3, 6 + random() * 3, 1 + random() * 2))
	case.AssemblyAngularVelocity = Vector3.new(random() - 0.5, random() - 0.5, random() - 0.5) * CASE_SPIN * 2
	task.delay(CASE_SECONDS, function()
		case.Anchored = true
		giveBack(cases, case)
	end)
end

function Effects.muzzleFlash(position: Vector3, direction: Vector3, style: FlashStyle?)
	local flash = take(flashes)
	if not flash then
		return
	end
	local kind = style or "Normal"
	local scale = if kind == "Normal" then 1 elseif kind == "Hidden" then 0.5 else 0.25
	flash.Size = Vector3.new(0.25, 0.25, 0.5) * scale
	flash.Transparency = if kind == "Suppressed" then 0.7 else 0.2
	flash.CFrame = CFrame.lookAt(position, position + direction)
	local light = flash:FindFirstChild("Light") :: PointLight
	light.Brightness = 3 * scale
	light.Range = 10 * scale
	light.Enabled = kind ~= "Suppressed"
	if kind == "Normal" then
		(flash:FindFirstChild("Burst") :: ParticleEmitter):Emit(BURST_PARTICLES)
	end
	if kind ~= "Suppressed" then
		(flash:FindFirstChild("Smoke") :: ParticleEmitter):Emit(1)
	end
	task.delay(FLASH_SECONDS, function()
		light.Enabled = false
		giveBack(flashes, flash)
	end)
end

-- A tracer to place each frame, or nil when too many are in the air already.
function Effects.newTracer(): Part?
	local tracer = take(tracers)
	if tracer then
		tracer.Transparency = 0.25
	end
	return tracer
end

function Effects.freeTracer(tracer: Part?)
	if tracer then
		giveBack(tracers, tracer)
	end
end

function Effects.placeTracer(tracer: Part, from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	if length < 1e-3 then
		tracer.Transparency = 1
		return
	end
	tracer.Transparency = 0.25
	tracer.Size = Vector3.new(TRACER_WIDTH, TRACER_WIDTH, length)
	tracer.CFrame = CFrame.lookAt((from + to) / 2, to)
end

function Effects.impact(position: Vector3, normal: Vector3, onCharacter: boolean, material: Enum.Material?)
	local mark = takeMark()
	local part, shot = mark.part, mark.shot
	local size = if onCharacter then BODY_MARK_STUDS else HOLE_STUDS
	mark.disc.Scale = Vector3.new(size / 0.2, size / 0.2, 0.3)
	part.Color = if onCharacter then IMPACT_CHARACTER else IMPACT_WORLD
	part.CFrame = CFrame.lookAt(position + normal * 0.005, position + normal)
	if not onCharacter then
		local surface = SoundBank.surface(if material then material.Name else "Concrete")
		if surface == "Metal" then
			mark.sparks.Color = ColorSequence.new(SURFACE_PUFF.Metal)
			mark.sparks:Emit(SPARK_PARTICLES)
		else
			mark.dust.Color = ColorSequence.new(SURFACE_PUFF[surface] or SURFACE_PUFF.Concrete)
			mark.dust:Emit(PUFF_PARTICLES)
		end
	end
	task.delay(if onCharacter then BODY_IMPACT_SECONDS else IMPACT_SECONDS, function()
		if mark.shot == shot then -- not re-used for a newer hit meanwhile
			part.CFrame = REST
		end
	end)
end

return Effects
