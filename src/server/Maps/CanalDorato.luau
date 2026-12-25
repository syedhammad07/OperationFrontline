--!strict
-- Canal Dorato (docs/CITY_MAPS_DESIGN.md, map 11): Venice, Italy, in the last
-- gold light of the day. Ochre and rose palaces with pointed windows, a wide
-- canal with a covered stone bridge, a campo with a brick bell tower and a
-- domed church. The west and east halves mirror each other. Lanes:
--   * the great canal (long): shallow enough to wade, a quay on both sides,
--     closed in the middle by the bridge and two cargo barges;
--   * the shopping street in the south and the street behind the campo
--     (medium), and the campo itself;
--   * the calle (close), ten studs wide, humpback bridges over two side
--     canals that can be waded as well;
--   * height: the bridge, and the terrace on the fish market's roof.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)

local CanalDorato = {}

CanalDorato.id = "CanalDorato"
CanalDorato.displayName = "Canal Dorato"
CanalDorato.city = "Venice, Italy"
-- Golden hour: a low sun along the canal, warm haze, pink sky.
CanalDorato.lighting = {
	clockTime = 17.8,
	brightness = 2.2,
	outdoorAmbient = Color3.fromRGB(150, 128, 122),
	colorShiftTop = Color3.fromRGB(255, 190, 120),
	atmosphereDensity = 0.3,
	atmosphereHaze = 1.7,
	atmosphereColor = Color3.fromRGB(246, 206, 176),
	atmosphereDecay = Color3.fromRGB(210, 130, 110),
	grade = { brightness = 0.03, contrast = 0.12, saturation = 0.2, tint = Color3.fromRGB(255, 240, 224) },
	bloom = { intensity = 0.5, size = 26, threshold = 1.7 },
	sunRays = { intensity = 0.12, spread = 0.7 },
	ambient = Color3.fromRGB(116, 102, 104),
	exposure = 0.1,
	clouds = { cover = 0.45, density = 0.4, color = Color3.fromRGB(255, 214, 196) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local SOUTH_STREET = { -74, -60 }
local QUAY_S = { -36, -28 }
local CANAL = { x = 112, z0 = -28, z1 = -8 }
local QUAY_N = { -8, 0 }
local CALLE = { 19, 29 }
local NORTH_STREET = { 54, 66 }
local CAMPO_X = 30 -- the campo: |x| < CAMPO_X, from the north quay to the church
local CHURCH = { x = 16, z = 44 }
local SCUOLA = { x = 10, z = -62 } -- the guild hall that closes the south street
local PIAZZETTA_X = 14
local RIO = { x0 = -74, x1 = -66 } -- the side canal, from the great canal to the north street
local BED = -3 -- canal floor; water surface above it
local WATER = -1.1
local MARKET = { x0 = -60, x1 = -32, top = 11 } -- the fish market hall
local MARKET_ALLEY = { -72, -60 }
local BRIDGE = { x = 10, top = 10 }

local WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(214, 142, 92), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(196, 106, 84), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(230, 184, 120), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(226, 160, 140), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(238, 214, 176), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(170, 88, 66), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(206, 122, 104), material = Enum.Material.Plaster },
}
-- Italian with English beneath: what is sold, never a brand.
local SIGNS: { CityKit.SignText } = {
	{ text = "OSTERIA", sub = "TAVERN" },
	{ text = "MASCHERE", sub = "MASKS" },
	{ text = "VETRO SOFFIATO", sub = "BLOWN GLASS" },
	{ text = "GELATERIA", sub = "ICE CREAM" },
	{ text = "PASTICCERIA", sub = "PASTRY" },
	{ text = "LIBRERIA", sub = "BOOKS" },
	{ text = "MERLETTI", sub = "LACE" },
	{ text = "CAFFÈ", sub = "COFFEE" },
	{ text = "FORNO", sub = "BAKERY" },
	{ text = "VINI", sub = "WINE" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(60, 26, 28), fg = Color3.fromRGB(240, 204, 120) },
	{ bg = Color3.fromRGB(28, 52, 48), fg = Color3.fromRGB(240, 214, 150) },
	{ bg = Color3.fromRGB(242, 232, 210), fg = Color3.fromRGB(110, 30, 34) },
	{ bg = Color3.fromRGB(26, 34, 60), fg = Color3.fromRGB(240, 214, 150) },
}
local STONE = Color3.fromRGB(212, 202, 184)
local VENICE: CityKit.Style = {
	floorHeight = 11,
	windowWidth = 2.6,
	windowHeight = 6.8,
	windowSpacing = 7,
	frame = STONE,
	sill = STONE,
	shutters = { Color3.fromRGB(44, 84, 62), Color3.fromRGB(70, 50, 38), Color3.fromRGB(52, 90, 96) },
	shutterChance = 0.4,
	balcony = "Rail",
	balconyColor = STONE,
	balconyChance = 0.16,
	band = STONE,
	bandFloors = 1,
	shopColors = { Color3.fromRGB(70, 44, 32), Color3.fromRGB(40, 60, 52), Color3.fromRGB(90, 34, 34) },
	openShopChance = 0.7,
	shopLightChance = 0.08,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(150, 40, 40), Color3.fromRGB(236, 220, 180), Color3.fromRGB(40, 80, 64) },
	awningChance = 0.35,
	awningDepth = 2.2,
	acChance = 0,
	tankChance = 0,
	litChance = 0.35,
	litTints = { Color3.fromRGB(176, 104, 44), Color3.fromRGB(190, 124, 58), Color3.fromRGB(150, 84, 36) },
	font = Enum.Font.Garamond,
}
local BACK: CityKit.Style = table.clone(VENICE)
BACK.windowSpacing = 9.5
BACK.balconyChance = 0.05

