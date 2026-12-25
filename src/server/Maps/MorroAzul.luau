--!strict
-- Morro Azul (docs/CITY_MAPS_DESIGN.md, map 2): a hillside favela in Rio de
-- Janeiro, Brazil, at midday. The hill climbs from south to north in three
-- terraces joined by stairways; teams spawn in yards at the west and east
-- ends that reach all three. Lanes, bottom to top:
--   * the avenue at the foot of the hill (ground level): shops, a bus stop,
--     parked cars and palms: long range, broken up;
--   * the rua (terrace 1): a street of bars and shops, opening at the centre
--     into a praça with a big tree and a corner bar: medium range;
--   * the beco (terrace 1, behind the rua): an 8-stud alley between stacked
--     brick houses, kinking so no sightline runs its length: close range;
--   * the top street (terrace 2) and the quadra, the fenced football court at
--     the top of the hill, with floodlights and bleachers: medium range.
-- Stairways climb between the houses; cross alleys join the rua and the beco.
-- Exposed brick and painted plaster, steel window bars, blue water tanks on
-- every roof, wires everywhere. Towers of the city below to the south, green
-- granite hills behind.
-- One file over the usual 800 lines on purpose: a map is one layout, and
-- splitting it would scatter coordinates that have to agree.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local MapKit = require(script.Parent.MapKit)

local MorroAzul = {}

MorroAzul.id = "MorroAzul"
MorroAzul.displayName = "Morro Azul"
MorroAzul.city = "Rio de Janeiro, Brazil"
-- Midday: hard tropical sun, clear blue air, scattered cloud.
MorroAzul.lighting = {
	clockTime = 12.6,
	brightness = 3,
	outdoorAmbient = Color3.fromRGB(150, 152, 158),
	colorShiftTop = Color3.fromRGB(255, 244, 226),
	atmosphereDensity = 0.28,
	atmosphereHaze = 1.2,
	atmosphereColor = Color3.fromRGB(196, 216, 236),
	atmosphereDecay = Color3.fromRGB(150, 170, 200),
	grade = { brightness = 0.02, contrast = 0.12, saturation = 0.22, tint = Color3.fromRGB(255, 250, 242) },
	bloom = { intensity = 0.4, size = 24, threshold = 2 },
	sunRays = { intensity = 0.05, spread = 0.5 },
	ambient = Color3.fromRGB(112, 112, 118),
	clouds = { cover = 0.55, density = 0.6, color = Color3.fromRGB(255, 255, 255) },
} :: MapKit.Lighting

type Span = { x0: number, x1: number, s: number, n: number }
type Range = { number }

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116 -- houses run between -EDGE_X and EDGE_X; the yards lie beyond
local SPAWN_X = 132
local T1, T2 = 12, 24 -- terrace heights
local T1_Z0, T2_Z0 = -62, 10 -- where each terrace begins
local AVENUE_Z0, AVENUE_Z1 = -96, -80
local AVENUE_ROW_Z0 = -78 -- the avenue houses' fronts
local RUA_Z1 = -48 -- the rua runs from T1_Z0 to here
local ROW_SPLIT = -35 -- rua-facing and beco-facing houses meet here
local TOP_Z1 = 24 -- the top street runs from T2_Z0 to here
local TOP_ROW_Z1 = 44 -- houses along the top street
local PRACA_X = 20
local QUADRA_X = 36 -- the quadra's ground: |x| < QUADRA_X, north of TOP_Z1
local STAIR_WIDTH = 8

-- The beco, west to east, with its south and north building lines. Each kink
-- shifts the alley a full width; the praça interrupts it at the centre.
local BECO: { Span } = {
	{ x0 = -EDGE_X, x1 = -70, s = -22, n = -14 },
	{ x0 = -70, x1 = -56, s = -30, n = -14 },
	{ x0 = -56, x1 = -PRACA_X, s = -30, n = -22 },
	{ x0 = -PRACA_X, x1 = PRACA_X, s = -30, n = -14 },
	{ x0 = PRACA_X, x1 = 56, s = -30, n = -22 },
	{ x0 = 56, x1 = 70, s = -30, n = -14 },
	{ x0 = 70, x1 = EDGE_X, s = -22, n = -14 },
}
local CROSS_ALLEYS: { Range } = { { -90, -82 }, { 82, 90 } } -- rua to beco
local UP_ALLEYS: { Range } = { { -46, -38 }, { 38, 46 } } -- beco to top street
local AVENUE_STAIRS: { Range } = { { -68, -60 }, { -6, 6 }, { 60, 68 } } -- avenue to rua

