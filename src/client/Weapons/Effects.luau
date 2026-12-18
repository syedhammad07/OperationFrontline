--!strict
-- Placeholder shot effects made from plain parts and lights: muzzle flash,
-- tracer and impact marks (GDD, Visual: muzzle flashes, bullet impacts). No
-- outside assets; particle and sound work replaces these in M4. Everything is
-- client-only, non-colliding and kept in one folder that raycasts ignore.

local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Effects = {}

local FLASH_SECONDS = 0.05
local IMPACT_SECONDS = 0.8
local TRACER_WIDTH = 0.07
local FLASH_COLOR = Color3.fromRGB(255, 214, 140)
local TRACER_COLOR = Color3.fromRGB(255, 236, 180)
local IMPACT_WORLD = Color3.fromRGB(60, 58, 55)
local IMPACT_CHARACTER = Color3.fromRGB(235, 235, 235) -- no blood (GDD, Positioning)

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

function Effects.muzzleFlash(position: Vector3, direction: Vector3)
	local flash = effectPart("MuzzleFlash", Vector3.new(0.25, 0.25, 0.5), FLASH_COLOR, Enum.Material.Neon)
	flash.CFrame = CFrame.lookAt(position, position + direction)
	flash.Transparency = 0.2
	local light = Instance.new("PointLight")
	light.Color = FLASH_COLOR
	light.Brightness = 3
	light.Range = 10
	light.Parent = flash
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

function Effects.impact(position: Vector3, normal: Vector3, onCharacter: boolean)
	local size = if onCharacter then Vector3.new(0.2, 0.2, 0.2) else Vector3.new(0.35, 0.35, 0.05)
	local color = if onCharacter then IMPACT_CHARACTER else IMPACT_WORLD
	local mark =
		effectPart("Impact", size, color, if onCharacter then Enum.Material.Neon else Enum.Material.Slate)
	mark.CFrame = CFrame.lookAt(position + normal * 0.02, position + normal)
	mark.Parent = Effects.folder()
	Debris:AddItem(mark, IMPACT_SECONDS)
end

return Effects
