--!strict
-- Wear and tear on a finished map's streets: cracks, patched tarmac, drain
-- covers, dropped litter, and a few utility poles against the walls. Spots are
-- picked from the open ground itself, by a seed, so the same map always comes
-- out the same. Decoration only: nothing here collides or stops a bullet, and
-- it needs no physics, so the tests run it too.

local CityKit = require(script.Parent.CityKit)
local Finish = require(script.Parent.Finish)
local WalkGrid = require(script.Parent.WalkGrid)

local StreetDetail = {}

type Box = WalkGrid.Box
type Kind = "Road" | "Paving" | "Deck"
type Spot = { at: Vector3, ground: Box, kind: Kind }

StreetDetail.MAX_SPOTS = 34 -- per map
StreetDetail.MAX_POLES = 5

local GROUND: { [string]: Kind } = {
	Asphalt = "Road",
	Concrete = "Road",
	Cobblestone = "Paving",
	Pavement = "Paving",
	Slate = "Paving",
	Brick = "Paving",
	WoodPlanks = "Deck",
}
local STREET_AREA = 120 -- square studs; smaller is a step or a kerb
local STREET_HEIGHT = 8 -- a floor above this is a roof
local CELLAR = -4 -- and one below this is a cellar
local TRIES = 14 -- points tried per spot wanted
local CLEAR = 1.9 -- studs of open ground around a spot
local GAP = 11 -- studs between spots
local FLAT = 0.04 -- thickness of what lies on the ground
local SMOOTH = Enum.Material.SmoothPlastic

local PAPER = Color3.fromRGB(196, 192, 180)
local CAN = { Color3.fromRGB(150, 44, 40), Color3.fromRGB(52, 92, 132), Color3.fromRGB(150, 152, 150) }
local CARD = Color3.fromRGB(142, 116, 86)
local IRON = Color3.fromRGB(58, 60, 62)
local BLACK = Color3.new(0, 0, 0)

local function near(box: Box, x: number, z: number, margin: number): boolean
	return x > box.lo.X - margin and x < box.hi.X + margin and z > box.lo.Z - margin and z < box.hi.Z + margin
end

-- The streets of a map, and everything that stands on or over them.
local function sort(boxes: { Box }): ({ Box }, { Box })
	local streets: { Box }, others: { Box } = {}, {}
	for _, box in boxes do
		local area = (box.hi.X - box.lo.X) * (box.hi.Z - box.lo.Z)
		local isStreet = box.solid
			and GROUND[box.part.Material.Name] ~= nil
			and area >= STREET_AREA
			and box.hi.Y < STREET_HEIGHT
			and box.hi.Y > CELLAR
			and Finish.isGround(box.part)
		table.insert(if isStreet then streets else others, box)
	end
	return streets, others
end

-- Whether the ground at (x, z) is open: nothing on it, and no higher ground.
local function isOpen(ground: Box, streets: { Box }, others: { Box }, x: number, z: number): boolean
	local top = ground.hi.Y
	if
		x < ground.lo.X + CLEAR
		or x > ground.hi.X - CLEAR
		or z < ground.lo.Z + CLEAR
		or z > ground.hi.Z - CLEAR
	then
		return false
	end
	for _, street in streets do
		if street ~= ground and street.hi.Y >= top - 0.01 and near(street, x, z, CLEAR) then
			return false
		end
	end
	for _, box in others do
		if box.hi.Y > top + 0.01 and box.lo.Y < top + 1 and near(box, x, z, CLEAR) then
			return false
		end
	end
	return true
end