local CONCRETE = Color3.fromRGB(158, 156, 150)
local BRICK = Color3.fromRGB(176, 96, 64)
local WALLS: { { color: Color3, material: Enum.Material } } = {
	{ color = BRICK, material = Enum.Material.Brick },
	{ color = Color3.fromRGB(160, 84, 56), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(186, 104, 70), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(110, 170, 210), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(232, 196, 80), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(226, 132, 150), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(124, 184, 112), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(232, 228, 218), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(70, 170, 170), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(200, 112, 72), material = Enum.Material.Plaster },
}
local AWNINGS = {
	Color3.fromRGB(40, 120, 200),
	Color3.fromRGB(230, 70, 50),
	Color3.fromRGB(250, 200, 40),
	Color3.fromRGB(40, 150, 80),
}
-- Portuguese trades and generic names, never brands.
local SIGNS: { CityKit.SignText } = {
	{ text = "PADARIA" },
	{ text = "AÇOUGUE" },
	{ text = "MERCADINHO" },
	{ text = "BAR DO MORRO" },
	{ text = "LANCHONETE" },
	{ text = "SALÃO DE BELEZA" },
	{ text = "FARMÁCIA" },
	{ text = "BORRACHARIA" },
	{ text = "MATERIAL DE CONSTRUÇÃO" },
	{ text = "CELULARES" },
	{ text = "AÇAÍ" },
	{ text = "PASTELARIA" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(250, 210, 40), fg = Color3.fromRGB(30, 60, 140) },
	{ bg = Color3.fromRGB(30, 120, 60), fg = Color3.fromRGB(255, 255, 255) },
	{ bg = Color3.fromRGB(200, 30, 40), fg = Color3.fromRGB(255, 255, 255) },
	{ bg = Color3.fromRGB(255, 255, 255), fg = Color3.fromRGB(30, 80, 170) },
	{ bg = Color3.fromRGB(90, 40, 120), fg = Color3.fromRGB(255, 230, 80) },
}
local RIO: CityKit.Style = {
	floorHeight = 10,
	windowWidth = 3,
	windowHeight = 3.6,
	windowSpacing = 5,
	frame = Color3.fromRGB(196, 196, 192),
	bars = Color3.fromRGB(40, 40, 44),
	barsChance = 0.5,
	balcony = "Rail",
	balconyColor = Color3.fromRGB(60, 60, 64),
	balconyChance = 0.16,
	band = CONCRETE,
	shopColors = {
		Color3.fromRGB(150, 156, 160),
		Color3.fromRGB(60, 100, 160),
		Color3.fromRGB(70, 130, 90),
		Color3.fromRGB(180, 60, 50),
	},
	openShopChance = 0.55,
	shopLightChance = 0.12,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = AWNINGS,
	awningChance = 0.3,
	awningDepth = 2.4,
	acChance = 0.15,
	tankColor = Color3.fromRGB(40, 92, 172),
	tankChance = 0.85,
	rebarChance = 0.35,
	litChance = 0.35,
	font = Enum.Font.GothamBlack,
}
-- Houses seen over other roofs: fewer windows, no balconies.
local RIO_BACK: CityKit.Style = table.clone(RIO)
RIO_BACK.windowSpacing = 6.5
RIO_BACK.balconyChance = 0
RIO_BACK.bars = nil
RIO_BACK.acChance = 0.08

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

type RowSpec = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	base: number,
	fronts: { CityKit.Face }, -- every house in the row
	shopFaces: { CityKit.Face }?, -- nil: no shops
	west: boolean?, -- dress the first house's west end
	east: boolean?,
	floors: Range,
	seed: number,
	style: CityKit.Style?,
}

