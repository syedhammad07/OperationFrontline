--!strict
-- Shahi Chowk (docs/CITY_MAPS_DESIGN.md, map 1): the walled old city of
-- Lahore, Pakistan, at dusk. Teams spawn in gate yards at the west and east
-- ends, behind gate walls whose arches open onto three lanes, south to north:
--   * the wall road: a wide street along the old brick city wall, with a
--     tea kiosk, rickshaws and neem trees: long range, broken up;
--   * the bazaar gali: a 10-stud lane under wooden jharokha balconies and
--     tangled wires, kinking four times so no sightline runs its length,
--     with a small square at each kink. The haveli at its centre is the one
--     building you can enter: two floors and a roof terrace between the gali
--     and the wall road;
--   * the chowk road into the square: tea stalls, a clock tower on a raised
--     platform under a great tree, and the gate of a mosque with two
--     minarets on its north side (seen, never entered): medium range.
-- Cross alleys join the lanes. Lit windows, shop signs and lantern strings
-- come on at dusk and night.
-- One file over the usual 800 lines on purpose: a map is one layout, and
-- splitting it would scatter coordinates that have to agree.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)
local Vehicles = require(script.Parent.Vehicles)

local ShahiChowk = {}

ShahiChowk.id = "ShahiChowk"
ShahiChowk.displayName = "Shahi Chowk"
ShahiChowk.city = "Lahore, Pakistan"
-- Dusk: a low orange sun through dusty air, lamps and signs coming on.
ShahiChowk.lighting = {
	clockTime = 18.1,
	brightness = 1.8,
	outdoorAmbient = Color3.fromRGB(150, 118, 104),
	colorShiftTop = Color3.fromRGB(255, 150, 90),
	atmosphereDensity = 0.36,
	atmosphereHaze = 2.4,
	atmosphereColor = Color3.fromRGB(220, 160, 120),
	atmosphereDecay = Color3.fromRGB(150, 90, 70),
	grade = { brightness = 0.03, contrast = 0.14, saturation = 0.12, tint = Color3.fromRGB(255, 230, 210) },
	bloom = { intensity = 0.7, size = 24, threshold = 1.3 },
	sunRays = { intensity = 0.08, spread = 0.6 },
	ambient = Color3.fromRGB(110, 86, 76),
	exposure = 0.2,
} :: MapKit.Lighting

type Span = { x0: number, x1: number, s: number, n: number }
type Range = { number }

local HALF_X, HALF_Z = 140, 100
local GATE_X = 114 -- the gate walls' inner faces; walls run to GATE_X + 4
local SPAWN_X = 130
local ROAD_Z0, ROAD_Z1 = -96, -74 -- the wall road
local ROW_SPLIT_A = -50 -- road-facing and gali-facing rows meet here
local ROW_SPLIT_B = 6 -- gali-facing and chowk-facing rows meet here
local CHOWK_Z0, CHOWK_Z1 = 26, 42 -- the chowk road
local SQUARE_X, SQUARE_Z1 = 36, 74 -- the square: |x| < SQUARE_X, up to SQUARE_Z1
local HAVELI_X = 18

-- The gali, west to east: each span's south and north building lines. Kinks
-- of one full lane width leave no straight sightline; each kink is a small
-- square 16 studs long.
local GALI: { Span } = {
	{ x0 = -GATE_X, x1 = -74, s = -23, n = -13 },
	{ x0 = -74, x1 = -58, s = -33, n = -13 },
	{ x0 = -58, x1 = -34, s = -33, n = -23 },
	{ x0 = -34, x1 = -HAVELI_X, s = -33, n = -13 },
	{ x0 = -HAVELI_X, x1 = HAVELI_X, s = -23, n = -13 },
	{ x0 = HAVELI_X, x1 = 34, s = -23, n = -3 },
	{ x0 = 34, x1 = 58, s = -13, n = -3 },
	{ x0 = 58, x1 = 74, s = -23, n = -3 },
	{ x0 = 74, x1 = GATE_X, s = -23, n = -13 },
}
-- Cross alleys (x ranges): between the wall road and the gali, and between
-- the gali and the chowk road.
local ALLEYS_SOUTH: { Range } = { { -94, -86 }, { 86, 94 } }
local ALLEYS_NORTH: { Range } = { { -50, -42 }, { -4, 4 }, { 42, 50 } }

