--!strict
-- Builds a gun's parts from GunDetail and paints skins on them. Used twice:
-- for the first-person view (ViewModel, with arms and fine detail) and for the
-- gun in a soldier's hands that everyone else sees (WorldGuns, without them).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local GunDetail = require(script.Parent.GunDetail)
local PlaceholderModels = require(script.Parent.PlaceholderModels)

local GunModel = {}

local Shapes = ReplicatedStorage:WaitForChild("GunShapes")
local PLAIN: { [string]: Enum.PartType } = { Ball = Enum.PartType.Ball, Wedge = Enum.PartType.Wedge }

export type SkinColors = { [string]: { number } } -- body / furniture / metal → RGB
export type Built = {
	part: BasePart,
	group: GunDetail.Group,
	rest: CFrame, -- relative to the gun's own origin
	role: GunDetail.Role?,
	color: Color3,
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
		table.insert(
			list,
			{ part = part, group = piece.group, rest = rest, role = piece.role, color = piece.color }
		)
	end
	return list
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

-- Paints a built gun with its skin, or back to its plain colours.
function GunModel.paint(list: { Built }, colors: SkinColors?)
	for _, built in list do
		local rgb = colors and built.role and colors[built.role]
		built.part.Color = if rgb then Color3.fromRGB(rgb[1], rgb[2], rgb[3]) else built.color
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
