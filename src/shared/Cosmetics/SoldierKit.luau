--!strict
-- What a player has equipped, as something SoldierGear can put on a soldier.

local Catalog = require("./Catalog")
local Headgear = require("./Headgear")
local SoldierGear = require("./SoldierGear")

local SoldierKit = {}

export type Kit = SoldierGear.Kit

local function rgb(triple: { number }): Color3
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

local function maybe(triple: { number }?): Color3?
	return if triple then rgb(triple) else nil
end

-- Unknown ids fall back to the default outfit and a bare head.
function SoldierKit.of(outfitId: string, headgearId: string): Kit
	local outfit = Catalog.get("Outfit", outfitId)
		or Catalog.get("Outfit", Catalog.DEFAULT_OUTFIT) :: Catalog.Item
	local hat = Catalog.get("Headgear", headgearId)
	local colors = outfit.colors
	return {
		shirt = rgb(colors.shirt),
		pants = rgb(colors.pants),
		carrier = maybe(colors.carrier),
		pouch = maybe(colors.pouch),
		rig = outfit.style,
		headgear = if hat
			then { style = hat.style :: string, main = rgb(hat.colors.main), trim = rgb(hat.colors.trim) }
			else nil,
	}
end

local function hex(color: Color3?): string
	return if color then color:ToHex() else "-"
end

-- Two kits with the same key look the same.
function SoldierKit.key(kit: Kit): string
	local hat = kit.headgear
	local worn = if hat then `{hat.style}/{hex(hat.main)}/{hex(hat.trim)}` else "-"
	return `{hex(kit.shirt)}|{hex(kit.pants)}|{hex(kit.carrier)}|{hex(kit.pouch)}|{kit.rig or "-"}|{worn}`
end

function SoldierKit.hidesHair(kit: Kit): boolean
	local style = kit.headgear and Headgear.get(kit.headgear.style)
	return style ~= nil and style.hidesHair
end

function SoldierKit.hidesBeard(kit: Kit): boolean
	local style = kit.headgear and Headgear.get(kit.headgear.style)
	return style ~= nil and style.hidesBeard
end

return SoldierKit