local BRICK = Color3.fromRGB(124, 70, 52)
local SANDSTONE = Color3.fromRGB(146, 64, 48)
local MARBLE = Color3.fromRGB(236, 230, 218)
local WOOD = Color3.fromRGB(96, 58, 34)
local WALLS: { { color: Color3, material: Enum.Material } } = {
	{ color = Color3.fromRGB(128, 74, 56), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(104, 62, 48), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(196, 160, 104), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(140, 166, 172), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(198, 146, 132), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(212, 202, 182), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(150, 168, 124), material = Enum.Material.Plaster },
}
local AWNINGS = {
	Color3.fromRGB(46, 96, 160),
	Color3.fromRGB(200, 90, 40),
	Color3.fromRGB(60, 130, 80),
	Color3.fromRGB(180, 40, 50),
	Color3.fromRGB(214, 170, 60),
}
local LANTERNS = {
	Color3.fromRGB(255, 190, 90),
	Color3.fromRGB(255, 120, 80),
	Color3.fromRGB(120, 220, 140),
	Color3.fromRGB(255, 230, 160),
}
-- Urdu with English beneath; trades, never brands.
local SIGNS: { CityKit.SignText } = {
	{ text = "چائے خانہ", sub = "TEA HOUSE" },
	{ text = "مٹھائی", sub = "SWEETS" },
	{ text = "کپڑا ہاؤس", sub = "CLOTH HOUSE" },
	{ text = "موبائل", sub = "MOBILE REPAIR" },
	{ text = "جوتے", sub = "SHOES" },
	{ text = "کتب خانہ", sub = "BOOKS" },
	{ text = "درزی", sub = "TAILOR" },
	{ text = "دواخانہ", sub = "PHARMACY" },
	{ text = "جنرل اسٹور", sub = "GENERAL STORE" },
	{ text = "نان چنے", sub = "NAAN CHANAY" },
	{ text = "برتن", sub = "UTENSILS" },
	{ text = "عطر", sub = "PERFUMES" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(30, 110, 60), fg = Color3.fromRGB(250, 250, 240) },
	{ bg = Color3.fromRGB(180, 30, 36), fg = Color3.fromRGB(255, 220, 90) },
	{ bg = Color3.fromRGB(30, 60, 130), fg = Color3.fromRGB(250, 250, 240) },
	{ bg = Color3.fromRGB(240, 200, 50), fg = Color3.fromRGB(30, 30, 30) },
	{ bg = Color3.fromRGB(246, 242, 232), fg = Color3.fromRGB(180, 30, 36) },
}
local LAHORE: CityKit.Style = {
	floorHeight = 11,
	windowWidth = 3,
	windowHeight = 5,
	windowSpacing = 5.5,
	frame = Color3.fromRGB(226, 214, 190),
	shutters = { Color3.fromRGB(40, 100, 80), Color3.fromRGB(50, 80, 130), WOOD, Color3.fromRGB(140, 60, 40) },
	shutterChance = 0.35,
	balcony = "Jharokha",
	balconyColor = WOOD,
	balconyChance = 0.3,
	band = Color3.fromRGB(190, 176, 150),
	bandFloors = 1,
	shopColors = {
		Color3.fromRGB(110, 116, 120),
		Color3.fromRGB(70, 110, 140),
		Color3.fromRGB(140, 70, 50),
		Color3.fromRGB(90, 120, 80),
	},
	openShopChance = 0.5,
	shopLightChance = 0.15,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = AWNINGS,
	awningChance = 0.55,
	awningDepth = 2.2,
	acChance = 0.25,
	tankColor = Color3.fromRGB(36, 36, 38),
	tankChance = 0.5,
	litChance = 0.45,
	font = Enum.Font.GothamBold,
}

-- The tall houses behind the front rows: seen over the rooftops, so plainer.
local LAHORE_BACK: CityKit.Style = table.clone(LAHORE)
LAHORE_BACK.windowSpacing = 7
LAHORE_BACK.shutters = nil
LAHORE_BACK.balconyChance = 0.12
LAHORE_BACK.acChance = 0.1

-- Helpers ---------------------------------------------------------------------

-- [x0, x1] with the cut ranges taken out.
local function without(x0: number, x1: number, cuts: { Range }): { Range }
	local pieces: { Range } = { { x0, x1 } }
	for _, cut in cuts do
		local next: { Range } = {}
		for _, piece in pieces do
			if cut[2] <= piece[1] or cut[1] >= piece[2] then
				table.insert(next, piece)
			else
				if cut[1] > piece[1] then
					table.insert(next, { piece[1], cut[1] })
				end
				if cut[2] < piece[2] then
					table.insert(next, { cut[2], piece[2] })
				end
			end
		end
		pieces = next
	end
	return pieces
end

local function isEdge(x: number, cuts: { Range }): boolean
	for _, cut in cuts do
		if x == cut[1] or x == cut[2] then
			return true
		end
	end
	return false
end

