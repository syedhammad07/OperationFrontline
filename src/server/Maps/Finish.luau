--!strict
-- The last pass over a finished map: rough stone, brick and rusty plate become
-- smooth painted walls and clean metal. Roblox's own rough materials are busy
-- up close and shimmer from afar. Streets and floors keep their texture, so
-- the ground still reads as ground.

local Finish = {}

local SMOOTH: { [string]: Enum.Material } = {
	Plaster = Enum.Material.SmoothPlastic, -- bumpy from a step away
	Brick = Enum.Material.SmoothPlastic,
	Concrete = Enum.Material.SmoothPlastic,
	Limestone = Enum.Material.SmoothPlastic,
	Sandstone = Enum.Material.SmoothPlastic,
	Marble = Enum.Material.SmoothPlastic,
	Granite = Enum.Material.SmoothPlastic,
	Slate = Enum.Material.SmoothPlastic,
	Basalt = Enum.Material.SmoothPlastic,
	Cobblestone = Enum.Material.SmoothPlastic,
	DiamondPlate = Enum.Material.Metal,
	CorrodedMetal = Enum.Material.Metal,
}

-- Grain and shadow darken a rough wall; the bare colour alone is too bright, and
-- on brick a loud orange.
local PAINT_SHADE = 0.86
local BRICK_SHADE = 0.74
local BRICK_GREY = 0.14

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

-- The paint that looks the way `color` did on the rough material.
local function paintFor(color: Color3, brick: boolean): Color3
	local grey = 0.3 * color.R + 0.59 * color.G + 0.11 * color.B
	local muted = if brick then color:Lerp(Color3.new(grey, grey, grey), BRICK_GREY) else color
	return muted:Lerp(Color3.new(), 1 - (if brick then BRICK_SHADE else PAINT_SHADE))
end

-- Smooths every rough part of `map`; returns how many it changed.
function Finish.smooth(map: Instance, breathe: (() -> ())?): number
	local changed = 0
	for index, item in map:GetDescendants() do
		if breathe and index % BATCH == 0 then
			breathe()
		end
		if not item:IsA("BasePart") then
			continue
		end
		local name = item.Material.Name
		local smooth = SMOOTH[name]
		if smooth and not Finish.isGround(item) then
			if smooth == Enum.Material.SmoothPlastic then
				item.Color = paintFor(item.Color, name == "Brick")
			end
			item.Material = smooth
			changed += 1
		end
	end
	return changed
end

return Finish
