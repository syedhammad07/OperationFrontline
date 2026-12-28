--!strict
-- The last pass over a finished map: every wall gets a surface that is calm up
-- close and still real. Rough stone and concrete become soft plaster, whole
-- brick walls stay brick, small brick pieces and pale painted timber go smooth
-- (their grain was larger than they are), and rusty plate becomes clean metal.
-- Streets and floors keep their own texture.

local Finish = {}

local WALLS: { [string]: Enum.Material } = {
	Concrete = Enum.Material.Plaster,
	Limestone = Enum.Material.Plaster,
	Sandstone = Enum.Material.Plaster,
	Marble = Enum.Material.Plaster,
	Granite = Enum.Material.Plaster,
	Slate = Enum.Material.Plaster,
	Basalt = Enum.Material.Plaster,
	Cobblestone = Enum.Material.Plaster,
	DiamondPlate = Enum.Material.Metal,
	CorrodedMetal = Enum.Material.Metal,
}

local BRICK_AREA = 6 -- square studs of face; less than that shows no pattern
local PAINTED = 0.45 -- timber this pale has been painted
local PAINT_SHADE = 0.94 -- bare paint is a touch brighter than grain in shadow

local GROUND_THICK, GROUND_WIDE = 1.5, 8 -- studs
local BATCH = 400 -- parts between breaths

-- Flat and wide like a street, but part of a building: the ends of their names.
local OVERHEAD = { "Parapet", "Roof", "Canopy", "Band", "Eaves", "Beam" }

-- Whether a part is something to walk on, going by its shape and its name.
function Finish.isGround(part: BasePart): boolean
	local size, name = part.Size, part.Name
	if size.Y > GROUND_THICK or size.X <= GROUND_WIDE or size.Z <= GROUND_WIDE then
		return false
	end
	for _, ending in OVERHEAD do
		if string.sub(name, -#ending) == ending then
			return false
		end
	end
	return true
end

local function faceArea(size: Vector3): number
	local thinnest = math.min(size.X, size.Y, size.Z)
	return size.X * size.Y * size.Z / math.max(thinnest, 0.01)
end

local function isPainted(part: BasePart): boolean
	local color = part.Color
	return 0.3 * color.R + 0.59 * color.G + 0.11 * color.B > PAINTED or string.sub(part.Name, -5) == "Frame"
end

-- The material a part that is not ground should have; nil to leave it alone.
local function surfaceFor(part: BasePart): Enum.Material?
	local name = part.Material.Name
	if name == "Brick" then
		return if faceArea(part.Size) < BRICK_AREA then Enum.Material.SmoothPlastic else nil
	elseif name == "Wood" then
		return if isPainted(part) then Enum.Material.SmoothPlastic else nil
	end
	return WALLS[name]
end

-- Gives every wall and fitting of `map` its surface; returns how many changed.
function Finish.surface(map: Instance, breathe: (() -> ())?): number
	local changed = 0
	for index, item in map:GetDescendants() do
		if breathe and index % BATCH == 0 then
			breathe()
		end
		if not item:IsA("BasePart") then
			continue
		end
		local material = surfaceFor(item)
		if material and not Finish.isGround(item) then
			if material == Enum.Material.SmoothPlastic then
				item.Color = item.Color:Lerp(Color3.new(), 1 - PAINT_SHADE)
			end
			item.Material = material
			changed += 1
		end
	end
	return changed
end

return Finish