-- A row of houses from x0 to x1 between z0 and z1, street fronts on `front`
-- (and on their ends where an alley or square shows them).
local function row(
	map: Model,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	front: CityKit.Face,
	ends: { west: boolean, east: boolean },
	seed: number,
	floors: Range,
	style: CityKit.Style?
)
	local rand = CityKit.random(seed)
	local x = x0
	local index = 0
	while x1 - x > 0.5 do
		local width = 10 + rand() * 6
		if x1 - (x + width) < 7 then
			width = x1 - x
		end
		index += 1
		local fronts: { CityKit.Face } = { front }
		if index == 1 and ends.west then
			fronts[#fronts + 1] = "W"
		end
		if x + width >= x1 - 0.01 and ends.east then
			fronts[#fronts + 1] = "E"
		end
		local wall = CityKit.pick(rand, WALLS)
		CityKit.block(map, {
			name = "House",
			min = Vector2.new(x, z0),
			max = Vector2.new(x + width, z1),
			floors = rand(floors[1], floors[2]),
			color = wall.color,
			material = wall.material,
			fronts = fronts,
			shops = style == nil,
			style = style or LAHORE,
			seed = seed * 37 + index,
		})
		x += width
	end
end

-- Houses players can go into, besides the haveli.
local ROAD_HOUSES: { CityRows.OpenHouse } = { { from = -60, to = -34 }, { from = 34, to = 60 } }
local CHOWK_HOUSES: { CityRows.OpenHouse } = {
	{ from = -92, to = -66, cellar = "Side" },
	{ from = 66, to = 92, cellar = "Side" },
}

local function openHouse(map: Model, house: CityRows.OpenHouse, z0: number, z1: number, seed: number)
	CityRows.openHouse(map, {
		x0 = house.from,
		x1 = house.to,
		z0 = z0,
		z1 = z1,
		fronts = { "S" },
		floors = { 2, 2 },
		seed = seed,
		style = LAHORE,
		walls = WALLS,
	}, house, false, false)
end

-- Lanes -------------------------------------------------------------------------

local function ground(map: Model)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		Color3.fromRGB(140, 120, 104),
		Enum.Material.Pavement
	)
	MapKit.box(
		map,
		"Road",
		Vector3.new(-HALF_X, 0, ROAD_Z0),
		Vector3.new(HALF_X, 0.05, ROAD_Z1),
		Color3.fromRGB(112, 108, 108),
		Enum.Material.Asphalt
	)
	CityProps.dashes(
		map,
		Vector3.new(-GATE_X, 0.05, (ROAD_Z0 + ROAD_Z1) / 2),
		Vector3.new(GATE_X, 0.05, (ROAD_Z0 + ROAD_Z1) / 2),
		9,
		4,
		Color3.fromRGB(230, 220, 190)
	)
	local brickFloor = Color3.fromRGB(150, 92, 72)
	for _, span in GALI do
		MapKit.box(
			map,
			"Gali",
			Vector3.new(span.x0, 0, span.s),
			Vector3.new(span.x1, 0.05, span.n),
			brickFloor,
			Enum.Material.Brick
		)
	end
	MapKit.box(
		map,
		"Square",
		Vector3.new(-SQUARE_X, 0, CHOWK_Z0),
		Vector3.new(SQUARE_X, 0.05, SQUARE_Z1),
		Color3.fromRGB(156, 144, 128),
		Enum.Material.Cobblestone
	)
	for _, sx in { -1, 1 } do
		MapKit.box(
			map,
			"Yard",
			Vector3.new(math.min(sx * (GATE_X + 4), sx * HALF_X), 0, -HALF_Z),
			Vector3.new(math.max(sx * (GATE_X + 4), sx * HALF_X), 0.05, HALF_Z),
			Color3.fromRGB(168, 146, 116),
			Enum.Material.Ground
		)
	end
end

-- The old brick city wall along the south edge, with a closed gate between
-- two round bastions.
local function cityWall(map: Model)
	local height = 18
	for _, piece in { { -HALF_X, -8 }, { 8, HALF_X } } do
		MapKit.box(
			map,
			"CityWall",
			Vector3.new(piece[1], 0, -HALF_Z),
			Vector3.new(piece[2], height, ROAD_Z0),
			BRICK,
			Enum.Material.Brick
		)
	end
	for x = -HALF_X + 2, HALF_X - 2, 8 do
		if math.abs(x) > 18 then
			MapKit.box(
				map,
				"Merlon",
				Vector3.new(x - 1.5, height, ROAD_Z0 - 2.5),
				Vector3.new(x + 1.5, height + 3, ROAD_Z0),
				BRICK,
				Enum.Material.Brick
			)
		end
	end
	local gateZ = ROAD_Z0 - 2
	for _, sx in { -1, 1 } do
		CityKit.column(map, "Bastion", Vector3.new(sx * 13, 0, gateZ), 24, 10, BRICK, Enum.Material.Brick)
		CityKit.column(
			map,
			"BastionCap",
			Vector3.new(sx * 13, 24, gateZ),
			1.2,
			11,
			MARBLE,
			Enum.Material.Limestone
		)
		CityProps.dome(map, Vector3.new(sx * 13, 25.2, gateZ), 5, MARBLE)
	end
	CityProps.archway(map, Vector3.new(0, 0, gateZ), 0, 10, 12, 5, 16, 22, 4, BRICK, Enum.Material.Brick)
	MapKit.box(
		map,
		"GateBack",
		Vector3.new(-8, 0, -HALF_Z - 1),
		Vector3.new(8, 22, -HALF_Z),
		BRICK,
		Enum.Material.Brick
	)
	MapKit.box(
		map,
		"GateDoor",
		Vector3.new(-5, 0, gateZ - 1.5),
		Vector3.new(5, 12, gateZ - 0.9),
		WOOD,
		Enum.Material.WoodPlanks
	)
	MapKit.box(
		map,
		"GateRecess",
		Vector3.new(-5, 12, gateZ - 1.9),
		Vector3.new(5, 17.5, gateZ - 1.5),
		Color3.fromRGB(40, 30, 26),
		Enum.Material.SmoothPlastic
	)
	CityKit.sign(
		map,
		CFrame.lookAt(Vector3.new(0, 19.5, gateZ + 2.2), Vector3.new(0, 19.5, gateZ + 10)),
		Vector2.new(11, 2.2),
		{ text = "شاہی دروازہ", sub = "SHAHI DARWAZA" },
		{ bg = MARBLE, fg = Color3.fromRGB(90, 40, 30) },
		Enum.Font.Merriweather,
		false
	)
end

-- The gate walls at each end, arched over the three lanes.
local function gateWalls(map: Model)
	local height = 20
	local openings = {
		{ z0 = ROAD_Z0, z1 = ROAD_Z1, spring = 13, rise = 5 },
		{ z0 = -23, z1 = -13, spring = 10, rise = 4 },
		{ z0 = CHOWK_Z0, z1 = CHOWK_Z1, spring = 12, rise = 5 },
	}
	for _, sx in { -1, 1 } do
		local x0, x1 = math.min(sx * GATE_X, sx * (GATE_X + 4)), math.max(sx * GATE_X, sx * (GATE_X + 4))
		local z = ROAD_Z0
		for _, opening in openings do
			if opening.z0 > z then
				MapKit.box(
					map,
					"GateWall",
					Vector3.new(x0, 0, z),
					Vector3.new(x1, height, opening.z0),
					BRICK,
					Enum.Material.Brick
				)
			end
			local width = opening.z1 - opening.z0
			CityProps.archway(
				map,
				Vector3.new(sx * (GATE_X + 2), 0, (opening.z0 + opening.z1) / 2),
				90,
				width,
				opening.spring,
				opening.rise,
				width,
				height,
				4,
				BRICK,
				Enum.Material.Brick
			)
			z = opening.z1
		end
		MapKit.box(
			map,
			"GateWall",
			Vector3.new(x0, 0, z),
			Vector3.new(x1, height, HALF_Z),
			BRICK,
			Enum.Material.Brick
		)
		for mz = ROAD_Z0 + 2, HALF_Z - 2, 8 do
			MapKit.box(
				map,
				"Merlon",
				Vector3.new(x0, height, mz - 1.5),
				Vector3.new(x1, height + 3, mz + 1.5),
				BRICK,
				Enum.Material.Brick
			)
		end
	end
end

-- Houses ------------------------------------------------------------------------

local function galiRows(map: Model)
	for index, span in GALI do
		local before, after = GALI[index - 1], GALI[index + 1]
		local inHaveli = span.x0 >= -HAVELI_X and span.x1 <= HAVELI_X
		-- South side, facing the gali (the haveli stands here at the centre).
		if not inHaveli then
			for _, piece in without(span.x0, span.x1, ALLEYS_SOUTH) do
				local west = piece[1] ~= span.x0 or (before ~= nil and before.s < span.s)
				local east = piece[2] ~= span.x1 or (after ~= nil and after.s < span.s)
				row(
					map,
					piece[1],
					piece[2],
					ROW_SPLIT_A,
					span.s,
					"N",
					{ west = west, east = east },
					100 + index,
					{ 3, 4 }
				)
			end
		end
		-- North side, facing the gali.
		for _, piece in without(span.x0, span.x1, ALLEYS_NORTH) do
			local west = piece[1] ~= span.x0 or (before ~= nil and before.n > span.n)
			local east = piece[2] ~= span.x1 or (after ~= nil and after.n > span.n)
			row(
				map,
				piece[1],
				piece[2],
				span.n,
				ROW_SPLIT_B,
				"S",
				{ west = west, east = east },
				200 + index,
				{ 3, 4 }
			)
		end
	end
	-- Facing the wall road.
	local cuts = table.clone(ALLEYS_SOUTH)
	table.insert(cuts, { -HAVELI_X, HAVELI_X })
	for index, piece in without(-GATE_X, GATE_X, cuts) do
		local ends = { west = isEdge(piece[1], ALLEYS_SOUTH), east = isEdge(piece[2], ALLEYS_SOUTH) }
		CityRows.around(piece[1], piece[2], ROAD_HOUSES, function(x0, x1, first, last)
			local shown = { west = first and ends.west, east = last and ends.east }
			row(map, x0, x1, ROAD_Z1, ROW_SPLIT_A, "S", shown, 300 + index + math.floor(x0), { 2, 4 })
		end, function(house)
			openHouse(map, house, ROAD_Z1, ROW_SPLIT_A, 320 + index)
		end)
	end
	-- Facing the chowk road.
	for index, piece in without(-GATE_X, GATE_X, ALLEYS_NORTH) do
		local ends = { west = isEdge(piece[1], ALLEYS_NORTH), east = isEdge(piece[2], ALLEYS_NORTH) }
		row(map, piece[1], piece[2], ROW_SPLIT_B, CHOWK_Z0, "N", ends, 400 + index, { 2, 4 })
	end
end

-- North of the chowk road: shop rows, the corner houses on the square, and
-- taller houses behind them.
local function northRows(map: Model)
	for _, sx in { -1, 1 } do
		local function span(a: number, b: number): (number, number)
			return math.min(sx * a, sx * b), math.max(sx * a, sx * b)
		end
		local seed = if sx < 0 then 500 else 600
		local fx0, fx1 = span(GATE_X, 60)
		CityRows.around(fx0, fx1, CHOWK_HOUSES, function(x0, x1)
			local ends = { west = false, east = false }
			row(map, x0, x1, CHOWK_Z1, 66, "S", ends, seed + 10 + math.floor(x0), { 2, 3 })
		end, function(house)
			openHouse(map, house, CHOWK_Z1, 66, seed + 6)
		end)
		local bx0, bx1 = span(GATE_X, 60)
		row(map, bx0, bx1, 66, HALF_Z, "S", { west = false, east = false }, seed + 2, { 4, 5 }, LAHORE_BACK)
		local cx0, cx1 = span(60, SQUARE_X)
		local rand = CityKit.random(seed + 3)
		local wall = CityKit.pick(rand, WALLS)
		CityKit.block(map, {
			name = "CornerHouse",
			min = Vector2.new(cx0, CHOWK_Z1),
			max = Vector2.new(cx1, SQUARE_Z1),
			floors = 4,
			color = wall.color,
			material = wall.material,
			fronts = { "S", if sx < 0 then "E" else "W" },
			shops = true,
			style = LAHORE,
			seed = seed + 4,
		})
		wall = CityKit.pick(rand, WALLS)
		CityKit.block(map, {
			name = "House",
			min = Vector2.new(cx0, SQUARE_Z1),
			max = Vector2.new(cx1, HALF_Z),
			floors = 5,
			color = wall.color,
			material = wall.material,
			fronts = { if sx < 0 then "E" else "W" },
			style = LAHORE_BACK,
			seed = seed + 5,
		})
	end
end

-- The haveli: an old courtyard house you can enter, two floors and a roof
-- terrace between the gali and the wall road; jharokhas over both doors.
local function haveli(map: Model)
	local depth = -23 - ROAD_Z1
	MapKit.building(map, {
		name = "Haveli",
		min = Vector3.new(-HAVELI_X, 0, ROAD_Z1),
		sizeX = 2 * HAVELI_X,
		sizeZ = depth,
		floors = 2,
		doors = {
			{ side = "N", at = HAVELI_X, width = 6 },
			{ side = "S", at = HAVELI_X, width = 6 },
		},
		windows = {
			{ side = "N", at = 7 },
			{ side = "N", at = 29 },
			{ side = "S", at = 7 },
			{ side = "S", at = 29 },
		},
		terrace = true,
		color = BRICK,
	})
	local rand = CityKit.random(77)
	local north =
		CityKit.face(Vector3.new(HAVELI_X, 0, -23), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), 2 * HAVELI_X)
	local south = CityKit.face(
		Vector3.new(-HAVELI_X, 0, ROAD_Z1),
		Vector3.new(1, 0, 0),
		Vector3.new(0, 0, -1),
		2 * HAVELI_X
	)
	for _, face in { north, south } do
		CityKit.jharokha(map, face, HAVELI_X, 15, LAHORE, rand)
		-- A carved frame around the doorway.
		for _, side in { -1, 1 } do
			CityKit.detail(
				map,
				"DoorFrame",
				Vector3.new(0.8, 9, 0.6),
				CFrame.lookAt(
					face.start
						+ face.along * (HAVELI_X + side * 3.4)
						+ Vector3.new(0, 4.5, 0)
						+ face.out * 0.6,
					face.start + face.along * (HAVELI_X + side * 3.4) + Vector3.new(0, 4.5, 0) + face.out * 2
				),
				MARBLE,
				Enum.Material.Limestone
			)
		end
		CityKit.detail(
			map,
			"DoorLintel",
			Vector3.new(7.6, 0.9, 0.6),
			CFrame.lookAt(
				face.start + face.along * HAVELI_X + Vector3.new(0, 9.2, 0) + face.out * 0.6,
				face.start + face.along * HAVELI_X + Vector3.new(0, 9.2, 0) + face.out * 2
			),
			MARBLE,
			Enum.Material.Limestone
		)
	end