local function findSpots(
	streets: { Box },
	others: { Box },
	area: { number },
	rand: CityKit.Random,
	rest: () -> ()
): { Spot }
	local spots: { Spot } = {}
	if #streets == 0 then
		return spots
	end
	-- Bigger streets come up more often.
	local total = 0
	local sizes: { number } = {}
	for index, street in streets do
		total += (street.hi.X - street.lo.X) * (street.hi.Z - street.lo.Z)
		sizes[index] = total
	end
	for _ = 1, StreetDetail.MAX_SPOTS * TRIES do
		rest()
		if #spots >= StreetDetail.MAX_SPOTS then
			break
		end
		local roll, index = rand() * total, 1
		while sizes[index] < roll do
			index += 1
		end
		local ground = streets[index]
		local x = ground.lo.X + rand() * (ground.hi.X - ground.lo.X)
		local z = ground.lo.Z + rand() * (ground.hi.Z - ground.lo.Z)
		local at = Vector3.new(x, ground.hi.Y, z)
		local free = x > area[1] and x < area[3] and z > area[2] and z < area[4]
		for _, spot in spots do
			free = free and (spot.at - at).Magnitude >= GAP
		end
		if free and isOpen(ground, streets, others, x, z) then
			table.insert(spots, { at = at, ground = ground, kind = GROUND[ground.part.Material.Name] })
		end
	end
	return spots
end

local function lying(at: Vector3, yaw: number): CFrame
	return CFrame.new(at + Vector3.new(0, FLAT / 2, 0)) * CFrame.Angles(0, yaw, 0)
end

local function crack(folder: Instance, spot: Spot, rand: CityKit.Random)
	local color = spot.ground.part.Color:Lerp(BLACK, 0.55)
	local yaw = rand() * math.pi * 2
	local point = spot.at
	for _ = 1, 3 do
		local length = 1 + rand() * 0.7
		local along = Vector3.new(math.sin(yaw), 0, math.cos(yaw))
		local size = Vector3.new(0.08 + rand() * 0.1, FLAT, length + 0.08)
		CityKit.detail(folder, "RoadCrack", size, lying(point + along * length / 2, yaw), color, SMOOTH)
		point += along * length
		yaw += (rand() - 0.5) * 1.5
	end
end

local function patch(folder: Instance, spot: Spot, rand: CityKit.Random)
	local size = Vector3.new(2 + rand() * 1.4, FLAT, 2.4 + rand() * 1.8)
	local yaw = rand(0, 3) * math.pi / 2 + (rand() - 0.5) * 0.2
	local color = spot.ground.part.Color:Lerp(BLACK, 0.2 + rand() * 0.12)
	CityKit.detail(folder, "RoadPatch", size, lying(spot.at, yaw), color, Enum.Material.Asphalt)
end

local function drainCover(folder: Instance, spot: Spot)
	local rim = spot.ground.part.Color:Lerp(BLACK, 0.4)
	for _, ring in
		{
			{ name = "DrainRim", across = 2.7, thick = FLAT, color = rim, material = SMOOTH },
			{
				name = "DrainCover",
				across = 2.2,
				thick = FLAT * 2,
				color = IRON,
				material = Enum.Material.DiamondPlate,
			},
		}
	do
		CityKit.decor(
			CityKit.column(folder, ring.name, spot.at, ring.thick, ring.across, ring.color, ring.material)
		)
	end
end

local function litter(folder: Instance, spot: Spot, rand: CityKit.Random)
	for index = 1, rand(2, 3) do
		local at = spot.at + Vector3.new((rand() - 0.5) * 4, 0, (rand() - 0.5) * 4)
		local yaw = rand() * math.pi
		if index == 2 then
			local can = CityKit.column(folder, "LitterCan", at, 0.5, 0.28, CityKit.pick(rand, CAN), SMOOTH)
			can.CFrame = CFrame.new(at + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, yaw, 0)
			CityKit.decor(can)
		elseif rand() < 0.6 then
			CityKit.detail(folder, "LitterPaper", Vector3.new(0.7, FLAT, 0.95), lying(at, yaw), PAPER, SMOOTH)
		else
			CityKit.detail(folder, "LitterCard", Vector3.new(1.5, FLAT, 1.1), lying(at, yaw), CARD, SMOOTH)
		end
	end
end

