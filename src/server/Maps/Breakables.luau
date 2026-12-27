--!strict
-- Marks the loose things on a finished map that a shot breaks: lanterns, fruit,
-- pots, boxes, shop goods, chairs and screens. Only things nobody can stand
-- behind or on, so breaking them never changes the cover, a sight line or a
-- bot's path. GlassService breaks them; Effects/Glass shows and sounds it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local Breakables = {}

local KINDS: { [string]: GlassCast.Kind } = {
	Lantern = "Glass",
	RedLamp = "Glass",
	JunkLamp = "Glass",
	Bulb = "Glass",
	TaxiSign = "Glass",
	Screen = "Glass",
	PlantPot = "Pottery",
	PlantLeaves = "Pottery",
	Box = "Cardboard",
	Goods = "Cardboard",
	Produce = "Produce",
	Stool = "Wood",
	ChairSeat = "Wood",
	ChairBack = "Wood",
}

-- These would hang in the air without the thing they belong to.
local PARTNERS: { [string]: string } = { ChairBack = "ChairSeat", PlantLeaves = "PlantPot" }
local PARTNER_REACH = 3 -- studs
local MAX_SIZE = 6 -- studs; a church lantern of the same name is a building

-- Fruit on a stall is drawn as Goods too, but in another material.
local function kindOf(part: BasePart): GlassCast.Kind?
	local kind = KINDS[part.Name]
	if kind == "Cardboard" and part.Name == "Goods" and part.Material.Name ~= "Cardboard" then
		return "Produce"
	end
	return kind
end

-- Gives each back and each plant the set number of the nearest free partner.
local function pair(parts: { BasePart })
	local taken: { [BasePart]: boolean } = {}
	local set = 0
	for _, part in parts do
		local wanted = PARTNERS[part.Name]
		if not wanted then
			continue
		end
		local nearest: BasePart? = nil
		local best = PARTNER_REACH
		for _, other in parts do
			if other.Name == wanted and other.Parent == part.Parent and not taken[other] then
				local gap = (other.CFrame.Position - part.CFrame.Position).Magnitude
				if gap < best then
					best, nearest = gap, other
				end
			end
		end
		if nearest then
			taken[nearest] = true
			set += 1
			part:SetAttribute(GlassCast.SET, set)
			nearest:SetAttribute(GlassCast.SET, set)
		end
	end
end

-- Returns how many things were marked.
function Breakables.mark(map: Instance, breathe: (() -> ())?): number
	local parts: { BasePart } = {}
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") and not item.CanCollide then
			local size = item.Size
			local kind = if math.max(size.X, size.Y, size.Z) <= MAX_SIZE then kindOf(item) else nil
			if kind then
				item:SetAttribute(GlassCast.KIND, kind)
				item.CanQuery = true
				item:AddTag(GlassCast.LOOSE_TAG)
				table.insert(parts, item)
			end
		end
	end
	if breathe then
		breathe()
	end
	pair(parts)
	return #parts
end

return Breakables