end

-- The square ------------------------------------------------------------------

-- The gate of the mosque on the square's north side, with its prayer hall,
-- domes and minarets behind: a landmark, never a place to fight.
local function mosque(map: Model)
	MapKit.box(
		map,
		"MosqueStep",
		Vector3.new(-SQUARE_X, 0, SQUARE_Z1),
		Vector3.new(SQUARE_X, 1, 77),
		SANDSTONE,
		Enum.Material.Sandstone
	)
	MapKit.box(
		map,
		"MosquePlinth",
		Vector3.new(-SQUARE_X, 0, 77),
		Vector3.new(SQUARE_X, 2, HALF_Z),
		SANDSTONE,
		Enum.Material.Sandstone
	)
	-- The gate: a tall pointed iwan in a marble frame.
	CityProps.archway(map, Vector3.new(0, 2, 81), 0, 14, 14, 7, 32, 28, 2, SANDSTONE, Enum.Material.Sandstone)
	MapKit.box(
		map,
		"GateHall",
		Vector3.new(-16, 2, 82),
		Vector3.new(16, 30, 96),
		SANDSTONE,
		Enum.Material.Sandstone
	)
	MapKit.box(
		map,
		"IwanRecess",
		Vector3.new(-7, 2, 81.9),
		Vector3.new(7, 23, 82),
		Color3.fromRGB(70, 40, 34),
		Enum.Material.Sandstone
	)
	MapKit.box(
		map,
		"IwanDoor",
		Vector3.new(-3.5, 2, 81.7),
		Vector3.new(3.5, 13, 81.9),
		WOOD,
		Enum.Material.WoodPlanks
	)
	for _, x in { -9.5, 9.5 } do
		CityKit.detail(
			map,
			"GateTrim",
			Vector3.new(0.8, 24, 0.4),
			CFrame.new(x, 14, 79.85),
			MARBLE,
			Enum.Material.Marble
		)
	end
	CityKit.detail(
		map,
		"GateTrim",
		Vector3.new(19.8, 0.8, 0.4),
		CFrame.new(0, 26, 79.85),
		MARBLE,
		Enum.Material.Marble
	)
	for _, sx in { -1, 1 } do
		MapKit.box(
			map,
			"MosqueWall",
			Vector3.new(math.min(sx * 16, sx * SQUARE_X), 2, 80),
			Vector3.new(math.max(sx * 16, sx * SQUARE_X), 16, 92),
			SANDSTONE,
			Enum.Material.Sandstone
		)
		for _, x in { 21, 26, 31 } do
			CityKit.detail(
				map,
				"Niche",
				Vector3.new(3, 7, 0.3),
				CFrame.new(sx * x, 8, 79.9),
				Color3.fromRGB(90, 46, 38),
				Enum.Material.Sandstone
			)
		end
		CityKit.column(
			map,
			"GateTurret",
			Vector3.new(sx * 14.5, 30, 83.5),
			4,
			3,
			MARBLE,
			Enum.Material.Marble
		)
		CityProps.dome(map, Vector3.new(sx * 14.5, 34, 83.5), 3.4, MARBLE)
		CityProps.minaret(map, Vector3.new(sx * 32, 0, 112), 74, 5, SANDSTONE, MARBLE)
	end
	MapKit.box(
		map,
		"PrayerHall",
		Vector3.new(-28, 0, 96),
		Vector3.new(28, 24, 116),
		SANDSTONE,
		Enum.Material.Sandstone
	)
	CityKit.column(map, "DomeDrum", Vector3.new(0, 24, 106), 5, 15, MARBLE, Enum.Material.Marble)
	CityProps.dome(map, Vector3.new(0, 30, 106), 17, MARBLE)
	for _, sx in { -1, 1 } do
		CityKit.column(map, "DomeDrum", Vector3.new(sx * 17, 24, 106), 3, 10, MARBLE, Enum.Material.Marble)
		CityProps.dome(map, Vector3.new(sx * 17, 28, 106), 11, MARBLE)
	end