local TERRACOTTA = { Color3.fromRGB(176, 92, 62), Color3.fromRGB(160, 80, 56), Color3.fromRGB(190, 108, 74) }
local PAVING = Color3.fromRGB(170, 160, 148)
local BRICK = Color3.fromRGB(166, 84, 62)
local GOLD = Color3.fromRGB(214, 170, 70)
local LAMP = Color3.fromRGB(214, 140, 84)
local WOOD = MapKit.WOOD

local function roof(map: Instance): (Vector2, Vector2, number, number) -> ()
	return function(min: Vector2, max: Vector2, top: number, seed: number)
		local rand = CityKit.random(seed)
		local span = math.min(max.X - min.X, max.Y - min.Y)
		local rise = math.clamp(span * 0.28, 3, 6)
		CityProps.gable(map, min, max, top, rise, CityKit.pick(rand, TERRACOTTA), Enum.Material.ClayRoofTiles)
		-- The flared chimneys of the city.
		local spot = Vector3.new(min.X + (max.X - min.X) * (0.25 + rand() * 0.5), top, (min.Y + max.Y) / 2)
		CityKit.decor(CityKit.column(map, "Chimney", spot, rise + 3, 1.3, BRICK, Enum.Material.Brick))
		CityKit.decor(
			CityKit.column(
				map,
				"ChimneyCap",
				spot + Vector3.new(0, rise + 3, 0),
				1.4,
				2.6,
				BRICK,
				Enum.Material.Brick
			)
		)
	end
end

-- Ground and water -----------------------------------------------------------------

local function plate(map: Instance, x0: number, z0: number, x1: number, z1: number)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(x0, -6, z0),
		Vector3.new(x1, 0, z1),
		PAVING,
		Enum.Material.Cobblestone
	)
end

local function water(map: Instance, x0: number, z0: number, x1: number, z1: number)
	MapKit.box(
		map,
		"CanalBed",
		Vector3.new(x0, -6, z0),
		Vector3.new(x1, BED, z1),
		Color3.fromRGB(84, 92, 74),
		Enum.Material.Slate
	)
	local surface = MapKit.box(
		map,
		"CanalWater",
		Vector3.new(x0, WATER - 0.2, z0),
		Vector3.new(x1, WATER, z1),
		Color3.fromRGB(46, 120, 116),
		Enum.Material.Glass
	)
	surface.Transparency = 0.25
	CityKit.decor(surface)
	surface.Reflectance = 0.12
end

local function ground(map: Instance)
	local c, r = CANAL, RIO
	plate(map, -HALF_X, -HALF_Z, HALF_X, c.z0)
	plate(map, -HALF_X, c.z0, -c.x, c.z1)
	plate(map, c.x, c.z0, HALF_X, c.z1)
	plate(map, -HALF_X, c.z1, r.x0, NORTH_STREET[1])
	plate(map, r.x1, c.z1, -r.x1, NORTH_STREET[1])
	plate(map, -r.x0, c.z1, HALF_X, NORTH_STREET[1])
	plate(map, -HALF_X, NORTH_STREET[1], HALF_X, HALF_Z)
	water(map, -c.x, c.z0, c.x, c.z1)
	water(map, r.x0, c.z1, r.x1, NORTH_STREET[1])
	water(map, -r.x1, c.z1, -r.x0, NORTH_STREET[1])
	CityRows.ground(
		map,
		"CampoPaving",
		-CAMPO_X,
		0.5,
		CAMPO_X,
		CHURCH.z,
		0.05,
		Color3.fromRGB(196, 178, 158),
		Enum.Material.Pavement
	)
	for _, z in { 8, 22, 36 } do
		CityRows.ground(
			map,
			"CampoBand",
			-CAMPO_X,
			z - 0.5,
			CAMPO_X,
			z + 0.5,
			0.08,
			STONE,
			Enum.Material.Marble
		)
	end
	local run = -BED * MapKit.STEP_RUN
	local mid = (c.z0 + c.z1) / 2
	for _, sx in { -1, 1 } do
		-- White stone edges along the quays.
		for _, z in { c.z0 - 0.5, c.z1 + 0.5 } do
			CityRows.ground(
				map,
				"QuayEdge",
				math.min(sx * BRIDGE.x, sx * c.x),
				z - 0.5,
				math.max(sx * BRIDGE.x, sx * c.x),
				z + 0.5,
				0.1,
				STONE,
				Enum.Material.Limestone
			)
		end
		-- Ways out of the water: the canal's ends, water stairs along both
		-- quays, and the side canals' north ends.
		MapKit.stairs(
			map,
			"WaterStairs",
			Vector3.new(sx * (c.x - run), BED, mid),
			Vector3.new(sx * c.x, 0, mid),
			c.z1 - c.z0,
			STONE
		)
		for _, x in { 88, 44 } do
			MapKit.stairs(
				map,
				"WaterStairs",
				Vector3.new(sx * (x - run), BED, c.z1 - 2),
				Vector3.new(sx * x, 0, c.z1 - 2),
				4,
				STONE
			)
		end
		for _, x in { 100, 30 } do
			MapKit.stairs(
				map,
				"WaterStairs",
				Vector3.new(sx * (x - run), BED, c.z0 + 2),
				Vector3.new(sx * x, 0, c.z0 + 2),
				4,
				STONE
			)
		end
		local rio = -sx * (r.x0 + r.x1) / 2
		MapKit.stairs(
			map,
			"WaterStairs",
			Vector3.new(rio, BED, NORTH_STREET[1] - run),
			Vector3.new(rio, 0, NORTH_STREET[1]),
			r.x1 - r.x0,
			STONE
		)
	end
