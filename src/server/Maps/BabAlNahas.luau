--!strict
-- Bab al-Nahas (docs/CITY_MAPS_DESIGN.md, map 9): old Cairo at midday.
-- Sandstone and plaster houses with wooden mashrabiya bays, a market street
-- through a stone gate topped by two minarets, a domed fountain house, and a
-- great mosque front (seen, never entered) on the main street. The west and
-- east halves mirror each other. Lanes:
--   * the main street (long), split by the fountain house;
--   * the market street (medium) through the gate, whose top both teams
--     reach by stairs; two side lanes run beside it;
--   * the courtyard house (close): bent passages from the lane behind it,
--     stairs up to the loggia gallery over the courtyard (height).

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)
local Vehicles = require(script.Parent.Vehicles)

local BabAlNahas = {}

BabAlNahas.id = "BabAlNahas"
BabAlNahas.displayName = "Bab al-Nahas"
BabAlNahas.city = "Cairo, Egypt"
-- Midday: a high white sun through dusty air.
BabAlNahas.lighting = {
	clockTime = 12.8,
	brightness = 3.2,
	outdoorAmbient = Color3.fromRGB(160, 150, 135),
	colorShiftTop = Color3.fromRGB(255, 240, 215),
	atmosphereDensity = 0.38,
	atmosphereHaze = 2.2,
	atmosphereColor = Color3.fromRGB(230, 214, 180),
	atmosphereDecay = Color3.fromRGB(190, 160, 120),
	grade = { brightness = 0.02, contrast = 0.12, saturation = 0.05, tint = Color3.fromRGB(255, 244, 228) },
	bloom = { intensity = 0.4, size = 24, threshold = 2 },
	ambient = Color3.fromRGB(110, 104, 96),
	exposure = 0,
	clouds = { cover = 0.15, density = 0.3, color = Color3.fromRGB(255, 250, 240) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local DARB = { -64, -56 } -- the lane behind the courtyard house
local SIDE_LANE = { -14, -6 } -- the west-east lane between the blocks
local MAIN = { 34, 60 } -- the main street
local LANES_X = { { 70, 78 }, { 34, 42 } } -- |x| of the two north-south lanes
local MARKET_X = 12 -- the market street: |x| < MARKET_X, house to main street
local GATE = { z0 = 4, z1 = 14, top = 14, x = 34, arch = 5 }
local HOUSE = { x = 34, z0 = DARB[1], z1 = -14, height = 20 }
local COURT = { x = 20, z0 = -50, z1 = -24 }
local PASSAGE = { x0 = 12, x1 = 34, turn = { 12, 20 } } -- |x| spans of the bent entry
local GALLERY_Y = 10
local MOSQUE_X = 30

local SIGNS: { CityKit.SignText } = {
	{ text = "نحاس", sub = "COPPERWARE" },
	{ text = "عطارة", sub = "SPICES" },
	{ text = "قهوة", sub = "COFFEE" },
	{ text = "فول", sub = "FUL" },
	{ text = "كشري", sub = "KOSHARY" },
	{ text = "عصير", sub = "JUICE" },
	{ text = "خيامية", sub = "TENTMAKERS" },
	{ text = "مكتبة", sub = "BOOKS" },
	{ text = "عطور", sub = "PERFUME" },
	{ text = "صيدلية", sub = "PHARMACY" },
	{ text = "فطير", sub = "FETEER" },
	{ text = "حلواني", sub = "SWEETS" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(30, 90, 70), fg = Color3.fromRGB(250, 236, 200) },
	{ bg = Color3.fromRGB(240, 226, 190), fg = Color3.fromRGB(120, 40, 30) },
	{ bg = Color3.fromRGB(40, 60, 110), fg = Color3.fromRGB(250, 236, 200) },
	{ bg = Color3.fromRGB(170, 40, 36), fg = Color3.fromRGB(255, 240, 210) },
}
local CAIRO: CityKit.Style = {
	floorHeight = 10.5,
	windowWidth = 2.8,
	windowHeight = 4.8,
	windowSpacing = 8,
	frame = Color3.fromRGB(176, 150, 112),
	shutters = { Color3.fromRGB(96, 70, 46), Color3.fromRGB(60, 96, 80) },
	shutterChance = 0.4,
	bars = Color3.fromRGB(60, 50, 40),
	barsChance = 0.3,
	balcony = "Jharokha",
	balconyColor = Color3.fromRGB(110, 74, 44),
	balconyChance = 0.35,
	band = Color3.fromRGB(150, 110, 80),
	bandFloors = 1,
	shopColors = { Color3.fromRGB(90, 70, 50), Color3.fromRGB(60, 60, 64) },
	openShopChance = 0.75,
	shopLightChance = 0.03,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(170, 40, 36), Color3.fromRGB(40, 90, 70), Color3.fromRGB(200, 160, 60) },
	awningChance = 0.45,
	awningDepth = 2.6,
	acChance = 0.2,
	tankColor = Color3.fromRGB(60, 60, 64),
	tankChance = 0.15,
	parapet = Color3.fromRGB(190, 170, 130),
	rebarChance = 0.25,
	litChance = 0.15,
	font = Enum.Font.Arial,
}
local BACK: CityKit.Style = table.clone(CAIRO)
BACK.windowSpacing = 10
BACK.balconyChance = 0.2

local WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(196, 170, 130), material = Enum.Material.Sandstone },
	{ color = Color3.fromRGB(214, 196, 160), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(170, 140, 100), material = Enum.Material.Sandstone },
	{ color = Color3.fromRGB(150, 120, 90), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(228, 214, 186), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(184, 156, 120), material = Enum.Material.Plaster },
}