end

-- The clock tower on its platform under a great tree, in the middle of the
-- chowk road where it meets the square: the road runs round it.
local function clockTower(map: Model)
	MapKit.box(
		map,
		"Platform",
		Vector3.new(-11, 0, 25),
		Vector3.new(11, 1, 43),
		MARBLE,
		Enum.Material.Limestone
	)
	MapKit.box(map, "TowerBase", Vector3.new(-4, 1, 30), Vector3.new(4, 22, 38), BRICK, Enum.Material.Brick)
	MapKit.box(
		map,
		"TowerBand",
		Vector3.new(-4.6, 21, 29.4),
		Vector3.new(4.6, 22.4, 38.6),
		MARBLE,
		Enum.Material.Limestone
	)
	MapKit.box(
		map,
		"TowerTop",
		Vector3.new(-3.5, 22.4, 30.5),
		Vector3.new(3.5, 31, 37.5),
		BRICK,
		Enum.Material.Brick
	)
	local rand = CityKit.random(5)
	for _, face in
		{
			CFrame.lookAt(Vector3.new(0, 27, 29.4), Vector3.new(0, 27, 20)),
			CFrame.lookAt(Vector3.new(0, 27, 38.6), Vector3.new(0, 27, 50)),
			CFrame.lookAt(Vector3.new(-4.1, 27, 34), Vector3.new(-20, 27, 34)),
			CFrame.lookAt(Vector3.new(4.1, 27, 34), Vector3.new(20, 27, 34)),
		}
	do
		local dial = CityKit.detail(
			map,
			"ClockFace",
			Vector3.new(0.3, 5, 5),
			face * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(246, 240, 224),
			Enum.Material.SmoothPlastic
		)
		dial.Shape = Enum.PartType.Cylinder
		CityKit.glow(dial, rand)
		CityKit.detail(
			map,
			"ClockHand",
			Vector3.new(0.3, 2, 0.1),
			face * CFrame.new(0, 0.8, -0.2),
			CityKit.WIRE
		)
		CityKit.detail(
			map,
			"ClockHand",
			Vector3.new(1.5, 0.3, 0.1),
			face * CFrame.new(0.6, 0, -0.2),
			CityKit.WIRE
		)
	end
	CityProps.dome(map, Vector3.new(0, 31, 34), 6.5, MARBLE)
	CityProps.tree(map, Vector3.new(8, 1, 40.5), 11, 14, rand, Color3.fromRGB(64, 92, 48))
	CityProps.charpai(map, Vector3.new(-8, 1, 39), 90)
	CityProps.charpai(map, Vector3.new(7.5, 1, 28), 90)
	for _, spot in { Vector3.new(-10, 1, 26), Vector3.new(10, 1, 26), Vector3.new(-10, 1, 42) } do
		MapKit.lamp(map, spot, Color3.fromRGB(255, 200, 130), 10, 28)
	end
