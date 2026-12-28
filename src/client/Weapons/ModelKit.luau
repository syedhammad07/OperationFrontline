--!strict
-- What the gun plans share: their colours, and shorthand for a part and for
-- the two hands.

local GunParts = require(script.Parent.GunParts)

local ModelKit = {}

type PartSpec = GunParts.PartSpec

ModelKit.BLACK = Color3.fromRGB(62, 63, 66)
ModelKit.GUNMETAL = Color3.fromRGB(88, 90, 94)
ModelKit.STEEL = Color3.fromRGB(150, 152, 156)
ModelKit.SLATE = Color3.fromRGB(84, 96, 108)
ModelKit.GREY = Color3.fromRGB(98, 101, 104)
ModelKit.TAN = Color3.fromRGB(158, 134, 98)
ModelKit.EARTH = Color3.fromRGB(102, 88, 70)
ModelKit.OLIVE = Color3.fromRGB(92, 98, 68)
ModelKit.WOOD = Color3.fromRGB(134, 80, 42)
ModelKit.DARK_WOOD = Color3.fromRGB(96, 56, 34)
ModelKit.BRASS = Color3.fromRGB(190, 134, 78)

function ModelKit.part(name: string, size: { number }, offset: { number }): PartSpec
	return {
		name = name,
		size = Vector3.new(size[1], size[2], size[3]),
		offset = Vector3.new(offset[1], offset[2], offset[3]),
	}
end

local part = ModelKit.part

-- Adds the hands: the right on the grip, the left under the barrel.
function ModelKit.withArms(
	parts: { PartSpec },
	gripZ: number,
	supportZ: number,
	supportY: number?
): { PartSpec }
	local all = table.clone(parts)
	table.insert(all, part("RightHand", { 0.3, 0.3, 0.3 }, { 0, -0.25, gripZ }))
	table.insert(all, part("LeftHand", { 0.3, 0.3, 0.3 }, { -0.05, supportY or -0.2, supportZ }))
	return all
end

return ModelKit
