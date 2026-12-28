--!strict
-- What the knife, the stick and the bottle look like. One plan for the item on
-- the ground (made by the server), in the player's own hand and in everyone
-- else's. The grip is at the origin and the item points up along +Y.

local MeleeModels = {}

type Shape = "Block" | "Rod" | "Wedge" -- a rod is a cylinder standing along y
type Piece = {
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Shape,
	transparency: number,
}
export type Built = { part: BasePart, rest: CFrame }

local STEEL = Color3.fromRGB(148, 153, 160)
local EDGE = Color3.fromRGB(214, 218, 224)
local RUBBER = Color3.fromRGB(34, 35, 36)
local GUARD = Color3.fromRGB(58, 60, 64)
local ASH = Color3.fromRGB(156, 118, 78)
local BARK = Color3.fromRGB(118, 84, 54)
local TAPE = Color3.fromRGB(62, 60, 56)
local BOTTLE = Color3.fromRGB(54, 96, 62)
local LABEL = Color3.fromRGB(206, 192, 158)
local CAP = Color3.fromRGB(176, 150, 74)

local METAL, SMOOTH = Enum.Material.Metal, Enum.Material.SmoothPlastic
local WOOD, GLASS = Enum.Material.Wood, Enum.Material.Glass

local function piece(
	name: string,
	shape: Shape,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material,
	transparency: number?
): Piece
	return {
		name = name,
		shape = shape,
		size = size,
		at = at,
		color = color,
		material = material,
		transparency = transparency or 0,
	}
end

local function up(y: number, z: number?): CFrame
	return CFrame.new(0, y, z or 0)
end

local function knife(): { Piece }
	local list = {
		piece("Handle", "Block", Vector3.new(0.1, 0.44, 0.15), up(0), RUBBER, Enum.Material.Rubber),
		piece("Pommel", "Block", Vector3.new(0.11, 0.05, 0.16), up(-0.24), GUARD, METAL),
		piece("Guard", "Block", Vector3.new(0.12, 0.05, 0.3), up(0.245), GUARD, METAL),
		piece("Blade", "Block", Vector3.new(0.03, 0.58, 0.13), up(0.56, 0.015), STEEL, METAL),
		piece("Edge", "Block", Vector3.new(0.016, 0.58, 0.045), up(0.56, -0.065), EDGE, METAL),
		piece("Fuller", "Block", Vector3.new(0.034, 0.4, 0.03), up(0.52, 0.03), GUARD, METAL),
		piece("Tip", "Wedge", Vector3.new(0.026, 0.2, 0.165), up(0.95, -0.003), EDGE, METAL),
	}
	for index = -1, 1 do
		local groove = Vector3.new(0.108, 0.025, 0.156)
		table.insert(list, piece("Groove", "Block", groove, up(index * 0.12), GUARD, SMOOTH))
	end
	return list
end

local function stick(): { Piece }
	return {
		piece("Shaft", "Rod", Vector3.new(0.17, 2.5, 0.17), up(0.8), ASH, WOOD),
		piece("Head", "Rod", Vector3.new(0.21, 0.5, 0.21), up(1.85), ASH:Lerp(BARK, 0.35), WOOD),
		piece("Knot", "Rod", Vector3.new(0.2, 0.09, 0.2), up(1.1), BARK, WOOD),
		piece("Knot", "Rod", Vector3.new(0.19, 0.07, 0.19), up(0.62), BARK, WOOD),
		piece("Wrap", "Rod", Vector3.new(0.19, 0.5, 0.19), up(0), TAPE, Enum.Material.Fabric),
		piece("Butt", "Rod", Vector3.new(0.19, 0.05, 0.19), up(-0.46), BARK, WOOD),
	}
end

-- Held by the neck, so the heavy end strikes.
local function bottle(): { Piece }
	return {
		piece("Neck", "Rod", Vector3.new(0.14, 0.44, 0.14), up(0.02), BOTTLE, GLASS, 0.12),
		piece("Lip", "Rod", Vector3.new(0.17, 0.06, 0.17), up(-0.2), BOTTLE, GLASS, 0.05),
		piece("Cap", "Rod", Vector3.new(0.16, 0.05, 0.16), up(-0.245), CAP, METAL),
		piece("Collar", "Rod", Vector3.new(0.22, 0.1, 0.22), up(0.27), BOTTLE, GLASS, 0.12),
		piece("Shoulder", "Rod", Vector3.new(0.3, 0.1, 0.3), up(0.35), BOTTLE, GLASS, 0.12),
		piece("Body", "Rod", Vector3.new(0.36, 0.62, 0.36), up(0.7), BOTTLE, GLASS, 0.12),
		piece("Label", "Rod", Vector3.new(0.368, 0.3, 0.368), up(0.7), LABEL, SMOOTH),
		piece("Foot", "Rod", Vector3.new(0.33, 0.04, 0.33), up(1.02), BOTTLE:Lerp(Color3.new(), 0.3), GLASS),
	}
end

local PLANS: { [string]: () -> { Piece } } = {
	CombatKnife = knife,
	WoodenStick = stick,
	GlassBottle = bottle,
}

local STAND_UP = CFrame.Angles(0, 0, math.rad(90)) -- Roblox cylinders run along x

-- The parts of an item, unparented, around its grip.
function MeleeModels.build(id: string, scale: number): { Built }
	local plan = PLANS[id]
	local list: { Built } = {}
	for _, item in if plan then plan() else {} do
		local part: BasePart
		local size, rest = item.size * scale, item.at.Rotation + item.at.Position * scale
		if item.shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local plain = Instance.new("Part")
			if item.shape == "Rod" then
				plain.Shape = Enum.PartType.Cylinder
				size = Vector3.new(size.Y, size.X, size.Z)
				rest *= STAND_UP
			end
			part = plain
		end
		part.Name = item.name
		part.Size = size
		part.Color = item.color
		part.Material = item.material
		part.Transparency = item.transparency
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.Massless = true
		part.CFrame = rest
		table.insert(list, { part = part, rest = rest })
	end
	return list
end

return MeleeModels