end

local function squareLife(map: Model)
	local rand = CityKit.random(9)
	local goods = {
		Color3.fromRGB(220, 180, 60),
		Color3.fromRGB(200, 60, 40),
		Color3.fromRGB(240, 230, 210),
		Color3.fromRGB(90, 150, 60),
	}
	for _, spot in
		{
			{ -30, 52, 90 },
			{ -30, 64, 90 },
			{ 30, 50, -90 },
			{ 30, 62, -90 },
			{ -14, 70, 180 },
			{ 14, 70, 180 },
		}
	do
		CityProps.stall(
			map,
			Vector3.new(spot[1], 0, spot[2]),
			spot[3],
			CityKit.pick(rand, AWNINGS),
			goods,
			rand
		)
	end
	for _, spot in { { -22, 58, 0 }, { 22, 56, 0 }, { -6, 62, 90 } } do
		CityProps.charpai(map, Vector3.new(spot[1], 0, spot[2]), spot[3])
	end
	CityProps.rickshaw(map, Vector3.new(-20, 0, 48), 30, Color3.fromRGB(40, 120, 70))
	CityProps.rickshaw(map, Vector3.new(19, 0, 46), -150, Color3.fromRGB(220, 170, 40))
	CityProps.rickshaw(map, Vector3.new(-62, 0, 30), 90, Color3.fromRGB(40, 120, 70))
	CityProps.rickshaw(map, Vector3.new(72, 0, 38.5), -90, Color3.fromRGB(30, 90, 160))
	CityProps.rickshaw(map, Vector3.new(-96, 0, 38), -90, Color3.fromRGB(220, 170, 40))
	-- Lantern strings across the square and from the gate to the corners.
	for _, z in { 50, 58, 66 } do
		CityProps.lanterns(
			map,
			Vector3.new(-SQUARE_X, 15, z),
			Vector3.new(SQUARE_X, 15, z + 2),
			12,
			2.5,
			LANTERNS,
			rand
		)
	end
	for _, sx in { -1, 1 } do
		CityProps.lanterns(
			map,
			Vector3.new(sx * 9, 24, 80),
			Vector3.new(sx * SQUARE_X, 17, 44),
			9,
			2,
			LANTERNS,
			rand
		)
		MapKit.lamp(map, Vector3.new(sx * 34, 0, 46), Color3.fromRGB(255, 190, 120), 11, 30)
		MapKit.lamp(map, Vector3.new(sx * 34, 0, 72), Color3.fromRGB(255, 190, 120), 11, 30)
	end