end

-- Palaces and houses ----------------------------------------------------------------

local function rows(map: Instance)
	local onBlock = roof(map)
	local rio = { RIO.x0, RIO.x1 }
	-- South of the shopping street, up to the guild hall.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -SCUOLA.x,
		z0 = -HALF_Z,
		z1 = SOUTH_STREET[1],
		fronts = { "N" },
		shopFaces = { "N" },
		first = true,
		floors = { 3, 4 },
		seed = 400,
		houses = { { from = -64, to = -38 } },
		style = VENICE,
		walls = WALLS,
		onBlock = onBlock,
	})
	-- Between the street and the great canal.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = MARKET_ALLEY[1],
		z0 = SOUTH_STREET[2],
		z1 = QUAY_S[1],
		fronts = { "S", "N" },
		shopFaces = { "S" },
		first = true,
		last = true,
		floors = { 3, 4 },
		seed = 410,
		style = VENICE,
		walls = WALLS,
		onBlock = onBlock,
	}, { { -98, -90 } })
	CityRows.mirrored(map, {
		x0 = MARKET.x1,
		x1 = -PIAZZETTA_X,
		z0 = SOUTH_STREET[2],
		z1 = QUAY_S[1],
		fronts = { "S", "N" },
		shopFaces = { "S", "N" },
		first = true,
		last = true,
		floors = { 3, 4 },
		widths = { 14, 20 },
		seed = 420,
		style = VENICE,
		walls = WALLS,
		onBlock = onBlock,
	})
	-- Between the north quay and the calle.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -CAMPO_X,
		z0 = QUAY_N[2],
		z1 = CALLE[1],
		fronts = { "S", "N" },
		shopFaces = { "N" },
		first = true,
		last = true,
		floors = { 3, 4 },
		seed = 430,
		style = VENICE,
		walls = WALLS,
		onBlock = onBlock,
	}, { rio, { -50, -42 } })
	-- Between the calle and the north street.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -CAMPO_X,
		z0 = CALLE[2],
		z1 = NORTH_STREET[1],
		fronts = { "S", "N" },
		shopFaces = { "S", "N" },
		first = true,
		last = true,
		floors = { 2, 4 },
		seed = 440,
		style = BACK,
		walls = WALLS,
		onBlock = onBlock,
	}, { { -100, -91 }, rio, { -54, -46 } })
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -CHURCH.x,
		z0 = NORTH_STREET[2],
		z1 = HALF_Z,
		fronts = { "S" },
		shopFaces = { "S" },
		first = true,
		floors = { 3, 4 },
		seed = 450,
		houses = { { from = -106, to = -80 }, { from = -46, to = -20, cellar = "Side" } },
		style = BACK,
		walls = WALLS,
		onBlock = onBlock,
	})
	local cellarZ = (NORTH_STREET[2] + HALF_Z) / 2
	Houses.tunnel(map, { Vector2.new(-20, cellarZ), Vector2.new(20, cellarZ) })
	CityKit.block(map, {
		name = "Scuola",
		min = Vector2.new(-SCUOLA.x, -HALF_Z),
		max = Vector2.new(SCUOLA.x, SCUOLA.z),
		floors = 3,
		color = STONE,
		material = Enum.Material.Marble,
		fronts = { "N", "E", "W" },
		style = VENICE,
		seed = 461,
	})
end

