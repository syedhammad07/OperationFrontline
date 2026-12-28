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
	Bottle = "Glass",
	Target = "Wood",
	TargetHead = "Wood",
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
local PARTNERS: { [string]: string } =
	{ ChairBack = "ChairSeat", PlantLeaves = "PlantPot", TargetHead = "Target" }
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

-- Wooden things that are cover: they stop bullets until they have taken enough
-- damage (Services/BreakService). Nothing may depend on one: the map tests
-- check the spawns with all of them gone.
Breakables.SOLIDS = table.freeze({ Crate = 150, Crates = 150, Wardrobe = 170 }) :: { [string]: number }
local MAX_SOLID = 7.5 -- studs
local TRIM: { [string]: { string } } = { Wardrobe = { "WardrobeDoor" } }
local TRIM_REACH = 3

function Breakables.isSolid(part: BasePart): boolean
	local size = part.Size
	return part.CanCollide
		and Breakables.SOLIDS[part.Name] ~= nil
		and math.max(size.X, size.Y, size.Z) <= MAX_SOLID
		and part.Material.Name ~= "Metal"
end

-- Whether `upper` stands on `lower`.
local function standsOn(upper: BasePart, lower: BasePart): boolean
	local a, b = upper.CFrame.Position, lower.CFrame.Position
	local reach = (math.max(lower.Size.X, lower.Size.Z) + math.max(upper.Size.X, upper.Size.Z)) / 2
	return math.abs(a.X - b.X) < reach
		and math.abs(a.Z - b.Z) < reach
		and math.abs((a.Y - upper.Size.Y / 2) - (b.Y + lower.Size.Y / 2)) < 0.3
end

-- What goes with a solid thing when it breaks: its battens or doors, and any
-- crate on top of it.
local function gather(solid: BasePart, all: { BasePart }, set: string)
	if solid:GetAttribute(GlassCast.SET) then
		return -- already part of a stack
	end
	solid:SetAttribute(GlassCast.SET, set)
	local parent = solid.Parent
	if not parent then
		return
	end
	local whole = parent.Name == "WoodCrate"
	local trim = TRIM[solid.Name] or {}
	for _, other in parent:GetChildren() do
		if other ~= solid and other:IsA("BasePart") then
			local near = (other.CFrame.Position - solid.CFrame.Position).Magnitude < TRIM_REACH
			if whole or (near and table.find(trim, other.Name) ~= nil) then
				other:SetAttribute(GlassCast.SET, set)
			end
		end
	end
	for _, other in all do
		if other ~= solid and other.Parent == parent and standsOn(other, solid) then
			other:SetAttribute(GlassCast.SET, set)
		end
	end
end

local function markSolids(map: Instance): number
	local solids: { BasePart } = {}
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") and Breakables.isSolid(item) then
			item:SetAttribute(GlassCast.KIND, "Wood")
			item:SetAttribute("Health", Breakables.SOLIDS[item.Name])
			item:AddTag(GlassCast.SOLID_TAG)
			table.insert(solids, item)
		end
	end
	-- From the ground up, so a stack belongs to its lowest crate.
	table.sort(solids, function(a: BasePart, b: BasePart): boolean
		return a.CFrame.Position.Y < b.CFrame.Position.Y
	end)
	for index, solid in solids do
		gather(solid, solids, `solid{index}`)
	end
	return #solids
end

-- Returns how many loose things and how many solid ones were marked.
function Breakables.mark(map: Instance, breathe: (() -> ())?): (number, number)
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
	return #parts, markSolids(map)
end

return Breakables