local STONE = Color3.fromRGB(206, 184, 146)
local RED_STONE = Color3.fromRGB(170, 96, 70)
local WOOD = Color3.fromRGB(110, 74, 44)
local COPPER = Color3.fromRGB(190, 110, 60)

local function face(position: Vector3, normal: Vector3): CFrame
	return CFrame.lookAt(position, position + normal)
end

local function span(a: number, b: number): (number, number)
	return math.min(a, b), math.max(a, b)
end

-- A box between two corners given with signed x, for mirrored pieces.
local function box(
	map: Instance,
	name: string,
	sx: number,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	color: Color3,
	material: Enum.Material?
)
	local a, b = span(sx * x0, sx * x1)
	return MapKit.box(
		map,
		name,
		Vector3.new(a, y0, z0),
		Vector3.new(b, y1, z1),
		color,
		material or Enum.Material.Sandstone
	)
end

-- A wooden mashrabiya bay on a wall, facing `normal`.
local function mashrabiya(map: Instance, at: Vector3, normal: Vector3, width: number, height: number)
	CityKit.detail(
		map,
		"Mashrabiya",
		Vector3.new(width, height, 1),
		face(at + normal * 0.5, normal),
		WOOD,
		Enum.Material.Wood
	)
	CityKit.detail(
		map,
		"MashrabiyaLattice",
		Vector3.new(width - 0.6, height - 0.8, 0.1),
		face(at + normal * 1.02, normal),
		Color3.fromRGB(70, 46, 28),
		Enum.Material.DiamondPlate
	)
	CityKit.detail(
		map,
		"MashrabiyaHood",
		Vector3.new(width + 0.6, 0.4, 1.6),
		face(at + normal * 0.6 + Vector3.new(0, height / 2 + 0.2, 0), normal),
		WOOD,
		Enum.Material.Wood
	)
end

-- Ground -----------------------------------------------------------------------------

local function ground(map: Instance)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		Color3.fromRGB(196, 178, 146),
		Enum.Material.Sand
	)
	CityRows.ground(
		map,
		"MarketPaving",
		-MARKET_X,
		HOUSE.z1,
		MARKET_X,
		MAIN[1],
		0.15,
		Color3.fromRGB(170, 156, 130),
		Enum.Material.Cobblestone
	)
	CityRows.ground(
		map,
		"MainStreet",
		-EDGE_X,
		MAIN[1],
		EDGE_X,
		MAIN[2],
		0.15,
		Color3.fromRGB(120, 116, 110),
		Enum.Material.Pavement
	)
end

-- Buildings --------------------------------------------------------------------------

local function row(map: Instance, spec: { [string]: any })
	spec.style = spec.style or CAIRO
	spec.walls = WALLS
	spec.floors = spec.floors or { 3, 5 }
	CityRows.mirrored(map, spec :: any)
end