-- The fish market: an open hall of brick piers whose flat roof is a terrace
-- over the canal, reached by a stair in the alley beside it.
local function market(map: Instance)
	local z0, z1 = SOUTH_STREET[2], QUAY_S[1]
	local top = MARKET.top
	local run = top * MapKit.STEP_RUN
	for i, sx in { -1, 1 } do
		local rand = CityKit.random(470 + i)
		local function X(x: number): number
			return -sx * x
		end
		local function span(
			x0: number,
			y0: number,
			az: number,
			x1: number,
			y1: number,
			bz: number,
			name: string,
			color: Color3,
			material: Enum.Material
		): Part
			return MapKit.box(
				map,
				name,
				Vector3.new(X(x0), y0, az),
				Vector3.new(X(x1), y1, bz),
				color,
				material
			)
		end
		span(MARKET.x0, top - 1, z0, MARKET.x1, top, z1, "MarketRoof", STONE, Enum.Material.Limestone)
		-- Brick piers, with pointed arches between them on both long sides.
		local bays = 4
		local bay = (MARKET.x1 - MARKET.x0) / bays
		for index = 0, bays do
			local x = math.clamp(MARKET.x0 + index * bay, MARKET.x0 + 0.8, MARKET.x1 - 0.8)
			for _, z in { z0 + 0.8, (z0 + z1) / 2, z1 - 0.8 } do
				MapKit.box(
					map,
					"MarketPier",
					Vector3.new(X(x) - 0.8, 0, z - 0.8),
					Vector3.new(X(x) + 0.8, top - 1, z + 0.8),
					BRICK,
					Enum.Material.Brick
				)
			end
			if index < bays then
				for _, z in { z0 + 0.8, z1 - 0.8 } do
					CityProps.archway(
						map,
						Vector3.new(X(x + bay / 2), 0, z),
						0,
						bay - 1.6,
						7.4,
						2.6,
						bay - 1.6,
						top - 1,
						1,
						STONE,
						Enum.Material.Limestone
					)
				end
			end
		end
		-- The terrace: a stone balustrade, open where the stair arrives.
		local landing = { z0 = z1 - 8, z1 = z1 - 4 }
		local function rail(x0: number, az: number, x1: number, bz: number)
			span(x0, top, az, x1, top + 2.6, bz, "Balustrade", STONE, Enum.Material.Limestone)
		end
		rail(MARKET.x0, z1 - 0.8, MARKET.x1, z1)
		rail(MARKET.x0, z0, MARKET.x1, z0 + 0.8)
		rail(MARKET.x0, z0, MARKET.x0 + 0.8, landing.z0)
		rail(MARKET.x0, landing.z1, MARKET.x0 + 0.8, z1)
		MapKit.stairs(
			map,
			"MarketStairs",
			Vector3.new(X(MARKET.x0 - 2), 0, landing.z0 - run),
			Vector3.new(X(MARKET.x0 - 2), top, landing.z0),
			4,
			STONE
		)
		span(
			MARKET.x0 - 4,
			0,
			landing.z0,
			MARKET.x0,
			top,
			landing.z1,
			"MarketLanding",
			BRICK,
			Enum.Material.Brick
		)
		-- Fish stalls inside, planters and café parasols above.
		for _, spot in { Vector3.new(-53, 0, -54), Vector3.new(-39, 0, -54), Vector3.new(-46, 0, -42) } do
			CityProps.stall(map, Vector3.new(X(spot.X), 0, spot.Z), 0, Color3.fromRGB(160, 40, 40), {
				Color3.fromRGB(190, 210, 220),
				Color3.fromRGB(230, 130, 100),
				Color3.fromRGB(230, 236, 240),
			}, rand)
		end
		for _, spot in { Vector3.new(-52, top, -50), Vector3.new(-40, top, -44) } do
			MapKit.box(
				map,
				"Planter",
				Vector3.new(X(spot.X) - 3, top, spot.Z - 1),
				Vector3.new(X(spot.X) + 3, top + 2.8, spot.Z + 1),
				BRICK,
				Enum.Material.Brick
			)
			CityKit.decor(
				MapKit.box(
					map,
					"PlanterLeaves",
					Vector3.new(X(spot.X) - 2.8, top + 2.8, spot.Z - 0.8),
					Vector3.new(X(spot.X) + 2.8, top + 3.8, spot.Z + 0.8),
					CityKit.LEAVES,
					Enum.Material.LeafyGrass
				)
			)
		end
	end
end

-- The bridge --------------------------------------------------------------------------