end

-- Street life -------------------------------------------------------------------

-- Wires: tangled across the gali, strung on poles along the roads.
local function wires(map: Model)
	local rand = CityKit.random(21)
	for _, span in GALI do
		local x = span.x0 + 3
		while x < span.x1 - 2 do
			for _ = 1, rand(1, 2) do
				local a = Vector3.new(x + (rand() - 0.5) * 4, 11 + rand() * 7, span.s + 0.4)
				local b = Vector3.new(x + (rand() - 0.5) * 6, 11 + rand() * 7, span.n - 0.4)
				CityProps.wire(map, a, b, 0.6 + rand() * 1.4)
			end
			if rand() < 0.25 then
				CityProps.laundry(
					map,
					Vector3.new(x, 13 + rand() * 4, span.s + 0.4),
					Vector3.new(x + 2, 13 + rand() * 4, span.n - 0.4),
					rand
				)
			end
			x += 5 + rand() * 4
		end
	end
	local function poles(z: number, crossTo: number)
		local previous: Vector3? = nil
		for x = -GATE_X + 10, GATE_X - 10, 22 do
			local base = Vector3.new(x, 0, z)
			MapKit.part(
				map,
				"Pole",
				Vector3.new(0.8, 18, 0.8),
				CFrame.new(base + Vector3.new(0, 9, 0)),
				Color3.fromRGB(150, 146, 140),
				Enum.Material.Concrete
			)
			CityKit.detail(
				map,
				"Crossarm",
				Vector3.new(3.4, 0.3, 0.3),
				CFrame.new(base + Vector3.new(0, 17, 0)),
				Color3.fromRGB(70, 66, 60),
				Enum.Material.Wood
			)
			local top = base + Vector3.new(0, 17.2, 0)
			if previous then
				for _, dx in { -1.4, 0, 1.4 } do
					local offset = Vector3.new(0, 0, dx)
					CityProps.wire(map, previous + offset, top + offset, 1.2)
				end
			end
			CityProps.wire(map, top, Vector3.new(x + (rand() - 0.5) * 8, 12 + rand() * 5, crossTo), 1.4)
			previous = top
		end
	end
	poles(ROAD_Z1 - 1.5, ROAD_Z1)
	poles(CHOWK_Z0 + 1.5, CHOWK_Z1)
end

