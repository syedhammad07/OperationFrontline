--!strict
-- Placeholder shot effects made from plain parts and lights: muzzle flash,
-- tracer and impact marks (GDD, Visual: muzzle flashes, bullet impacts). No
-- outside assets: impacts throw a small puff with Roblox's built-in particle,
-- coloured by surface (dust, sparks, splinters, glass, sand, water). Flash
-- hiders shrink the flash and suppressors all but remove it. Everything is
-- client-only, non-colliding and kept in one folder that raycasts ignore.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)

local Effects = {}

local FLASH_SECONDS = 0.05
local IMPACT_SECONDS = 0.8
local TRACER_WIDTH = 0.07
local FLASH_COLOR = Color3.fromRGB(255, 214, 140)
local TRACER_COLOR = Color3.fromRGB(255, 236, 180)
local IMPACT_WORLD = Color3.fromRGB(60, 58, 55)
local IMPACT_CHARACTER = Color3.fromRGB(235, 235, 235) -- no blood (GDD, Positioning)
local PUFF_PARTICLES = 6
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

function Effects.muzzleFlash(position: Vector3, direction: Vector3, style: FlashStyle?)
	local kind = style or "Normal"
	local scale = if kind == "Normal" then 1 elseif kind == "Hidden" then 0.5 else 0.25
	local flash =
		effectPart("MuzzleFlash", Vector3.new(0.25, 0.25, 0.5) * scale, FLASH_COLOR, Enum.Material.Neon)
	flash.CFrame = CFrame.lookAt(position, position + direction)
	flash.Transparency = if kind == "Suppressed" then 0.7 else 0.2
	if kind ~= "Suppressed" then
		local light = Instance.new("PointLight")
		light.Color = FLASH_COLOR
		light.Brightness = 3 * scale
		light.Range = 10 * scale
		light.Parent = flash
	end
	flash.Parent = Effects.folder()
	Debris:AddItem(flash, FLASH_SECONDS)
end

function Effects.newTracer(): Part
	local tracer =
		effectPart("Tracer", Vector3.new(TRACER_WIDTH, TRACER_WIDTH, 1), TRACER_COLOR, Enum.Material.Neon)
	tracer.Transparency = 0.25
	tracer.Parent = Effects.folder()
	return tracer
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

-- A short burst of Roblox's default particle, thrown out along the surface normal.
local function puff(mark: BasePart, color: Color3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.25, 0.05)
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Lifetime = NumberRange.new(0.2, 0.45)
	emitter.Speed = NumberRange.new(6, 12)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.EmissionDirection = Enum.NormalId.Front -- the mark looks out of the surface
	emitter.Rate = 0
	emitter.LightEmission = if color == SURFACE_PUFF.Metal then 1 else 0
	emitter.Parent = mark
	emitter:Emit(PUFF_PARTICLES)
end

function Effects.impact(position: Vector3, normal: Vector3, onCharacter: boolean, material: Enum.Material?)
	local size = if onCharacter then Vector3.new(0.2, 0.2, 0.2) else Vector3.new(0.35, 0.35, 0.05)
	local color = if onCharacter then IMPACT_CHARACTER else IMPACT_WORLD
	local mark =
		effectPart("Impact", size, color, if onCharacter then Enum.Material.Neon else Enum.Material.Slate)
	mark.CFrame = CFrame.lookAt(position + normal * 0.02, position + normal)
	mark.Parent = Effects.folder()
	if not onCharacter then
		local surface = SoundBank.surface(if material then material.Name else "Concrete")
		puff(mark, SURFACE_PUFF[surface] or SURFACE_PUFF.Concrete)
	end
	Debris:AddItem(mark, IMPACT_SECONDS)
end

return Effects