local function bridge(map: Instance)
	local b, c = BRIDGE, CANAL
	local mid = (c.z0 + c.z1) / 2
	local run = b.top * MapKit.STEP_RUN
	MapKit.stairs(
		map,
		"BridgeStairs",
		Vector3.new(0, 0, c.z0 - run),
		Vector3.new(0, b.top, c.z0),
		b.x * 2,
		STONE
	)
	MapKit.stairs(
		map,
		"BridgeStairs",
		Vector3.new(0, 0, c.z1 + run),
		Vector3.new(0, b.top, c.z1),
		b.x * 2,
		STONE
	)
	MapKit.box(
		map,
		"BridgeDeck",
		Vector3.new(-b.x, b.top - 1, c.z0),
		Vector3.new(b.x, b.top, c.z1),
		STONE,
		Enum.Material.Limestone
	)
	-- One arch, quay to quay.
	CityProps.archway(
		map,
		Vector3.new(0, 0, mid),
		90,
		c.z1 - c.z0,
		2.5,
		b.top - 3.5,
		c.z1 - c.z0,
		b.top - 1,
		b.x * 2,
		STONE,
		Enum.Material.Limestone
	)
	for _, sx in { -1, 1 } do
		MapKit.box(
			map,
			"BridgeParapet",
			Vector3.new(sx * (b.x - 0.8), b.top, c.z0),
			Vector3.new(sx * b.x, b.top + 2.6, c.z1),
			STONE,
			Enum.Material.Limestone
		)
		-- Little shops along each side, with a gap that looks down the canal.
		for _, z in { c.z0 + 4, c.z1 - 4 } do
			MapKit.box(
				map,
				"BridgeShop",
				Vector3.new(sx * 5.6, b.top, z - 2.4),
				Vector3.new(sx * (b.x - 0.8), b.top + 8, z + 2.4),
				WOOD,
				Enum.Material.WoodPlanks
			)
			local window = CityKit.detail(
				map,
				"BridgeShopWindow",
				Vector3.new(0.2, 3.6, 3.6),
				CFrame.new(sx * 5.5, b.top + 4.4, z),
				CityKit.WINDOW_DAY,
				Enum.Material.Glass
			)
			CityKit.glow(window, CityKit.random(480 + z))
		end
	end
	MapKit.box(
		map,
		"PorticoBeam",
		Vector3.new(-b.x, b.top + 8, c.z0 + 1.6),
		Vector3.new(b.x, b.top + 9, c.z1 - 1.6),
		STONE,
		Enum.Material.Limestone
	)
	CityProps.gable(
		map,
		Vector2.new(-b.x - 0.5, c.z0 + 1),
		Vector2.new(b.x + 0.5, c.z1 - 1),
		b.top + 9,
		4.5,
		TERRACOTTA[1],
		Enum.Material.ClayRoofTiles
	)
end

-- Boats -----------------------------------------------------------------------------------

-- A gondola lying along x: a black hull low enough to shoot over.
local function gondola(map: Instance, x: number, z: number, heading: number)
	local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(90 * heading), 0)
	local black = Color3.fromRGB(24, 24, 28)
	MapKit.part(
		map,
		"GondolaHull",
		Vector3.new(3, 3, 13),
		frame * CFrame.new(0, -1.1, 0),
		black,
		Enum.Material.SmoothPlastic
	)
	for _, tip in { -1, 1 } do
		CityKit.detail(
			map,
			"GondolaTip",
			Vector3.new(1.6, 1, 5),
			frame * CFrame.new(0, 0.9, tip * 8) * CFrame.Angles(math.rad(tip * -24), 0, 0),
			black,
			Enum.Material.SmoothPlastic
		)
	end
	CityKit.detail(
		map,
		"GondolaIron",
		Vector3.new(0.2, 3.4, 0.9),
		frame * CFrame.new(0, 2.6, -10.4),
		Color3.fromRGB(210, 212, 216),
		Enum.Material.Metal
	)
	CityKit.detail(
		map,
		"GondolaSeat",
		Vector3.new(2.4, 1.2, 2),
		frame * CFrame.new(0, 1, 1.5),
		Color3.fromRGB(150, 26, 34),
		Enum.Material.Leather
	)
end

-- A cargo barge under the bridge: with its crates it closes the long view
-- along the canal, leaving a way round.
local function barge(map: Instance, x0: number, z0: number, x1: number, z1: number, seed: number)
	local rand = CityKit.random(seed)
	MapKit.box(
		map,
		"BargeHull",
		Vector3.new(x0, BED, z0),
		Vector3.new(x1, 0.4, z1),
		Color3.fromRGB(40, 66, 84),
		Enum.Material.WoodPlanks
	)
	local crates = 3
	local width = (x1 - x0 - 1.2) / crates
	for index = 1, crates do
		local x = x0 + 0.6 + (index - 1) * width
		MapKit.box(
			map,
			"BargeCrates",
			Vector3.new(x, 0.4, z0 + 0.3),
			Vector3.new(x + width - 0.1, 5.8 + rand() * 0.8, z1 - 0.3),
			WOOD:Lerp(Color3.fromRGB(190, 150, 100), rand()),
			Enum.Material.WoodPlanks
		)
	end
end

