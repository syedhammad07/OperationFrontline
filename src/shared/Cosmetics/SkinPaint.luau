--!strict
-- What colour and material a skin gives one piece of a gun. Patterns are laid
-- over a gun piece by piece: camouflage picks a close tone for each (the blotches
-- come from the material: Pebble, Rock and Grass are mottled), and a fade runs
-- from the muzzle to the stock. Pure, so the tests can check every skin.

local CatalogTypes = require("./CatalogTypes")

local SkinPaint = {}

type Item = CatalogTypes.Item
type RGB = CatalogTypes.RGB

local CAMO_STEPS = 9 -- from muzzle to stock

-- A stable number from a piece's name and place, so a gun always looks the same.
local function hash(text: string): number
	local value = 7
	for index = 1, #text do
		value = (value * 31 + string.byte(text, index)) % 65521
	end
	return value
end

local function mix(a: RGB, b: RGB, amount: number): RGB
	return {
		a[1] + (b[1] - a[1]) * amount,
		a[2] + (b[2] - a[2]) * amount,
		a[3] + (b[3] - a[3]) * amount,
	}
end

-- `role` is "body", "furniture" or "metal"; `along` runs from 0 at the muzzle to
-- 1 at the stock. Returns nil for a piece the skin leaves alone.
function SkinPaint.color(skin: Item, role: string, name: string, along: number): RGB?
	local base = skin.colors[role]
	local finish = skin.finish
	local tones = finish and finish.tones
	if not base or not finish or not tones or role == "metal" then
		return base
	end
	local place = math.clamp(along, 0, 1)
	if finish.pattern == "Camo" then
		return tones[hash(`{name}{math.floor(place * CAMO_STEPS)}`) % #tones + 1]
	elseif finish.pattern == "Fade" then
		local step = place * (#tones - 1)
		local index = math.min(math.floor(step) + 1, #tones - 1)
		return mix(tones[index], tones[index + 1], step - (index - 1))
	end
	return base
end

-- The Roblox material this skin puts on a role, or nil to keep the gun's own.
function SkinPaint.material(skin: Item, role: string): string?
	local materials = skin.finish and skin.finish.materials
	return materials and materials[role]
end

return SkinPaint