-- A timber pole close to a wall, with its crossarm, insulators and transformer.
local function pole(folder: Instance, base: Vector3, along: Vector3, out: Vector3)
	local timber = Color3.fromRGB(84, 68, 54)
	CityKit.decor(CityKit.column(folder, "UtilityPole", base, 19, 0.7, timber, Enum.Material.Wood))
	local arm = CFrame.lookAt(base + Vector3.new(0, 17.6, 0), base + Vector3.new(0, 17.6, 0) + out)
	CityKit.detail(folder, "PoleArm", Vector3.new(4.6, 0.35, 0.35), arm, timber, Enum.Material.Wood)
	for _, side in { -1.9, 1.9 } do
		CityKit.decor(
			CityKit.column(
				folder,
				"Insulator",
				arm.Position + along * side + Vector3.new(0, 0.17, 0),
				0.5,
				0.3,
				PAPER,
				SMOOTH
			)
		)
	end
	local tank = base + Vector3.new(0, 13.4, 0) + out * 0.85
	CityKit.decor(
		CityKit.column(
			folder,
			"Transformer",
			tank,
			2.2,
			1.1,
			Color3.fromRGB(112, 118, 118),
			Enum.Material.Metal
		)
	)
end

local SIDES = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
local POLE_OUT, POLE_ROOM, POLE_GAP = 0.8, 1, 45

-- Stands poles where a tall wall has a bare stretch with a street before it.
local function poles(folder: Instance, streets: { Box }, others: { Box }, area: { number }, rest: () -> ())
	local placed: { Vector3 } = {}
	local function fits(wall: Box, at: Vector3): boolean
		for _, other in placed do
			if (other - at).Magnitude < POLE_GAP then
				return false
			end
		end
		for _, box in others do
			if
				box ~= wall
				and box.hi.Y > at.Y + 0.1
				and box.lo.Y < at.Y + 20
				and near(box, at.X, at.Z, POLE_ROOM)
			then
				return false
			end
		end
		return at.X > area[1] and at.X < area[3] and at.Z > area[2] and at.Z < area[4]
	end
	for _, wall in others do
		rest()
		local size = wall.hi - wall.lo
		if not wall.solid or size.Y < 16 or wall.part:GetAttribute("House") then
			continue
		end
		for _, out in SIDES do
			local along = Vector3.new(math.abs(out.Z), 0, math.abs(out.X))
			local middle = (wall.lo + wall.hi) / 2 + out * (math.abs(size:Dot(out)) / 2 + POLE_OUT)
			for _, share in { 0.5, 0.2, 0.8 } do
				local spot = middle + along * size:Dot(along) * (share - 0.5)
				local ground: Box? = nil
				for _, street in streets do
					if near(street, spot.X, spot.Z, -0.5) and math.abs(street.hi.Y - wall.lo.Y) < 2 then
						ground = if ground and ground.hi.Y > street.hi.Y then ground else street
					end
				end
				if not ground then
					continue
				end
				local base = Vector3.new(spot.X, ground.hi.Y, spot.Z)
				if fits(wall, base) then
					pole(folder, base, along, out)
					table.insert(placed, base)
					if #placed >= StreetDetail.MAX_POLES then
						return
					end
				end
			end
		end
	end
end

-- Dresses the streets of a built map; returns the parts added.
function StreetDetail.dress(model: Instance, breathe: WalkGrid.Breathe?): number
	local rest = breathe or function() end
	local folder = Instance.new("Folder")
	folder.Name = "StreetDetail"
	local streets, others = sort(WalkGrid.readBoxes(model, rest))
	local x0, z0, x1, z1 = WalkGrid.playArea(model)
	local area = { x0, z0, x1, z1 }
	local rand = CityKit.random(#others * 17 + #streets)
	for index, spot in findSpots(streets, others, area, rand, rest) do
		local turn = index % 5
		if turn == 1 or turn == 3 or spot.kind == "Deck" then
			litter(folder, spot, rand)
		elseif turn == 0 then
			drainCover(folder, spot)
		elseif turn == 2 and spot.kind == "Road" then
			patch(folder, spot, rand)
		else
			crack(folder, spot, rand)
		end
	end
	poles(folder, streets, others, area, rest)
	folder.Parent = model
	return #folder:GetChildren()
end

return StreetDetail