local function boats(map: Instance)
	barge(map, -16, -27, -3, -18.4, 491)
	barge(map, 3, -17.6, 16, -9, 492)
	for _, sx in { -1, 1 } do
		gondola(map, sx * 34, -13, sx)
		gondola(map, sx * 58, -24, -sx)
		gondola(map, sx * 78, -15, sx)
		-- A water taxi: varnished wood and a white cabin, good hard cover.
		local x = sx * 96
		MapKit.box(
			map,
			"TaxiHull",
			Vector3.new(x - 8, BED, -21),
			Vector3.new(x + 8, 0.6, -15.5),
			Color3.fromRGB(140, 76, 40),
			Enum.Material.Wood
		)
		MapKit.box(
			map,
			"TaxiCabin",
			Vector3.new(x - 4, 0.6, -20.4),
			Vector3.new(x + 4, 4.4, -16.1),
			STONE,
			Enum.Material.SmoothPlastic
		)
		local glass = MapKit.box(
			map,
			"TaxiWindows",
			Vector3.new(x - 3.4, 2, -20.55),
			Vector3.new(x + 3.4, 3.6, -15.95),
			CityKit.WINDOW_DAY,
			Enum.Material.Glass
		)
		CityKit.decor(glass)
		-- Striped mooring poles along both quays.
		for i, px in { 24, 37, 52, 63, 84, 106 } do
			local z = if i % 2 == 0 then CANAL.z0 + 1 else CANAL.z1 - 1
			local stripe = if i % 3 == 0 then Color3.fromRGB(40, 80, 140) else Color3.fromRGB(170, 36, 40)
			for band = 0, 4 do
				CityKit.decor(
					CityKit.column(
						map,
						"MooringPole",
						Vector3.new(sx * px, BED + band * 1.9, z),
						1.9,
						0.7,
						if band % 2 == 0 then stripe else STONE,
						Enum.Material.Wood
					)
				)
			end
		end
	end
end

-- Humpback bridges over the side canals, high enough to wade under.
local function humpbacks(map: Instance)
	local rise = 4
	local run = rise * MapKit.STEP_RUN
	for _, sx in { -1, 1 } do
		local function X(x: number): number
			return -sx * x
		end
		for _, lane in { QUAY_N, CALLE } do
			local width = lane[2] - lane[1]
			local z = (lane[1] + lane[2]) / 2
			local x0, x1 = RIO.x0 - 1, RIO.x1 + 1
			MapKit.stairs(
				map,
				"HumpStairs",
				Vector3.new(X(x0 - run), 0, z),
				Vector3.new(X(x0), rise, z),
				width,
				STONE
			)
			MapKit.stairs(
				map,
				"HumpStairs",
				Vector3.new(X(x1 + run), 0, z),
				Vector3.new(X(x1), rise, z),
				width,
				STONE
			)
			MapKit.box(
				map,
				"HumpDeck",
				Vector3.new(X(x0), rise - 0.7, lane[1]),
				Vector3.new(X(x1), rise, lane[2]),
				BRICK,
				Enum.Material.Brick
			)
			for _, side in { lane[1], lane[2] - 0.6 } do
				MapKit.box(
					map,
					"HumpParapet",
					Vector3.new(X(x0), rise, side),
					Vector3.new(X(x1), rise + 2.4, side + 0.6),
					STONE,
					Enum.Material.Limestone
				)
			end
		end
	end
end

-- The campo ---------------------------------------------------------------------------------

local function campanile(map: Instance)
	local z0, z1 = CALLE[1] - 1, CALLE[2] + 1
	local half = 5.5
	local mid = (z0 + z1) / 2
	MapKit.box(
		map,
		"Campanile",
		Vector3.new(-half, 0, z0),
		Vector3.new(half, 58, z1),
		BRICK,
		Enum.Material.Brick
	)
	MapKit.box(
		map,
		"CampanileBase",
		Vector3.new(-half - 0.6, 0, z0 - 0.6),
		Vector3.new(half + 0.6, 4, z1 + 0.6),
		STONE,
		Enum.Material.Limestone
	)
	-- The belfry, its openings on all four sides, and a green spire.
	MapKit.box(
		map,
		"Belfry",
		Vector3.new(-half - 0.4, 58, z0 - 0.4),
		Vector3.new(half + 0.4, 70, z1 + 0.4),
		STONE,
		Enum.Material.Limestone
	)
	for _, x in { -3, 0, 3 } do
		for _, z in { z0 - 0.5, z1 + 0.5 } do
			CityKit.detail(
				map,
				"BelfryOpening",
				Vector3.new(2, 7.6, 0.2),
				CFrame.new(x, 64, z),
				Color3.fromRGB(44, 32, 30),
				Enum.Material.SmoothPlastic
			)
		end
		for _, side in { -1, 1 } do
			CityKit.detail(
				map,
				"BelfryOpening",
				Vector3.new(0.2, 7.6, 2),
				CFrame.new(side * (half + 0.5), 64, mid + x),
				Color3.fromRGB(44, 32, 30),
				Enum.Material.SmoothPlastic
			)
		end
	end
	for step = 0, 6 do
		local size = 11 - step * 1.6
		MapKit.part(
			map,
			"Spire",
			Vector3.new(size, 2.8, size),
			CFrame.new(0, 71.4 + step * 2.8, mid),
			Color3.fromRGB(94, 136, 118),
			Enum.Material.Metal
		)
	end
	CityKit.ball(map, "SpireBall", Vector3.new(0, 91.5, mid), 1.8, GOLD, Enum.Material.Metal)
	for _, x in { -3.4, 0, 3.4 } do
		for _, z in { z0 - 0.1, z1 + 0.1 } do
			CityKit.detail(
				map,
				"CampanileRib",
				Vector3.new(1, 50, 0.4),
				CFrame.new(x, 31, z),
				Color3.fromRGB(184, 100, 74),
				Enum.Material.Brick
			)
		end
	end