-- A row of houses of varied widths, heights and colours.
local function row(map: Model, spec: RowSpec)
	local rand = CityKit.random(spec.seed)
	local x = spec.x0
	local index = 0
	while spec.x1 - x > 0.5 do
		local width = 8 + rand() * 6
		if spec.x1 - (x + width) < 6 then
			width = spec.x1 - x
		end
		index += 1
		local fronts = table.clone(spec.fronts)
		if index == 1 and spec.west then
			fronts[#fronts + 1] = "W"
		end
		if x + width >= spec.x1 - 0.01 and spec.east then
			fronts[#fronts + 1] = "E"
		end
		local wall = CityKit.pick(rand, WALLS)
		CityKit.block(map, {
			name = "House",
			min = Vector2.new(x, spec.z0),
			max = Vector2.new(x + width, spec.z1),
			base = spec.base,
			floors = rand(spec.floors[1], spec.floors[2]),
			color = wall.color,
			material = wall.material,
			fronts = fronts,
			shops = spec.shopFaces ~= nil,
			shopFaces = spec.shopFaces,
			style = spec.style or RIO,
			seed = spec.seed * 41 + index,
		})
		x += width
	end
end

-- Houses players can go into. The avenue's stand against the first terrace,
-- so only their upstairs back windows look out, just over the rua.
local AVENUE_HOUSES: { CityRows.OpenHouse } = {
	{ from = -46, to = -20, back = { "Closed", "Windows" } },
	{ from = 20, to = 46, back = { "Closed", "Windows" } },
}
local TOP_HOUSES: { CityRows.OpenHouse } = {
	{ from = -92, to = -66 },
	{ from = -62, to = -36 },
	{ from = 36, to = 62 },
	{ from = 66, to = 92 },
}

local function rowWithHouses(map: Model, spec: RowSpec, houses: { CityRows.OpenHouse })
	CityRows.around(spec.x0, spec.x1, houses, function(x0, x1, first, last)
		local part = table.clone(spec)
		part.x0, part.x1 = x0, x1
		part.west, part.east = first and spec.west, last and spec.east
		part.seed = spec.seed + math.floor(x0) * 3
		row(map, part)
	end, function(house)
		CityRows.openHouse(map, {
			x0 = house.from,
			x1 = house.to,
			z0 = spec.z0,
			z1 = spec.z1,
			base = spec.base,
			fronts = spec.fronts,
			floors = spec.floors,
			seed = spec.seed + math.floor(house.from),
			style = spec.style or RIO,
			walls = WALLS,
		}, house, false, false)
	end)
end

-- The hill ------------------------------------------------------------------------

local function terraces(map: Model)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		Color3.fromRGB(150, 146, 138),
		Enum.Material.Pavement
	)
	MapKit.box(
		map,
		"Terrace1",
		Vector3.new(-HALF_X, 0, T1_Z0),
		Vector3.new(HALF_X, T1, T2_Z0),
		Color3.fromRGB(138, 134, 126),
		Enum.Material.Concrete
	)
	MapKit.box(
		map,
		"Terrace2",
		Vector3.new(-HALF_X, 0, T2_Z0),
		Vector3.new(HALF_X, T2, HALF_Z),
		Color3.fromRGB(138, 134, 126),
		Enum.Material.Concrete
	)
	-- The avenue: asphalt between two kerbed pavements, a centre line.
	MapKit.box(
		map,
		"Avenue",
		Vector3.new(-HALF_X, 0, AVENUE_Z0),
		Vector3.new(HALF_X, 0.05, AVENUE_Z1),
		Color3.fromRGB(100, 100, 106),
		Enum.Material.Asphalt
	)
	for _, z in { { -HALF_Z, AVENUE_Z0 }, { AVENUE_Z1, AVENUE_ROW_Z0 } } do
		MapKit.box(
			map,
			"Pavement",
			Vector3.new(-HALF_X, 0, z[1]),
			Vector3.new(HALF_X, 0.4, z[2]),
			Color3.fromRGB(196, 190, 176),
			Enum.Material.Pavement
		)
	end
	CityProps.dashes(
		map,
		Vector3.new(-EDGE_X, 0.05, (AVENUE_Z0 + AVENUE_Z1) / 2),
		Vector3.new(EDGE_X, 0.05, (AVENUE_Z0 + AVENUE_Z1) / 2),
		9,
		4,
		Color3.fromRGB(240, 210, 60)
	)
	-- Worn paving on the rua and the beco.
	MapKit.box(
		map,
		"Rua",
		Vector3.new(-HALF_X, T1, T1_Z0),
		Vector3.new(HALF_X, T1 + 0.05, RUA_Z1),
		Color3.fromRGB(92, 90, 88),
		Enum.Material.Asphalt
	)
	for _, span in BECO do
		MapKit.box(
			map,
			"Beco",
			Vector3.new(span.x0, T1, span.s),
			Vector3.new(span.x1, T1 + 0.05, span.n),
			Color3.fromRGB(128, 124, 118),
			Enum.Material.Concrete
		)
	end
	MapKit.box(
		map,
		"TopStreet",
		Vector3.new(-HALF_X, T2, T2_Z0),
		Vector3.new(HALF_X, T2 + 0.05, TOP_Z1),
		Color3.fromRGB(92, 90, 88),
		Enum.Material.Asphalt
	)
end

-- Stairways: from the avenue to the rua, from the beco to the top street, and
-- in each yard.
local function stairways(map: Model)
	local paint = { Color3.fromRGB(230, 196, 60), Color3.fromRGB(60, 140, 90), Color3.fromRGB(40, 110, 190) }
	local function flight(
		x: number,
		z0: number,
		y0: number,
		z1: number,
		y1: number,
		width: number,
		index: number
	)
		-- Painted steps, a colour per flight, like the hill's tiled stairways.
		MapKit.stairs(
			map,
			"Stairs",
			Vector3.new(x, y0, z0),
			Vector3.new(x, y1, z1),
			width,
			paint[(index - 1) % #paint + 1]
		)
		for _, side in { -1, 1 } do
			local rail = CityKit.detail(
				map,
				"Handrail",
				Vector3.new(0.2, 0.2, math.sqrt((z1 - z0) ^ 2 + (y1 - y0) ^ 2)),
				CFrame.lookAt(
					Vector3.new(x + side * (width / 2 - 0.3), y0 + 3, z0),
					Vector3.new(x + side * (width / 2 - 0.3), y1 + 3, z1)
				) * CFrame.new(0, 0, -math.sqrt((z1 - z0) ^ 2 + (y1 - y0) ^ 2) / 2),
				Color3.fromRGB(60, 60, 64),
				Enum.Material.Metal
			)
			rail.Name = "Handrail"
		end
	end
	local rise = T1
	local run = rise * MapKit.STEP_RUN
	for index, range in AVENUE_STAIRS do
		flight((range[1] + range[2]) / 2, T1_Z0 - run, 0, T1_Z0, T1, range[2] - range[1], index)
	end
	for index, range in UP_ALLEYS do
		flight((range[1] + range[2]) / 2, T2_Z0 - run, T1, T2_Z0, T2, range[2] - range[1], index + 1)
	end
	for _, sx in { -1, 1 } do
		local x = sx * (EDGE_X + 8)
		flight(x, T1_Z0 - run, 0, T1_Z0, T1, STAIR_WIDTH, 1)
		flight(x, T2_Z0 - run, T1, T2_Z0, T2, STAIR_WIDTH, 2)
	end
end

-- Houses ------------------------------------------------------------------------

local function avenueRow(map: Model)
	for index, piece in without(-EDGE_X, EDGE_X, AVENUE_STAIRS) do
		rowWithHouses(map, {
			x0 = piece[1],
			x1 = piece[2],
			z0 = AVENUE_ROW_Z0,
			z1 = T1_Z0,
			base = 0,
			fronts = { "S", "N" },
			shopFaces = { "S" },
			west = isEdge(piece[1], AVENUE_STAIRS),
			east = isEdge(piece[2], AVENUE_STAIRS),
			floors = { 2, 2 },
			seed = 700 + index,
		}, AVENUE_HOUSES)
	end
end

local function terraceOneRows(map: Model)
	-- Facing the rua (the praça opens the middle).
	local ruaCuts = table.clone(CROSS_ALLEYS)
	table.insert(ruaCuts, { -PRACA_X, PRACA_X })
	for index, piece in without(-EDGE_X, EDGE_X, ruaCuts) do
		row(map, {
			x0 = piece[1],
			x1 = piece[2],
			z0 = RUA_Z1,
			z1 = ROW_SPLIT,
			base = T1,
			fronts = { "S" },
			shopFaces = { "S" },
			west = isEdge(piece[1], ruaCuts),
			east = isEdge(piece[2], ruaCuts),
			floors = { 2, 3 },
			seed = 800 + index,
		})
	end
	for index, span in BECO do
		local before, after = BECO[index - 1], BECO[index + 1]
		if span.x0 >= -PRACA_X and span.x1 <= PRACA_X then
			continue
		end
		-- South of the beco, facing it.
		for _, piece in without(span.x0, span.x1, CROSS_ALLEYS) do
			row(map, {
				x0 = piece[1],
				x1 = piece[2],
				z0 = ROW_SPLIT,
				z1 = span.s,
				base = T1,
				fronts = { "N" },
				west = piece[1] ~= span.x0 or (before ~= nil and before.s < span.s),
				east = piece[2] ~= span.x1 or (after ~= nil and after.s < span.s),
				floors = { 3, 3 },
				seed = 900 + index,
			})
		end
	end
	-- North of the beco: tall houses against the upper terrace, seen from the
	-- top street too.
	for index, span in BECO do
		local before, after = BECO[index - 1], BECO[index + 1]
		for _, piece in without(span.x0, span.x1, UP_ALLEYS) do
			row(map, {
				x0 = piece[1],
				x1 = piece[2],
				z0 = span.n,
				z1 = T2_Z0,
				base = T1,
				fronts = { "S", "N" },
				shopFaces = if span.x0 >= -PRACA_X and span.x1 <= PRACA_X then { "S" } else nil,
				west = piece[1] ~= span.x0 or (before ~= nil and before.n > span.n),
				east = piece[2] ~= span.x1 or (after ~= nil and after.n > span.n),
				floors = { 3, 4 },
				seed = 1000 + index,
			})
		end
	end
end

local function terraceTwoRows(map: Model)
	for _, sx in { -1, 1 } do
		local function span(a: number, b: number): (number, number)
			return math.min(sx * a, sx * b), math.max(sx * a, sx * b)
		end
		local seed = if sx < 0 then 1100 else 1200
		local x0, x1 = span(EDGE_X, QUADRA_X)
		rowWithHouses(map, {
			x0 = x0,
			x1 = x1,
			z0 = TOP_Z1,
			z1 = TOP_ROW_Z1,
			base = T2,
			fronts = { "S" },
			shopFaces = { "S" },
			west = sx > 0,
			east = sx < 0,
			floors = { 2, 3 },
			seed = seed + 1,
		}, TOP_HOUSES)
		local bx0, bx1 = span(EDGE_X, 60)
		row(map, {
			x0 = bx0,
			x1 = bx1,
			z0 = TOP_ROW_Z1,
			z1 = HALF_Z,
			base = T2,
			fronts = { "S" },
			floors = { 3, 4 },
			seed = seed + 2,
			style = RIO_BACK,
		})
		local cx0, cx1 = span(60, QUADRA_X)
		row(map, {
			x0 = cx0,
			x1 = cx1,
			z0 = TOP_ROW_Z1,
			z1 = HALF_Z,
			base = T2,
			fronts = { if sx < 0 then "E" else "W" },
			floors = { 3, 3 },
			seed = seed + 3,
		})
	end
	-- Behind the bleachers.
	row(map, {
		x0 = -QUADRA_X,
		x1 = QUADRA_X,
		z0 = 88,
		z1 = HALF_Z,
		base = T2,
		fronts = { "S" },
		floors = { 2, 3 },
		seed = 1300,
	})
end

-- Places ------------------------------------------------------------------------

-- The quadra: a painted concrete football court with goals, a fence, four
-- floodlights and bleachers, and a painted wall behind.
local function quadra(map: Model)
	local y = T2
	local x0, x1, z0, z1 = -28, 28, 32, 78
	local white = Color3.fromRGB(240, 240, 236)
	MapKit.box(
		map,
		"Court",
		Vector3.new(x0, y, z0),
		Vector3.new(x1, y + 0.08, z1),
		Color3.fromRGB(46, 108, 88),
		Enum.Material.SmoothPlastic
	)
	local function line(size: Vector3, centre: Vector3)
		CityKit.detail(map, "CourtLine", size, CFrame.new(centre), white, Enum.Material.SmoothPlastic)
	end
	local cz = (z0 + z1) / 2
	line(Vector3.new(x1 - x0, 0.04, 0.4), Vector3.new(0, y + 0.1, z0 + 0.2))
	line(Vector3.new(x1 - x0, 0.04, 0.4), Vector3.new(0, y + 0.1, z1 - 0.2))
	line(Vector3.new(0.4, 0.04, z1 - z0), Vector3.new(x0 + 0.2, y + 0.1, cz))
	line(Vector3.new(0.4, 0.04, z1 - z0), Vector3.new(x1 - 0.2, y + 0.1, cz))
	line(Vector3.new(0.4, 0.04, z1 - z0), Vector3.new(0, y + 0.1, cz))
	local circle = CityKit.detail(
		map,
		"CourtCircle",
		Vector3.new(0.04, 12, 12),
		CFrame.new(0, y + 0.09, cz) * CFrame.Angles(0, 0, math.rad(90)),
		white,
		Enum.Material.SmoothPlastic
	)
	circle.Shape = Enum.PartType.Cylinder
	local inner = CityKit.detail(
		map,
		"CourtCircle",
		Vector3.new(0.05, 11.2, 11.2),
		CFrame.new(0, y + 0.1, cz) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(46, 108, 88),
		Enum.Material.SmoothPlastic
	)
	inner.Shape = Enum.PartType.Cylinder
	-- Goals at the west and east ends: posts and bar block bodies, the net
	-- does not stop bullets.
	for _, sx in { -1, 1 } do
		local gx = sx * (x1 - 1)
		for _, dz in { -4, 4 } do
			MapKit.part(
				map,
				"GoalPost",
				Vector3.new(0.4, 6, 0.4),
				CFrame.new(gx, y + 3, cz + dz),
				white,
				Enum.Material.Metal
			)
		end
		MapKit.part(
			map,
			"GoalBar",
			Vector3.new(0.4, 0.4, 8.4),
			CFrame.new(gx, y + 6, cz),
			white,
			Enum.Material.Metal
		)
		local net = CityKit.detail(
			map,
			"GoalNet",
			Vector3.new(0.1, 6, 8),
			CFrame.new(gx + sx * 2, y + 3, cz),
			white,
			Enum.Material.Fabric
		)
		net.Transparency = 0.6
	end
	-- The fence: chain link bodies can't cross, bullets can; gaps to the top
	-- street and at each side.
	local fence = Color3.fromRGB(110, 116, 120)
	local function fenceRun(a: Vector3, b: Vector3)
		local length = (b - a).Magnitude
		local panel = MapKit.part(
			map,
			"Fence",
			Vector3.new(0.15, 6, length),
			CFrame.lookAt((a + b) / 2 + Vector3.new(0, 3, 0), b + Vector3.new(0, 3, 0)),
			fence,
			Enum.Material.DiamondPlate
		)
		panel.Transparency = 0.55
		panel.CanQuery = false
		panel.CastShadow = false
	end
	local fx0, fx1, fz0, fz1 = x0 - 2, x1 + 2, z0 - 2, z1 + 2
	fenceRun(Vector3.new(fx0, y, fz0), Vector3.new(-6, y, fz0))
	fenceRun(Vector3.new(6, y, fz0), Vector3.new(fx1, y, fz0))
	fenceRun(Vector3.new(fx0, y, fz1), Vector3.new(fx1, y, fz1))
	for _, fx in { fx0, fx1 } do
		fenceRun(Vector3.new(fx, y, fz0), Vector3.new(fx, y, cz - 6))
		fenceRun(Vector3.new(fx, y, cz + 6), Vector3.new(fx, y, fz1))
	end
	for _, corner in
		{
			Vector3.new(fx0, y, fz0),
			Vector3.new(fx1, y, fz0),
			Vector3.new(fx0, y, fz1),
			Vector3.new(fx1, y, fz1),
		}
	do
		CityKit.column(map, "FencePost", corner, 6.4, 0.4, fence, Enum.Material.Metal)
	end
	-- Floodlights at the four corners, on only at dusk and night.
	for _, corner in
		{
			Vector3.new(fx0 - 2, y, fz0 + 2),
			Vector3.new(fx1 + 2, y, fz0 + 2),
			Vector3.new(fx0 - 2, y, fz1 - 2),
			Vector3.new(fx1 + 2, y, fz1 - 2),
		}
	do
		MapKit.part(
			map,
			"FloodPole",
			Vector3.new(0.8, 18, 0.8),
			CFrame.new(corner + Vector3.new(0, 9, 0)),
			Color3.fromRGB(150, 150, 146),
			Enum.Material.Metal
		)
		local head = CityKit.detail(
			map,
			"Floodlight",
			Vector3.new(3, 1.6, 1),
			CFrame.lookAt(corner + Vector3.new(0, 18, 0), Vector3.new(0, y, cz)),
			Color3.fromRGB(240, 240, 230),
			Enum.Material.Glass
		)
		head:SetAttribute("LampGlow", true)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Angle = 70
		light.Range = 60
		light.Brightness = 2
		light.Color = Color3.fromRGB(240, 246, 255)
		light:SetAttribute("PropLight", true)
		light.Parent = head
	end
	-- Bleachers along the north side, and the painted wall behind them.
	for step = 1, 3 do
		MapKit.box(
			map,
			"Bleacher",
			Vector3.new(-26, y, 80 + (step - 1) * 2.4),
			Vector3.new(26, y + step, 82.4 + (step - 1) * 2.4),
			CONCRETE,
			Enum.Material.Concrete
		)
	end
	CityKit.sign(
		map,
		CFrame.lookAt(Vector3.new(0, y + 12, 87.6), Vector3.new(0, y + 12, 70)),
		Vector2.new(30, 4),
		{ text = "MORRO AZUL F.C.", sub = "QUADRA DA COMUNIDADE" },
		{ bg = Color3.fromRGB(30, 90, 180), fg = Color3.fromRGB(255, 220, 40) },
		Enum.Font.GothamBlack,
		false
	)
end

-- The praça: a big tree, benches and the corner bar in the middle of the rua.
local function praca(map: Model)
	local rand = CityKit.random(71)
	local y = T1
	MapKit.box(
		map,
		"Praca",
		Vector3.new(-PRACA_X, y, ROW_SPLIT - 13),
		Vector3.new(PRACA_X, y + 0.06, -14),
		Color3.fromRGB(196, 180, 150),
		Enum.Material.Cobblestone
	)
	-- The corner bar breaks the beco's line through the praça.
	CityKit.block(map, {
		name = "Bar",
		min = Vector2.new(-6, -30),
		max = Vector2.new(6, -20),
		base = y,
		floors = 1,
		color = Color3.fromRGB(232, 196, 80),
		material = Enum.Material.Plaster,
		fronts = { "S", "N" },
		shops = true,
		style = RIO,
		seed = 4,
	})
	CityKit.sign(
		map,
		CFrame.lookAt(Vector3.new(0, y + 11.4, -30.5), Vector3.new(0, y + 11.4, -40)),
		Vector2.new(10, 2),
		{ text = "BAR DA PRAÇA" },
		SIGN_COLORS[3]
	)
	CityProps.tree(map, Vector3.new(-12, y, -40), 10, 16, rand, Color3.fromRGB(60, 120, 50))
	CityProps.tree(map, Vector3.new(13, y, -18), 9, 12, rand, Color3.fromRGB(70, 130, 56))
	-- Plastic tables and chairs outside the bar.
	local red = Color3.fromRGB(200, 40, 40)
	for _, spot in { Vector3.new(-3, y, -36), Vector3.new(4, y, -37), Vector3.new(10, y, -40) } do
		MapKit.part(
			map,
			"BarTable",
			Vector3.new(2.6, 0.2, 2.6),
			CFrame.new(spot + Vector3.new(0, 2.4, 0)),
			red,
			Enum.Material.Plastic
		)
		CityKit.detail(
			map,
			"TableLeg",
			Vector3.new(0.3, 2.3, 0.3),
			CFrame.new(spot + Vector3.new(0, 1.15, 0)),
			red,
			Enum.Material.Plastic
		)
		for _, offset in { Vector3.new(-2, 0, 0), Vector3.new(2, 0, 0) } do
			MapKit.part(
				map,
				"BarChair",
				Vector3.new(1.4, 1.6, 1.4),
				CFrame.new(spot + offset + Vector3.new(0, 0.8, 0)),
				red,
				Enum.Material.Plastic
			)
		end
	end
	for _, spot in { { -16, -46, 0 }, { 16, -46, 0 } } do
		MapKit.part(
			map,
			"Bench",
			Vector3.new(6, 1.2, 1.6),
			CFrame.new(spot[1], y + 0.6, spot[2]),
			CONCRETE,
			Enum.Material.Concrete
		)
	end
end

-- Street life -------------------------------------------------------------------

local function wires(map: Model)
	local rand = CityKit.random(23)
	for _, span in BECO do
		if span.x0 >= -PRACA_X and span.x1 <= PRACA_X then
			continue
		end
		local x = span.x0 + 3
		while x < span.x1 - 2 do
			for _ = 1, rand(1, 2) do
				local a = Vector3.new(x + (rand() - 0.5) * 4, T1 + 10 + rand() * 7, span.s + 0.4)
				local b = Vector3.new(x + (rand() - 0.5) * 6, T1 + 10 + rand() * 7, span.n - 0.4)
				CityProps.wire(map, a, b, 0.5 + rand() * 1.5)
			end
			if rand() < 0.3 then
				CityProps.laundry(
					map,
					Vector3.new(x, T1 + 11 + rand() * 3, span.s + 0.4),
					Vector3.new(x + 1.5, T1 + 11 + rand() * 3, span.n - 0.4),
					rand
				)
			end
			x += 6 + rand() * 4
		end
	end
	-- Poles along the rua and the avenue, each feeding a tangle of drops.
	local function poles(y: number, z: number, dropTo: number)
		local previous: Vector3? = nil
		for x = -EDGE_X + 8, EDGE_X - 8, 24 do
			local base = Vector3.new(x, y, z)
			MapKit.part(
				map,
				"Pole",
				Vector3.new(0.8, 16, 0.8),
				CFrame.new(base + Vector3.new(0, 8, 0)),
				CONCRETE,
				Enum.Material.Concrete
			)
			CityKit.detail(
				map,
				"Transformer",
				Vector3.new(1.4, 2, 1.4),
				CFrame.new(base + Vector3.new(0, 13, 0.9)),
				Color3.fromRGB(90, 96, 96),
				Enum.Material.Metal
			)
			local top = base + Vector3.new(0, 15.4, 0)
			if previous then
				for _, dz in { -1, 0, 1 } do
					CityProps.wire(map, previous + Vector3.new(0, 0, dz), top + Vector3.new(0, 0, dz), 1.4)
				end
			end
			for _ = 1, 3 do
				CityProps.wire(
					map,
					top,
					Vector3.new(x + (rand() - 0.5) * 14, y + 9 + rand() * 6, dropTo),
					1.2
				)
			end
			previous = top
		end
	end
	poles(T1, T1_Z0 + 1, RUA_Z1)
	poles(0, AVENUE_ROW_Z0 - 1, AVENUE_ROW_Z0)
	poles(T2, TOP_Z1 - 1, TOP_Z1)
end

local function avenueLife(map: Model)
	local rand = CityKit.random(51)
	MapKit.car(map, "BoxVan", Vector3.new(-62, 0, -85), 90)
	MapKit.car(map, "CarArti", Vector3.new(36, 0, -92), -90)
	MapKit.car(map, "CarGordw", Vector3.new(-84, 0, -91), 90)
	MapKit.car(map, "CarArti", Vector3.new(90, 0, -85), 90)
	-- A bus stop on the south pavement.
	local stop = Vector3.new(4, 0.4, -98)
	for _, dx in { -4, 4 } do
		MapKit.part(
			map,
			"ShelterPost",
			Vector3.new(0.3, 8, 0.3),
			CFrame.new(stop + Vector3.new(dx, 4, 1)),
			Color3.fromRGB(60, 60, 64),
			Enum.Material.Metal
		)
	end
	CityKit.detail(
		map,
		"ShelterRoof",
		Vector3.new(10, 0.3, 3.6),
		CFrame.new(stop + Vector3.new(0, 8, 0)),
		Color3.fromRGB(40, 120, 180),
		Enum.Material.Glass
	)
	MapKit.part(
		map,
		"ShelterBench",
		Vector3.new(8, 1.2, 1.2),
		CFrame.new(stop + Vector3.new(0, 0.6, -0.8)),
		Color3.fromRGB(60, 60, 64),
		Enum.Material.Metal
	)
	CityKit.sign(
		map,
		CFrame.lookAt(stop + Vector3.new(0, 8.8, 1.8), stop + Vector3.new(0, 8.8, 10)),
		Vector2.new(5, 1.2),
		{ text = "PONTO DE ÔNIBUS" },
		SIGN_COLORS[4],
		Enum.Font.GothamBold,
		false
	)
	-- A newsstand.
	MapKit.box(
		map,
		"Banca",
		Vector3.new(-56, 0.4, -100),
		Vector3.new(-48, 8, -96.6),
		Color3.fromRGB(30, 110, 60),
		Enum.Material.Metal
	)
	CityKit.sign(
		map,
		CFrame.lookAt(Vector3.new(-52, 7, -96.4), Vector3.new(-52, 7, -80)),
		Vector2.new(7, 1.4),
		{ text = "BANCA DE JORNAL" },
		SIGN_COLORS[1]
	)
	for _, x in { -104, -76, -20, 20, 50, 104 } do
		CityProps.palm(map, Vector3.new(x, 0.4, -98), 14 + rand() * 4, rand)
	end
	for _, x in { -92, -40, 30, 76 } do
		MapKit.lamp(map, Vector3.new(x, 0.4, -99), Color3.fromRGB(255, 214, 160), 12, 32)
	end
	for _, x in { -66, 0, 66 } do
		MapKit.lamp(map, Vector3.new(x + 7, T1, -49), Color3.fromRGB(255, 214, 160), 10, 26)
	end
	MapKit.prop(map, "Cone", Vector3.new(-26, 0, -92))
	MapKit.prop(map, "Cone", Vector3.new(-24, 0, -92.5))
	MapKit.prop(map, "TireStack", Vector3.new(110, 0.4, -98))
end

local function streetLife(map: Model)
	-- The rua: a parked car and crates of empties outside the bars.
	MapKit.car(map, "CarGordw", Vector3.new(-50, T1, -57), 90)
	MapKit.car(map, "CarArti", Vector3.new(56, T1, -57), -90)
	for _, spot in
		{
			Vector3.new(-100, T1, -50),
			Vector3.new(-37, T1, -50),
			Vector3.new(30, T1, -51),
			Vector3.new(100, T1, -50),
		}
	do
		MapKit.cover(map, "Crates", spot, Vector3.new(3, 3, 3), Color3.fromRGB(200, 160, 40), 15)
	end
	-- The top street: a car up by the quadra.
	MapKit.car(map, "CarArti", Vector3.new(-70, T2, 17), 90)
	MapKit.car(map, "BoxVan", Vector3.new(84, T2, 16), -90)
	for _, x in { -96, -50, 50, 96 } do
		MapKit.lamp(map, Vector3.new(x, T2, TOP_Z1 - 1), Color3.fromRGB(255, 214, 160), 10, 26)
	end
end

-- Beyond the boundary: the city's towers to the south, more of the hill on
-- the other sides, and green granite peaks behind.
local function backdrop(map: Model)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 2016, {
		Color3.fromRGB(232, 230, 222),
		Color3.fromRGB(210, 204, 190),
		Color3.fromRGB(190, 196, 200),
		Color3.fromRGB(226, 214, 190),
	}, Enum.Material.Concrete, NumberRange.new(44, 96), { "N", "E", "W" })
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 1965, {
		BRICK,
		Color3.fromRGB(110, 170, 210),
		Color3.fromRGB(232, 196, 80),
		Color3.fromRGB(226, 132, 150),
		Color3.fromRGB(160, 84, 56),
	}, Enum.Material.Brick, NumberRange.new(40, 64), { "S" })
	for _, peak in { { -150, -60, 330, 260 }, { 120, -40, 300, 220 }, { 340, -20, 140, 180 } } do
		local hill = MapKit.part(
			map,
			"Morro",
			Vector3.new(peak[4], peak[4], peak[4]),
			CFrame.new(peak[1], peak[2], peak[3]),
			Color3.fromRGB(70, 108, 60),
			Enum.Material.Grass
		)
		hill.Shape = Enum.PartType.Ball
		hill.CanQuery = false
		hill.CastShadow = false
	end
end

local function spawns(map: Model)
	for _, z in { -44, -36, -28, -10, -4, 2 } do
		MapKit.spawn(map, Vector3.new(-SPAWN_X, T1 + 0.5, z), "Alpha", Vector3.new(0, T1, z))
		MapKit.spawn(map, Vector3.new(SPAWN_X, T1 + 0.5, z), "Bravo", Vector3.new(0, T1, z))
	end
end

function MorroAzul.build(map: Model)
	terraces(map)
	stairways(map)
	avenueRow(map)
	terraceOneRows(map)
	terraceTwoRows(map)
	quadra(map)
	praca(map)
	wires(map)
	avenueLife(map)
	streetLife(map)
	backdrop(map)
	spawns(map)
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 90)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), Color3.fromRGB(150, 146, 138), Enum.Material.Pavement)
	MapKit.menuShot(map, 1, Vector3.new(44, 9, -93), Vector3.new(0, 30, 10))
	MapKit.menuShot(map, 2, Vector3.new(-24, T2 + 8, 28), Vector3.new(10, T2 + 3, 70))
	MapKit.menuShot(map, 3, Vector3.new(11, 20, -56), Vector3.new(-23, 22, -21))
end

return MorroAzul