local function rows(map: Instance)
	-- South of the lane behind the house, and the blocks between the lanes.
	row(map, {
		x0 = -EDGE_X,
		x1 = 0,
		z0 = -HALF_Z,
		z1 = DARB[1],
		fronts = { "N" },
		shopFaces = { "N" },
		first = true,
		last = false,
		seed = 600,
		style = BACK,
	})
	row(map, {
		x0 = -EDGE_X,
		x1 = -LANES_X[1][2],
		z0 = DARB[2],
		z1 = SIDE_LANE[1],
		fronts = { "N", "S" },
		shopFaces = { "S" },
		first = true,
		last = true,
		seed = 610,
		houses = { { from = -104, to = -78 } },
	})
	row(map, {
		x0 = -LANES_X[1][1],
		x1 = -LANES_X[2][2],
		z0 = DARB[2],
		z1 = SIDE_LANE[1],
		fronts = { "N", "S" },
		shopFaces = { "N" },
		first = true,
		last = true,
		seed = 620,
		houses = { { from = -LANES_X[1][1], to = -LANES_X[2][2] } },
	})
	row(map, {
		x0 = -EDGE_X,
		x1 = -LANES_X[1][2],
		z0 = SIDE_LANE[2],
		z1 = MAIN[1],
		fronts = { "N", "S" },
		shopFaces = { "N" },
		first = true,
		last = true,
		seed = 630,
	})
	row(map, {
		x0 = -LANES_X[1][1],
		x1 = -LANES_X[2][2],
		z0 = SIDE_LANE[2],
		z1 = MAIN[1],
		fronts = { "N", "S" },
		shopFaces = { "N", "S" },
		first = true,
		last = true,
		seed = 640,
		houses = { { from = -LANES_X[1][1], to = -LANES_X[2][2], cellar = "Side" } },
	})
	local inner, cellarZ = LANES_X[2][2], (SIDE_LANE[2] + MAIN[1]) / 2
	Houses.tunnel(map, { Vector2.new(-inner, cellarZ), Vector2.new(inner, cellarZ) })
	-- The market street's shops, either side of the gate.
	for index, z in { { HOUSE.z1, GATE.z0 }, { GATE.z1, MAIN[1] } } do
		row(map, {
			x0 = -LANES_X[2][1],
			x1 = -MARKET_X,
			z0 = z[1],
			z1 = z[2],
			axis = "Z",
			fronts = { "E", "W" },
			shopFaces = { "E" },
			first = false,
			last = index == 2,
			floors = { 1, 2 }, -- low, so the gate towers and minarets rise over them
			widths = { 6, 9 },
			seed = 650 + index * 10,
		})
	end
	-- North of the main street, beside the mosque.
	row(map, {
		x0 = -EDGE_X,
		x1 = -MOSQUE_X,
		z0 = MAIN[2],
		z1 = HALF_Z,
		fronts = { "S" },
		shopFaces = { "S" },
		first = true,
		last = false,
		seed = 680,
	})
end

-- The courtyard house --------------------------------------------------------------

local function houseShell(map: Instance, sx: number)
	local h = HOUSE.height
	-- The wing beside the courtyard, and the corner by the passage's turn.
	box(map, "HouseWing", sx, HOUSE.x, COURT.x, 0, h, DARB[2], HOUSE.z1, STONE)
	-- The passage from the lane, roofed, turning north into the courtyard.
	box(map, "PassageRoof", sx, PASSAGE.x0, PASSAGE.x1, 10, h, DARB[1], DARB[2], STONE)
	box(map, "PassageRoof", sx, PASSAGE.turn[1], PASSAGE.turn[2], 10, h, DARB[2], COURT.z0, STONE)
	local lamp = CityKit.ball(
		map,
		"PassageLamp",
		Vector3.new(sx * 24, 8.6, (DARB[1] + DARB[2]) / 2),
		1.2,
		COPPER,
		Enum.Material.Glass
	)
	CityKit.decor(lamp)
	lamp:SetAttribute("LampGlow", true)
	-- The bay windows: on the lane outside and over the courtyard.
	for _, z in { -48, -36, -24 } do
		mashrabiya(map, Vector3.new(sx * HOUSE.x, 14, z), Vector3.new(sx, 0, 0), 4, 5)
	end
	for _, z in { -44, -32 } do
		mashrabiya(map, Vector3.new(sx * COURT.x, 14, z), Vector3.new(-sx, 0, 0), 4, 5)
	end
	-- Stairs up to the gallery.
	local run = GALLERY_Y * MapKit.STEP_RUN
	MapKit.stairs(
		map,
		"GalleryStairs",
		Vector3.new(sx * 6, 0, COURT.z1 - 3),
		Vector3.new(sx * (6 + run), GALLERY_Y, COURT.z1 - 3),
		6,
		STONE
	)
end