end

-- The church behind the campo (never entered): white stone and a great dome.
local function church(map: Instance)
	local c = CHURCH
	MapKit.box(
		map,
		"Church",
		Vector3.new(-c.x, 0, c.z),
		Vector3.new(c.x, 28, HALF_Z),
		STONE,
		Enum.Material.Marble
	)
	CityKit.column(map, "Drum", Vector3.new(0, 28, 74), 12, 28, STONE, Enum.Material.Marble)
	CityProps.dome(map, Vector3.new(0, 40, 74), 27, Color3.fromRGB(150, 164, 160), GOLD)
	for _, x in { -11, 11 } do
		CityKit.column(map, "Lantern", Vector3.new(x, 28, 54), 7, 7, STONE, Enum.Material.Marble)
		CityProps.dome(map, Vector3.new(x, 35, 54), 7, Color3.fromRGB(150, 164, 160), GOLD)
	end
	-- The front: four half-columns, a pediment, statues and the closed doors.
	for _, x in { -13, -6, 6, 13 } do
		CityKit.column(map, "ChurchColumn", Vector3.new(x, 2, c.z), 20, 2.2, STONE, Enum.Material.Limestone)
		CityKit.decor(
			CityKit.column(
				map,
				"Statue",
				Vector3.new(x, 28, c.z + 1.4),
				4.4,
				1.3,
				STONE,
				Enum.Material.Marble
			)
		)
	end
	MapKit.box(
		map,
		"ChurchStep",
		Vector3.new(-c.x, 0, c.z - 2.4),
		Vector3.new(c.x, 1, c.z),
		STONE,
		Enum.Material.Limestone
	)
	CityKit.detail(
		map,
		"Cornice",
		Vector3.new(c.x * 2 + 1.6, 1.8, 2.4),
		CFrame.new(0, 23, c.z),
		STONE,
		Enum.Material.Limestone
	)
	CityKit.detail(
		map,
		"ChurchDoor",
		Vector3.new(7, 13, 0.4),
		CFrame.new(0, 7.5, c.z - 0.1),
		Color3.fromRGB(60, 74, 62),
		Enum.Material.Metal
	)
	local rose = CityKit.detail(
		map,
		"RoseWindow",
		Vector3.new(0.4, 6, 6),
		CFrame.new(0, 18, c.z - 0.1) * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(120, 150, 190),
		Enum.Material.Glass
	)
	rose.Shape = Enum.PartType.Cylinder
	CityKit.glow(rose, CityKit.random(501))
end

-- A carved wellhead: every campo has one.
local function wellhead(map: Instance, base: Vector3)
	CityKit.column(map, "WellStep", base, 0.6, 7, STONE, Enum.Material.Limestone)
	CityKit.column(map, "Wellhead", base + Vector3.new(0, 0.6, 0), 3, 4, STONE, Enum.Material.Marble)
	CityKit.decor(
		CityKit.column(map, "WellLid", base + Vector3.new(0, 3.6, 0), 0.3, 3.4, WOOD, Enum.Material.Metal)
	)
end

-- A café table (low cover) under a parasol.
local function parasol(map: Instance, base: Vector3, color: Color3)
	CityKit.column(map, "CafeTable", base, 2.6, 3.4, WOOD, Enum.Material.WoodPlanks)
	CityKit.decor(CityKit.column(map, "ParasolPole", base, 9, 0.3, STONE, Enum.Material.Metal))
	CityKit.decor(
		CityKit.column(
			map,
			"Parasol",
			base + Vector3.new(0, 8.6, 0),
			0.5,
			8,
			color,
			Enum.Material.SmoothPlastic
		)
	)
	CityKit.decor(
		CityKit.column(
			map,
			"ParasolTop",
			base + Vector3.new(0, 9.1, 0),
			0.6,
			4.6,
			color,
			Enum.Material.SmoothPlastic
		)
	)
end