local function wallRoad(map: Model)
	local rand = CityKit.random(33)
	-- The tea kiosk in the middle of the road.
	MapKit.box(
		map,
		"Kiosk",
		Vector3.new(-5, 0, -88),
		Vector3.new(5, 8, -81),
		Color3.fromRGB(50, 110, 80),
		Enum.Material.Plaster
	)
	MapKit.box(
		map,
		"KioskRoof",
		Vector3.new(-6, 8, -89),
		Vector3.new(6, 8.6, -80),
		WOOD,
		Enum.Material.WoodPlanks
	)
	CityKit.sign(
		map,
		CFrame.lookAt(Vector3.new(0, 7, -80.7), Vector3.new(0, 7, -70)),
		Vector2.new(8, 1.6),
		{ text = "چائے", sub = "TEA · CHAI" },
		SIGN_COLORS[2]
	)
	CityKit.awning(
		map,
		CFrame.lookAt(Vector3.new(0, 7.8, -80.9), Vector3.new(0, 7.8, -70)),
		9,
		3,
		AWNINGS[1],
		AWNINGS[4]
	)
	CityProps.charpai(map, Vector3.new(-9, 0, -84), 0)
	CityProps.charpai(map, Vector3.new(9, 0, -85), 0)
	CityProps.rickshaw(map, Vector3.new(-80, 0, -90), 80, Color3.fromRGB(40, 120, 70))
	CityProps.rickshaw(map, Vector3.new(-42, 0, -79), -95, Color3.fromRGB(220, 170, 40))
	CityProps.rickshaw(map, Vector3.new(56, 0, -89), 95, Color3.fromRGB(30, 90, 160))
	CityProps.rickshaw(map, Vector3.new(96, 0, -79), -85, Color3.fromRGB(40, 120, 70))
	Vehicles.van(map, Vector3.new(32, 0, -84), 90)
	Vehicles.car(map, Vector3.new(-104, 0, -86), 90)
	for _, x in { -100, -64, -34, 36, 66, 104 } do
		CityProps.tree(map, Vector3.new(x, 0, ROAD_Z0 + 2.5), 9, 11, rand)
	end
	for _, x in { -72, -24, 24, 72 } do
		MapKit.lamp(map, Vector3.new(x, 0, ROAD_Z1 - 1), Color3.fromRGB(255, 190, 120), 11, 30)
	end
	-- Lamps in the gali squares, over the doorways.
	for _, spot in
		{ Vector3.new(-66, 0, -32), Vector3.new(-26, 0, -32), Vector3.new(26, 0, -4), Vector3.new(66, 0, -4) }
	do
		MapKit.lamp(map, spot, Color3.fromRGB(255, 180, 110), 9, 24)
	end
end

local function yards(map: Model)
	local rand = CityKit.random(41)
	for _, sx in { -1, 1 } do
		CityProps.tree(map, Vector3.new(sx * 135, 0, 28), 10, 12, rand)
		CityProps.tree(map, Vector3.new(sx * 135, 0, -78), 10, 12, rand)
		CityProps.rickshaw(map, Vector3.new(sx * 124, 0, -22), 0, Color3.fromRGB(40, 120, 70))
		CityProps.rickshaw(map, Vector3.new(sx * 134, 0, 78), 180, Color3.fromRGB(220, 170, 40))
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 137, 0, -90))
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 137, 0, -87.5))
		MapKit.prop(map, "Pallet", Vector3.new(sx * 136, 0, 46), 0)
		MapKit.lamp(map, Vector3.new(sx * 138.5, 0, -45), Color3.fromRGB(255, 190, 120), 10, 26)
		MapKit.lamp(map, Vector3.new(sx * 138.5, 0, 35), Color3.fromRGB(255, 190, 120), 10, 26)
	end
end

local function spawns(map: Model)
	for _, z in { -62, -50, -38, 0, 10, 58 } do
		MapKit.spawn(map, Vector3.new(-SPAWN_X, 0.5, z), "Alpha", Vector3.new(0, 0, z))
		MapKit.spawn(map, Vector3.new(SPAWN_X, 0.5, z), "Bravo", Vector3.new(0, 0, z))
	end
end

function ShahiChowk.build(map: Model)
	ground(map)
	cityWall(map)
	gateWalls(map)
	galiRows(map)
	northRows(map)
	local cellarZ = (CHOWK_Z1 + 66) / 2
	Houses.tunnel(map, { Vector2.new(-66, cellarZ), Vector2.new(66, cellarZ) })
	haveli(map)
	mosque(map)
	clockTower(map)
	squareLife(map)
	wires(map)
	wallRoad(map)
	yards(map)
	spawns(map)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 1947, {
		Color3.fromRGB(150, 110, 90),
		Color3.fromRGB(180, 150, 110),
		Color3.fromRGB(130, 90, 74),
		Color3.fromRGB(170, 160, 140),
	}, Enum.Material.Plaster, NumberRange.new(26, 46), nil, { face = "N", half = 44 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 80)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), Color3.fromRGB(140, 120, 104), Enum.Material.Pavement)
	MapKit.weather(map, "Dust", Vector3.new(0, 1, 50), Vector2.new(2 * SQUARE_X, 48))
	MapKit.menuShot(map, 1, Vector3.new(-22, 10, 43), Vector3.new(0, 20, 86))
	MapKit.menuShot(map, 2, Vector3.new(22, 24, 70), Vector3.new(-12, 25, 34))
	MapKit.menuShot(map, 3, Vector3.new(70, 70, -60), Vector3.new(0, 18, 30))
end

return ShahiChowk