local function house(map: Instance)
	local h = HOUSE.height
	-- Between the two passages, the south wing.
	MapKit.box(
		map,
		"HouseSouth",
		Vector3.new(-PASSAGE.x0, 0, DARB[1]),
		Vector3.new(PASSAGE.x0, h, COURT.z0),
		STONE,
		Enum.Material.Sandstone
	)
	-- The north wing: rooms below, the gallery (maq'ad) above, open to the courtyard.
	MapKit.box(
		map,
		"HouseNorth",
		Vector3.new(-COURT.x, 0, COURT.z1),
		Vector3.new(COURT.x, GALLERY_Y - 1, HOUSE.z1),
		STONE,
		Enum.Material.Sandstone
	)
	MapKit.slab(
		map,
		"Gallery",
		Vector2.new(-COURT.x, COURT.z1),
		Vector2.new(COURT.x, HOUSE.z1),
		GALLERY_Y,
		nil,
		Color3.fromRGB(150, 120, 90)
	)
	MapKit.box(
		map,
		"GalleryBack",
		Vector3.new(-COURT.x, GALLERY_Y, HOUSE.z1 - 2),
		Vector3.new(COURT.x, h, HOUSE.z1),
		STONE,
		Enum.Material.Sandstone
	)
	MapKit.box(
		map,
		"GalleryRoof",
		Vector3.new(-COURT.x, h - 1, COURT.z1),
		Vector3.new(COURT.x, h, HOUSE.z1),
		WOOD,
		Enum.Material.Wood
	)
	for x = -12, 12, 6 do -- clear of the stairs' tops at either end
		CityKit.column(
			map,
			"GalleryColumn",
			Vector3.new(x, GALLERY_Y, COURT.z1 + 0.6),
			h - 1 - GALLERY_Y,
			0.9,
			Color3.fromRGB(236, 226, 206),
			Enum.Material.Marble
		).CanCollide =
			true
	end
	for _, sx in { -1, 1 } do
		houseShell(map, sx)
	end
	-- The courtyard: marble paving, a fountain, a tree, a bench.
	local mid = (COURT.z0 + COURT.z1) / 2
	CityRows.ground(
		map,
		"CourtPaving",
		-COURT.x,
		COURT.z0,
		COURT.x,
		COURT.z1,
		0.1,
		Color3.fromRGB(222, 212, 192),
		Enum.Material.Marble
	)
	-- A wooden balustrade along the gallery's edge, open where the stairs arrive.
	CityKit.detail(
		map,
		"Balustrade",
		Vector3.new(28, 2.6, 0.4),
		CFrame.new(0, GALLERY_Y + 1.3, COURT.z1 + 0.3),
		WOOD,
		Enum.Material.Wood
	)
	CityKit.column(
		map,
		"Fountain",
		Vector3.new(0, 0, mid),
		1.2,
		7,
		Color3.fromRGB(214, 200, 176),
		Enum.Material.Marble
	).CanCollide =
		true
	CityKit.column(
		map,
		"FountainBowl",
		Vector3.new(0, 1.2, mid),
		2.4,
		1.6,
		Color3.fromRGB(214, 200, 176),
		Enum.Material.Marble
	).CanCollide =
		true
	CityProps.tree(map, Vector3.new(-12, 0, COURT.z0 + 6), 12, 6, CityKit.random(700))
	MapKit.cover(map, "Bench", Vector3.new(12, 0, COURT.z0 + 4), Vector3.new(6, 1.6, 1.6), WOOD, 0)
	-- Bays over the market street.
	for _, x in { -6, 6 } do
		mashrabiya(map, Vector3.new(x, 14, HOUSE.z1), Vector3.zAxis, 4, 5)
	end
end

-- The gate ---------------------------------------------------------------------------

local function gate(map: Instance)
	local g = GATE
	CityProps.archway(
		map,
		Vector3.new(0, 0, (g.z0 + g.z1) / 2),
		0,
		2 * g.arch,
		7,
		3,
		2 * g.arch,
		g.top,
		g.z1 - g.z0,
		STONE,
		Enum.Material.Sandstone
	)
	local rand = CityKit.random(710)
	for _, sx in { -1, 1 } do
		box(map, "GateWall", sx, g.arch, g.x, 0, g.top, g.z0, g.z1, STONE)
		-- The towers, each crowned by a minaret.
		box(map, "GateTower", sx, 20, 28, 0, 30, g.z0 - 2, g.z1 + 2, STONE)
		box(map, "TowerBand", sx, 19.8, 28.2, 16, 17.4, g.z0 - 2.2, g.z1 + 2.2, RED_STONE)
		CityProps.minaret(
			map,
			Vector3.new(sx * 24, 30, (g.z0 + g.z1) / 2),
			26,
			3.4,
			STONE,
			Color3.fromRGB(226, 210, 176)
		)
		-- Battlements along the top, cover from the street below.
		-- (none on the south edge where the stairs arrive)
		for x = 2, 18, 4 do
			local zs = if x >= 5 and x <= 13 then { g.z1 - 0.6 } else { g.z0 + 0.6, g.z1 - 0.6 }
			for _, z in zs do
				box(map, "Merlon", sx, x - 0.7, x + 0.7, g.top, g.top + 2.4, z - 0.6, z + 0.6, STONE)
			end
		end
		-- Stairs up the south face, one each side of the street.
		local run = g.top * MapKit.STEP_RUN
		MapKit.stairs(
			map,
			"GateStairs",
			Vector3.new(sx * 9, 0.15, g.z0 - run),
			Vector3.new(sx * 9, g.top, g.z0),
			6,
			STONE
		)
		-- Copper lamps and cloth over the market street.
		for _, z in { g.z1 + 6, g.z1 + 13 } do
			CityProps.lanterns(
				map,
				Vector3.new(sx * MARKET_X, 11, z),
				Vector3.new(0, 11, z),
				2,
				0.4,
				{ COPPER },
				rand
			)
		end
	end
	-- The tentmakers' cloth strung over the market, north of the gate.
	local cloths = {
		Color3.fromRGB(190, 50, 40),
		Color3.fromRGB(40, 90, 150),
		Color3.fromRGB(220, 170, 50),
		Color3.fromRGB(40, 120, 90),
	}
	for index, z in { 18, 24, 30 } do
		CityKit.detail(
			map,
			"Khayamiya",
			Vector3.new(2 * MARKET_X, 0.15, 4),
			CFrame.new(0, 12.5, z) * CFrame.Angles(math.rad(if index % 2 == 0 then 6 else -6), 0, 0),
			cloths[index],
			Enum.Material.Leather
		)
	end
end

-- The main street ------------------------------------------------------------------

local function mosque(map: Instance)
	local z0, h = MAIN[2] + 2, 26
	MapKit.box(
		map,
		"Mosque",
		Vector3.new(-MOSQUE_X, 0, z0),
		Vector3.new(MOSQUE_X, h, HALF_Z),
		STONE,
		Enum.Material.Sandstone
	)
	-- Striped stone courses, a tall portal, and the dome behind.
	for _, y in { 4, 10, 16 } do
		CityKit.detail(
			map,
			"Ablaq",
			Vector3.new(2 * MOSQUE_X + 0.2, 1.4, 0.2),
			CFrame.new(0, y, z0 - 0.1),
			RED_STONE,
			Enum.Material.Sandstone
		)
	end
	CityKit.detail(
		map,
		"Portal",
		Vector3.new(10, 20, 0.4),
		CFrame.new(0, 10, z0 - 0.2),
		Color3.fromRGB(150, 130, 100),
		Enum.Material.Sandstone
	)
	CityKit.detail(
		map,
		"PortalDoor",
		Vector3.new(4, 7, 0.3),
		CFrame.new(0, 3.5, z0 - 0.45),
		Color3.fromRGB(80, 60, 40),
		Enum.Material.WoodPlanks
	)
	CityProps.archway(
		map,
		Vector3.new(0, 20, z0 - 0.5),
		0,
		10,
		0,
		4,
		10,
		4,
		0.6,
		STONE,
		Enum.Material.Sandstone
	)
	CityProps.dome(map, Vector3.new(0, h, 84), 24, Color3.fromRGB(196, 176, 140))
	for x = -MOSQUE_X + 2, MOSQUE_X - 2, 4 do
		CityKit.detail(
			map,
			"Cresting",
			Vector3.new(1.4, 1.8, 1.4),
			CFrame.new(x, h + 0.9, z0 + 0.7),
			STONE,
			Enum.Material.Sandstone
		)
	end
	for _, sx in { -1, 1 } do
		CityProps.minaret(
			map,
			Vector3.new(sx * (MOSQUE_X - 3), h, z0 + 3),
			34,
			4,
			STONE,
			Color3.fromRGB(226, 210, 176)
		)
	end
end

local function sabil(map: Instance)
	local z = (MAIN[1] + MAIN[2]) / 2
	MapKit.box(
		map,
		"Sabil",
		Vector3.new(-8, 0, z - 5),
		Vector3.new(8, 9, z + 5),
		STONE,
		Enum.Material.Sandstone
	)
	CityKit.detail(
		map,
		"SabilBand",
		Vector3.new(16.4, 1.2, 10.4),
		CFrame.new(0, 7, z),
		RED_STONE,
		Enum.Material.Sandstone
	)
	for _, sx in { -1, 1 } do
		CityKit.detail(
			map,
			"SabilGrille",
			Vector3.new(0.3, 4, 6),
			CFrame.new(sx * 8.1, 3.6, z),
			COPPER,
			Enum.Material.Metal
		)
	end
	CityProps.dome(map, Vector3.new(0, 9, z), 9, Color3.fromRGB(196, 180, 148))
end

local function streets(map: Instance)
	local rand = CityKit.random(720)
	local goods = {
		Color3.fromRGB(200, 120, 40),
		Color3.fromRGB(190, 110, 60),
		Color3.fromRGB(120, 160, 60),
		Color3.fromRGB(200, 60, 50),
	}
	for _, sx in { -1, 1 } do
		CityProps.stall(
			map,
			Vector3.new(sx * 60, 0.15, MAIN[2] - 6),
			180,
			Color3.fromRGB(190, 60, 40),
			goods,
			rand
		)
		CityProps.stall(
			map,
			Vector3.new(sx * 96, 0.15, MAIN[2] - 6),
			180,
			Color3.fromRGB(40, 100, 80),
			goods,
			rand
		)
		Vehicles.car(map, Vector3.new(sx * 80, 0.15, MAIN[1] + 8), 90)
		MapKit.cover(
			map,
			"Bales",
			Vector3.new(sx * 40, 0.15, MAIN[1] + 9),
			Vector3.new(4, 3, 3),
			Color3.fromRGB(220, 206, 176),
			10
		)
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 104, 0.15, MAIN[1] + 12),
			Vector3.new(3, 3, 3),
			Color3.fromRGB(150, 110, 70),
			12
		)
		-- Washing over the lanes, wires over the darb.
		for _, z in { -40, -26, 6, 20 } do
			CityProps.laundry(
				map,
				Vector3.new(sx * LANES_X[1][1], 14, z),
				Vector3.new(sx * LANES_X[1][2], 14, z),
				rand
			)
		end
		local wx0, wx1 = span(sx * EDGE_X, sx * HOUSE.x)
		CityRows.wires(map, wx0, wx1, DARB[1], DARB[2], 0, 730 + sx)
		for _, x in { 50, 100 } do
			MapKit.lamp(map, Vector3.new(sx * x, 0.15, MAIN[1] + 0.8), Color3.fromRGB(255, 214, 160), 10, 26)
		end
		MapKit.lamp(map, Vector3.new(sx * 96, 0.05, SIDE_LANE[2] - 0.8), Color3.fromRGB(255, 214, 160), 9, 22)
		MapKit.lamp(map, Vector3.new(sx * 60, 0.05, DARB[2] - 0.8), Color3.fromRGB(255, 214, 160), 9, 22)
	end
	MapKit.lamp(map, Vector3.new(-10.6, 0.15, 21), Color3.fromRGB(255, 200, 140), 9, 24)
	MapKit.lamp(map, Vector3.new(10.6, 0.15, 27), Color3.fromRGB(255, 200, 140), 9, 24)
end

local function skyline(map: Instance)
	CityProps.skyline(
		map,
		Vector2.new(HALF_X, HALF_Z),
		3209,
		{ Color3.fromRGB(196, 170, 130), Color3.fromRGB(214, 196, 160), Color3.fromRGB(170, 140, 100) },
		Enum.Material.Sandstone,
		NumberRange.new(24, 40)
	)
end

function BabAlNahas.build(map: Model)
	ground(map)
	rows(map)
	house(map)
	gate(map)
	mosque(map)
	sabil(map)
	streets(map)
	skyline(map)
	CityRows.spawns(map, SPAWN_X, 0, { -88, -40, -24, 6, 24, 80 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), Color3.fromRGB(196, 178, 146), Enum.Material.Sand)
	MapKit.menuShot(map, 1, Vector3.new(-64, 7, 46), Vector3.new(0, 30, 80))
	MapKit.menuShot(map, 2, Vector3.new(0, 21, 52), Vector3.new(-35, 22, 17))
	MapKit.menuShot(map, 3, Vector3.new(12, 6, -46), Vector3.new(-6, 12, -20))
end

return BabAlNahas