local function campoLife(map: Instance)
	local masks =
		{ GOLD, Color3.fromRGB(170, 36, 60), Color3.fromRGB(240, 236, 226), Color3.fromRGB(70, 40, 110) }
	for i, sx in { -1, 1 } do
		local rand = CityKit.random(510 + i)
		wellhead(map, Vector3.new(sx * 20, 0, 24))
		parasol(map, Vector3.new(sx * 24, 0, 5), Color3.fromRGB(236, 220, 180))
		parasol(map, Vector3.new(sx * 17, 0, 9), Color3.fromRGB(104, 34, 32))
		parasol(map, Vector3.new(sx * 24, 0, 13), Color3.fromRGB(236, 220, 180))
		CityProps.stall(map, Vector3.new(sx * 13, 0, 36), 90 * sx, Color3.fromRGB(110, 30, 70), masks, rand)
		CityProps.stall(map, Vector3.new(sx * 25, 0, 37), 0, GOLD, masks, rand)
		for _, spot in
			{ Vector3.new(sx * 28, 0, 1.6), Vector3.new(sx * 11, 0, 17), Vector3.new(sx * 28, 0, 42) }
		do
			MapKit.lamp(map, spot, LAMP, 10, 26)
		end
		-- Festoon lights from the bell tower to the houses.
		CityProps.lanterns(
			map,
			Vector3.new(sx * 5.5, 17, 24),
			Vector3.new(sx * CAMPO_X, 15, 8),
			7,
			0.6,
			{ LAMP, Color3.fromRGB(220, 160, 90) },
			rand
		)
		CityProps.lanterns(
			map,
			Vector3.new(sx * 5.5, 17, 26),
			Vector3.new(sx * CAMPO_X, 15, 40),
			7,
			0.6,
			{ LAMP, Color3.fromRGB(220, 160, 90) },
			rand
		)
	end
	wellhead(map, Vector3.new(0, 0, -51))
end

-- Streets -----------------------------------------------------------------------------------

local function streets(map: Instance)
	for i, sx in { -1, 1 } do
		local rand = CityKit.random(520 + i)
		-- Washing over the calle and the side canals.
		for _, x in { 108, 88, 58, 38 } do
			CityProps.laundry(
				map,
				Vector3.new(sx * x, 15 + rand() * 3, CALLE[1]),
				Vector3.new(sx * (x + 2), 15 + rand() * 3, CALLE[2]),
				rand
			)
		end
		for _, z in { 8, 38, 46 } do
			CityProps.laundry(
				map,
				Vector3.new(-sx * RIO.x0, 14 + rand() * 3, z),
				Vector3.new(-sx * RIO.x1, 14 + rand() * 3, z),
				rand
			)
		end
		-- Goods left in the streets: cover without blocking them.
		for _, spot in
			{
				Vector3.new(104, 0, -64),
				Vector3.new(66, 0, -70),
				Vector3.new(26, 0, -64),
				Vector3.new(102, 0, 57),
				Vector3.new(60, 0, 63),
				Vector3.new(38, 0, 57),
				Vector3.new(104, 0, 26.5),
				Vector3.new(36, 0, 21.5),
			}
		do
			MapKit.cover(
				map,
				"Crates",
				Vector3.new(sx * spot.X, 0, spot.Z),
				Vector3.new(4, 3.4, 3),
				WOOD,
				rand(-12, 12)
			)
		end
		for _, spot in { Vector3.new(84, 0, -64), Vector3.new(44, 0, -70.5), Vector3.new(82, 0, 63) } do
			CityProps.stall(
				map,
				Vector3.new(sx * spot.X, 0, spot.Z),
				if spot.Z == -64 then 180 else 0,
				CityKit.pick(rand, VENICE.awningColors :: { Color3 }),
				{ Color3.fromRGB(200, 60, 50), Color3.fromRGB(230, 180, 70), Color3.fromRGB(110, 150, 70) },
				rand
			)
		end
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 46, 0, QUAY_S[1] + 1.8))
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 88, 0, QUAY_N[2] - 1.8))
		for _, spot in
			{
				Vector3.new(110, 0, QUAY_S[1] + 0.8),
				Vector3.new(66, 0, QUAY_S[1] + 0.8),
				Vector3.new(94, 0, QUAY_N[2] - 0.8),
				Vector3.new(46, 0, QUAY_N[2] - 0.8),
				Vector3.new(94, 0, SOUTH_STREET[1] + 0.9),
				Vector3.new(34, 0, SOUTH_STREET[1] + 0.9),
				Vector3.new(96, 0, NORTH_STREET[1] + 0.9),
				Vector3.new(50, 0, NORTH_STREET[1] + 0.9),
			}
		do
			MapKit.lamp(map, Vector3.new(sx * spot.X, 0, spot.Z), LAMP, 10, 26)
		end
	end
end

function CanalDorato.build(map: Model)
	ground(map)
	rows(map)
	market(map)
	bridge(map)
	humpbacks(map)
	boats(map)
	campanile(map)
	church(map)
	campoLife(map)
	streets(map)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 5303, {
		Color3.fromRGB(214, 142, 92),
		Color3.fromRGB(196, 106, 84),
		Color3.fromRGB(230, 184, 120),
		Color3.fromRGB(238, 214, 176),
	}, Enum.Material.Plaster, NumberRange.new(24, 38))
	CityRows.spawns(map, SPAWN_X, 0, { -86, -67, -46, 10, 40, 82 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), PAVING, Enum.Material.Cobblestone)
	MapKit.menuShot(map, 1, Vector3.new(-62, 5, -11), Vector3.new(0, 9, -18))
	MapKit.menuShot(map, 2, Vector3.new(-14, 7, 1.5), Vector3.new(2, 24, 36))
	MapKit.menuShot(map, 3, Vector3.new(-50, 15.5, -39), Vector3.new(10, 14, -4))
end

return CanalDorato
