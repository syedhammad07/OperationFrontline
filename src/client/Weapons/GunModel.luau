--!strict
-- Builds a gun's parts from GunDetail and paints skins on them. Used twice:
-- for the first-person view (ViewModel, with arms and fine detail) and for the
-- gun in a soldier's hands that everyone else sees (WorldGuns, without them).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local SkinPaint = require(ReplicatedStorage.Shared.Cosmetics.SkinPaint)
local GunDetail = require(script.Parent.GunDetail)
local PlaceholderModels = require(script.Parent.PlaceholderModels)

local GunModel = {}

local Shapes = ReplicatedStorage:WaitForChild("GunShapes")
local PLAIN: { [string]: Enum.PartType } = { Ball = Enum.PartType.Ball, Wedge = Enum.PartType.Wedge }

export type Skin = Catalog.Item
export type Built = {
	part: BasePart,
	group: GunDetail.Group,
	rest: CFrame, -- relative to the gun's own origin
	role: GunDetail.Role?,
	color: Color3, -- the gun's own, for when the skin comes off
	material: Enum.Material,
}

-- The attachments named in a player's AttActive_<gun> text.
function GunModel.fitted(text: unknown): GunDetail.Fitted
	local set: GunDetail.Fitted = {}
	if typeof(text) == "string" and text ~= "" then
		for _, id in Attachments.decode(text) do
			set[id] = true
		end
	end
	return set
end

local function makePart(piece: GunDetail.Piece): (BasePart, CFrame)
	local rest = piece.cframe
	local part: BasePart
	local solid = Shapes:FindFirstChild(piece.shape)
	if solid then
		part = solid:Clone() :: BasePart
		part.Size = piece.size
	else
		local plain = Instance.new("Part")
		if piece.shape == "Cylinder" then
			-- Roblox cylinders run along x; ours along z.
			plain.Shape = Enum.PartType.Cylinder
			plain.Size = Vector3.new(piece.size.Z, piece.size.Y, piece.size.X)
			rest *= CFrame.Angles(0, math.pi / 2, 0)
		else
			plain.Shape = PLAIN[piece.shape] or Enum.PartType.Block
			plain.Size = piece.size
		end
		part = plain
	end
	part.Name = piece.name
	part.Anchored = false
	part.Color = piece.color
	part.Material = (Enum.Material :: any)[piece.material]
	part.Transparency = piece.transparency
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = rest
	return part, rest
end

local function assemble(pieces: { GunDetail.Piece }, arms: boolean, fine: boolean): { Built }
	local list: { Built } = {}
	for _, piece in pieces do
		if (piece.fine and not fine) or (piece.arm and not arms) then
			continue
		end
		local part, rest = makePart(piece)
		table.insert(list, {
			part = part,
			group = piece.group,
			rest = rest,
			role = piece.role,
			color = piece.color,
			material = part.Material,
		})
	end
	return list
end

-- Parts for pieces drawn by something other than a gun (MeleeView's hand).
function GunModel.fromPieces(pieces: { GunDetail.Piece }): { Built }
	return assemble(pieces, true, true)
end

-- The parts, unparented, positioned around the gun's own origin.
-- `firstPerson` adds the arms and the fine detail.
function GunModel.build(id: string, fitted: GunDetail.Fitted, firstPerson: boolean): { Built }
	return assemble(GunDetail.build(id, PlaceholderModels.get(id), fitted), firstPerson, firstPerson)
end

-- The gun on its own, for the menus: no arms, fine detail when it is close up.
function GunModel.display(id: string, fitted: GunDetail.Fitted, fine: boolean): { Built }
	return assemble(GunDetail.build(id, PlaceholderModels.get(id), fitted), false, fine)
end

-- Only what one attachment puts on this gun; empty if it changes nothing.
function GunModel.attachment(id: string, attachment: string): { Built }
	local spec, item = PlaceholderModels.get(id), Attachments.get(attachment)
	if item and item.slot == "Optic" then -- whole, even where the gun already has one like it
		return assemble(GunDetail.sight(spec, { [attachment] = true }), false, true)
	end
	return assemble(GunDetail.added(id, spec, attachment), false, true)
end

-- Paints a built gun with its skin, or back to its plain look.
function GunModel.paint(list: { Built }, skin: Skin?)
	local front: number, back: number = math.huge, -math.huge
	for _, built in list do
		if built.role then
			front = math.min(front, built.rest.Z)
			back = math.max(back, built.rest.Z)
		end
	end
	local length = math.max(back - front, 0.01)
	for _, built in list do
		local color = built.color
		local material = built.material
		if skin and built.role then
			local along = (built.rest.Z - front) / length
			local rgb = SkinPaint.color(skin, built.role, built.part.Name, along)
			color = if rgb then Color3.fromRGB(rgb[1], rgb[2], rgb[3]) else color
			local named = SkinPaint.material(skin, built.role)
			material = if named then (Enum.Material :: any)[named] else material
		end
		built.part.Color, built.part.Material = color, material
	end
end

-- Where a hand holds the gun, relative to the gun ("RightHand" or "LeftHand").
function GunModel.handOffset(spec: PlaceholderModels.ModelSpec, hand: string): Vector3
	for _, partSpec in spec.parts do
		if partSpec.name == hand then
			return partSpec.offset
		end
	end
	return Vector3.zero
end

return GunModel
