--!strict
-- Iron Loop (docs/CITY_MAPS_DESIGN.md, map 6): downtown Chicago, United
-- States, at an overcast midday. Brick walk-ups with fire escapes, an
-- elevated railway on steel columns down the middle, a parking garage. The
-- west and east halves mirror each other across the railway. Lanes:
--   * the elevated deck and its station (long): a train stopped in the
--     middle, platforms either side, reached by one stair per team;
--   * the street under the tracks (medium), past the columns, with a
--     substation and a fare house standing in the crossings;
--   * Main Street and North Street (medium), and the alley between them
--     (close), with dumpsters and fire escapes;
--   * the parking garage (height), open on two levels and its roof.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)

local IronLoop = {}

IronLoop.id = "IronLoop"
IronLoop.displayName = "Iron Loop"
IronLoop.city = "Chicago, United States"
-- Overcast midday: flat grey light, a cool haze, low cloud.
IronLoop.lighting = {
	clockTime = 12.6,
	brightness = 1.7,
	outdoorAmbient = Color3.fromRGB(150, 154, 160),
	colorShiftTop = Color3.fromRGB(210, 214, 220),
	atmosphereDensity = 0.4,
	atmosphereHaze = 2.2,
	atmosphereColor = Color3.fromRGB(196, 202, 210),
	atmosphereDecay = Color3.fromRGB(140, 148, 160),
	grade = { brightness = 0.02, contrast = 0.12, saturation = -0.12, tint = Color3.fromRGB(236, 240, 246) },
	bloom = { intensity = 0.5, size = 22, threshold = 1.6 },
	sunRays = { intensity = 0.02, spread = 0.4 },
	ambient = Color3.fromRGB(120, 124, 130),
	exposure = 0.1,
	clouds = { cover = 0.86, density = 0.72, color = Color3.fromRGB(190, 194, 200) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local EL_X = 16 -- the elevated railway covers |x| < EL_X
local DECK_Y = 18
local MAIN = { -62, -48 } -- Main Street
local ALLEY = { -8, 4 } -- wide enough for a dumpster and a man beside it
local NORTH = { 48, 62 } -- North Street
local GARAGE = { x0 = -96, x1 = -64, z0 = MAIN[2], z1 = ALLEY[1] }
local GANGWAY = { -80, -72 } -- a passage from the alley to North Street
local STAIR = { x = 11.5, width = 6, z0 = 40 } -- the west team's stair up to the deck
local LEVEL = 10 -- garage storey height

local WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(140, 70, 52), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(120, 60, 46), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(168, 110, 80), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(196, 170, 130), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(150, 140, 130), material = Enum.Material.Limestone },
	{ color = Color3.fromRGB(96, 60, 50), material = Enum.Material.Brick },
}
-- Shop signs: what is sold, never a brand.
local SIGNS: { CityKit.SignText } = {
	{ text = "DELI", sub = "SANDWICHES" },
	{ text = "PIZZA", sub = "BY THE SLICE" },
	{ text = "HOT DOGS", sub = "OPEN LATE" },
	{ text = "BARBER", sub = "WALK-INS" },
	{ text = "LAUNDROMAT", sub = "WASH & FOLD" },
	{ text = "HARDWARE", sub = "KEYS CUT" },
	{ text = "DINER", sub = "BREAKFAST ALL DAY" },
	{ text = "PAWN", sub = "BUY · SELL" },
	{ text = "TAVERN", sub = "SINCE 1920" },
	{ text = "BOOKS", sub = "USED & RARE" },
	{ text = "CURRENCY EXCHANGE" },
	{ text = "RECORDS", sub = "VINYL" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(20, 22, 26), fg = Color3.fromRGB(240, 200, 80) },
	{ bg = Color3.fromRGB(160, 30, 30), fg = Color3.fromRGB(250, 240, 220) },
	{ bg = Color3.fromRGB(30, 60, 110), fg = Color3.fromRGB(240, 240, 240) },
	{ bg = Color3.fromRGB(240, 236, 220), fg = Color3.fromRGB(40, 40, 44) },
	{ bg = Color3.fromRGB(30, 90, 60), fg = Color3.fromRGB(250, 240, 210) },
}
local CHICAGO: CityKit.Style = {
	floorHeight = 11,
	windowWidth = 3.4,
	windowHeight = 6,
	windowSpacing = 7,
	frame = Color3.fromRGB(210, 204, 192),
	sill = Color3.fromRGB(210, 204, 192),
	band = Color3.fromRGB(190, 182, 168),
	bandFloors = 1,
	shopColors = {
		Color3.fromRGB(30, 32, 36),
		Color3.fromRGB(60, 40, 30),
		Color3.fromRGB(30, 50, 70),
		Color3.fromRGB(90, 30, 30),
	},
	openShopChance = 0.6,
	shopLightChance = 0.2,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(30, 70, 40), Color3.fromRGB(140, 30, 30), Color3.fromRGB(30, 40, 80) },
	awningChance = 0.4,
	awningDepth = 2.6,
	acChance = 0.12,
	tankColor = Color3.fromRGB(96, 70, 50),
	tankChance = 0.18,
	litChance = 0.2,
	font = Enum.Font.Oswald,
}
local BACK: CityKit.Style = table.clone(CHICAGO)
BACK.windowSpacing = 9
BACK.acChance = 0.06

local STEEL = Color3.fromRGB(60, 74, 70)
local ESCAPE = Color3.fromRGB(34, 36, 38)

-- A fire escape on the face of a building: a landing and rail at each
-- upper floor, a flight between landings and a drop ladder. Decor only.
local function fireEscape(
	map: Instance,
	x: number,
	z: number,
	out: number,
	floors: number,
	floorHeight: number
)
	for floor = 1, floors - 1 do
		local y = floor * floorHeight + 0.4
		local mid = z + out * 1.6
		CityKit.detail(
			map,
			"EscapeLanding",
			Vector3.new(8, 0.3, 3.2),
			CFrame.new(x, y, mid),
			ESCAPE,
			Enum.Material.DiamondPlate
		)
		local rail = CityKit.detail(
			map,
			"EscapeRail",
			Vector3.new(8, 3, 0.15),
			CFrame.new(x, y + 1.6, z + out * 3.2),
			ESCAPE,
			Enum.Material.Metal
		)
		rail.Transparency = 0.35
		if floor < floors - 1 then
			local rise = floorHeight
			local run = 6
			local slope = math.atan2(rise, run)
			CityKit.detail(
				map,
				"EscapeFlight",
				Vector3.new(math.sqrt(rise * rise + run * run), 0.3, 1.4),
				CFrame.new(x, y + rise / 2, mid + out * 0.6)
					* CFrame.Angles(0, 0, if floor % 2 == 1 then slope else -slope),
				ESCAPE,
				Enum.Material.DiamondPlate
			)
		end
	end
	CityKit.detail(
		map,
		"EscapeLadder",
		Vector3.new(1.4, floorHeight - 3, 0.2),
		CFrame.new(x + 3, floorHeight / 2 + 1.5, z + out * 2.9),
		ESCAPE,
		Enum.Material.Metal
	)
end

-- Fire escapes on a row's buildings that face the alley.
local function escapes(
	map: Instance,
	face: "N" | "S",
	chance: number
): (Vector2, Vector2, number, number) -> ()
	return function(min: Vector2, max: Vector2, top: number, seed: number)
		local rand = CityKit.random(seed)
		if max.X - min.X < 10 or rand() > chance then
			return
		end
		local floors = math.floor((top - 1.4) / CHICAGO.floorHeight + 0.5)
		local z = if face == "N" then max.Y else min.Y
		fireEscape(map, (min.X + max.X) / 2, z, if face == "N" then 1 else -1, floors, CHICAGO.floorHeight)
	end
end

-- Ground ------------------------------------------------------------------------

local SIDEWALK = Color3.fromRGB(150, 148, 144)
local ASPHALT = Color3.fromRGB(100, 100, 104)

local function ground(map: Instance)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		SIDEWALK,
		Enum.Material.Pavement
	)
	CityRows.ground(
		map,
		"MainStreet",
		-HALF_X,
		MAIN[1] + 3,
		HALF_X,
		MAIN[2] - 3,
		0.05,
		ASPHALT,
		Enum.Material.Asphalt
	)
	CityRows.ground(
		map,
		"NorthStreet",
		-HALF_X,
		NORTH[1] + 3,
		HALF_X,
		NORTH[2] - 3,
		0.05,
		ASPHALT,
		Enum.Material.Asphalt
	)
	CityRows.ground(
		map,
		"ElStreet",
		-EL_X + 4,
		-HALF_Z,
		EL_X - 4,
		HALF_Z,
		0.06,
		ASPHALT,
		Enum.Material.Asphalt
	)
	CityRows.ground(
		map,
		"Alley",
		-EDGE_X,
		ALLEY[1],
		EDGE_X,
		ALLEY[2],
		0.05,
		Color3.fromRGB(80, 78, 76),
		Enum.Material.Concrete
	)
	-- Lane markings.
	for _, z in { (MAIN[1] + MAIN[2]) / 2, (NORTH[1] + NORTH[2]) / 2 } do
		CityProps.dashes(
			map,
			Vector3.new(-EDGE_X, 0.12, z),
			Vector3.new(-EL_X - 2, 0.12, z),
			8,
			4,
			Color3.fromRGB(220, 190, 60)
		)
		CityProps.dashes(
			map,
			Vector3.new(EL_X + 2, 0.12, z),
			Vector3.new(EDGE_X, 0.12, z),
			8,
			4,
			Color3.fromRGB(220, 190, 60)
		)
	end
end

-- Houses ------------------------------------------------------------------------

local function rows(map: Instance)
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -EL_X,
		z0 = -HALF_Z,
		z1 = MAIN[1],
		fronts = { "N" },
		shopFaces = { "N" },
		first = true,
		last = true,
		floors = { 3, 5 },
		seed = 100,
		style = CHICAGO,
		walls = WALLS,
	})
	-- The middle block: walk-ups either side of the garage, fire escapes
	-- over the alley.
	for i, span in { { -EDGE_X, GARAGE.x0 }, { GARAGE.x1, -EL_X } } do
		CityRows.mirrored(map, {
			x0 = span[1],
			x1 = span[2],
			z0 = MAIN[2],
			z1 = ALLEY[1],
			fronts = { "S", "N" },
			shopFaces = { "S" },
			first = true,
			last = true,
			floors = { 3, 4 },
			seed = 110 + i,
			style = CHICAGO,
			walls = WALLS,
			onBlock = escapes(map, "N", 0.75),
			houses = if i == 2 then { { from = -60, to = -34 } } else nil,
		})
	end
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -EL_X,
		z0 = ALLEY[2],
		z1 = NORTH[1],
		fronts = { "S", "N" },
		shopFaces = { "N" },
		first = true,
		last = true,
		floors = { 3, 5 },
		seed = 130,
		style = CHICAGO,
		walls = WALLS,
		onBlock = escapes(map, "S", 0.75),
		houses = { { from = -106, to = -80 }, { from = -50, to = -24, cellar = "Side" } },
	}, { GANGWAY })
	local cellarZ = (ALLEY[2] + NORTH[1]) / 2
	Houses.tunnel(map, { Vector2.new(-24, cellarZ), Vector2.new(24, cellarZ) })
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -EL_X,
		z0 = NORTH[2],
		z1 = HALF_Z,
		fronts = { "S" },
		shopFaces = { "S" },
		first = true,
		last = true,
		floors = { 4, 5 },
		seed = 150,
		style = BACK,
		walls = WALLS,
	})
end

-- The parking garage --------------------------------------------------------------

local CONCRETE = Color3.fromRGB(170, 168, 162)

local function garage(map: Instance, sx: number)
	local g = GARAGE
	local function X(x: number): number
		return sx * x
	end
	local x0, x1 = math.min(X(g.x0), X(g.x1)), math.max(X(g.x0), X(g.x1))
	-- Flights in the corner by the alley: the first rises toward the
	-- railway to the first deck, the second back again to the roof.
	local run = LEVEL * MapKit.STEP_RUN
	local inner = X(g.x0 + 7) -- room at the foot of each flight to step on
	local f1 = { z = g.z1 - 4, from = inner, to = inner + sx * run }
	local f2 = { z = g.z1 - 16, from = inner, to = inner + sx * run }
	MapKit.stairs(
		map,
		"GarageStairs",
		Vector3.new(f1.from, 0, f1.z),
		Vector3.new(f1.to, LEVEL, f1.z),
		6,
		CONCRETE
	)
	MapKit.stairs(
		map,
		"GarageStairs",
		Vector3.new(f2.from, LEVEL, f2.z),
		Vector3.new(f2.to, 2 * LEVEL, f2.z),
		6,
		CONCRETE
	)
	local function hole(f: { z: number, from: number, to: number }): { min: Vector2, max: Vector2 }
		return {
			min = Vector2.new(math.min(f.from, f.to), f.z - 3),
			max = Vector2.new(math.max(f.from, f.to), f.z + 3),
		}
	end
	MapKit.slab(map, "GarageDeck", Vector2.new(x0, g.z0), Vector2.new(x1, g.z1), LEVEL, hole(f1), CONCRETE)
	MapKit.slab(
		map,
		"GarageRoof",
		Vector2.new(x0, g.z0),
		Vector2.new(x1, g.z1),
		2 * LEVEL,
		hole(f2),
		CONCRETE
	)
	-- Columns on a grid, clear of the flights.
	for x = g.x0 + 8, g.x1 - 4, 8 do
		for z = g.z0 + 4, g.z1 - 20, 12 do
			MapKit.box(
				map,
				"GarageColumn",
				Vector3.new(X(x) - 0.8, 0, z - 0.8),
				Vector3.new(X(x) + 0.8, 2 * LEVEL - 0.6, z + 0.8),
				CONCRETE,
				Enum.Material.Concrete
			)
		end
	end
	-- Waist-high walls round both upper levels (cover), open where the
	-- flights arrive.
	for _, y in { LEVEL, 2 * LEVEL } do
		MapKit.box(
			map,
			"GarageWall",
			Vector3.new(x0, y, g.z0),
			Vector3.new(x1, y + 3.2, g.z0 + 0.8),
			CONCRETE,
			Enum.Material.Concrete
		)
		MapKit.box(
			map,
			"GarageWall",
			Vector3.new(x0, y, g.z1 - 0.8),
			Vector3.new(x1, y + 3.2, g.z1),
			CONCRETE,
			Enum.Material.Concrete
		)
		CityKit.detail(
			map,
			"GarageStripe",
			Vector3.new(x1 - x0, 0.6, 0.1),
			CFrame.new((x0 + x1) / 2, y + 2.4, g.z0 - 0.06),
			Color3.fromRGB(230, 190, 40),
			Enum.Material.SmoothPlastic
		)
	end
	-- Parked cars on the decks.
	MapKit.car(map, "CarGordw", Vector3.new(X(-78), LEVEL, -38), 90)
	MapKit.car(map, "CarArti", Vector3.new(X(-70), LEVEL, -20), 180)
	MapKit.car(map, "WreckedCar", Vector3.new(X(-76), 2 * LEVEL, -36), 20 * sx)
	MapKit.car(map, "CarArti", Vector3.new(X(-78), 0, -38), -90)
	CityKit.sign(
		map,
		CFrame.lookAt(
			Vector3.new(X(-80), LEVEL + 5.5, g.z0 - 0.2),
			Vector3.new(X(-80), LEVEL + 5.5, g.z0 - 10)
		),
		Vector2.new(14, 2.4),
		{ text = "PARKING", sub = "SELF PARK · OPEN 24 HRS" },
		SIGN_COLORS[3],
		Enum.Font.Oswald,
		true
	)
end

-- The elevated railway ----------------------------------------------------------

local function deck(map: Instance)
	-- Each team's stair rises north through a hole in the deck.
	local run = DECK_Y * MapKit.STEP_RUN
	local holes: { { min: Vector2, max: Vector2 } } = {}
	for _, sx in { -1, 1 } do
		local x = sx * STAIR.x
		MapKit.stairs(
			map,
			"ElStairs",
			Vector3.new(x, 0, STAIR.z0),
			Vector3.new(x, DECK_Y, STAIR.z0 + run),
			STAIR.width,
			STEEL
		)
		table.insert(holes, {
			min = Vector2.new(x - STAIR.width / 2, STAIR.z0),
			max = Vector2.new(x + STAIR.width / 2, STAIR.z0 + run),
		})
	end
	-- The deck in three slabs, the middle one with both holes.
	local zA, zB = STAIR.z0, STAIR.z0 + run
	MapKit.slab(map, "Deck", Vector2.new(-EL_X, -HALF_Z), Vector2.new(EL_X, zA), DECK_Y, nil, STEEL)
	MapKit.slab(map, "Deck", Vector2.new(-EL_X, zA), Vector2.new(0, zB), DECK_Y, holes[1], STEEL)
	MapKit.slab(map, "Deck", Vector2.new(0, zA), Vector2.new(EL_X, zB), DECK_Y, holes[2], STEEL)
	MapKit.slab(map, "Deck", Vector2.new(-EL_X, zB), Vector2.new(EL_X, HALF_Z), DECK_Y, nil, STEEL)
	-- A real elevated track is open between its ties, so daylight reaches
	-- the street below: the deck casts no shadow.
	for _, part in map:GetChildren() do
		if part.Name == "Deck" and part:IsA("BasePart") then
			part.CastShadow = false
			part.Color = Color3.fromRGB(96, 94, 90)
			part.Material = Enum.Material.Concrete
		end
	end
	-- Plate girders along the edges and columns down to the street.
	for _, sx in { -1, 1 } do
		CityKit.detail(
			map,
			"Girder",
			Vector3.new(1, 4, 2 * HALF_Z),
			CFrame.new(sx * (EL_X - 0.5), DECK_Y - 3, 0),
			STEEL,
			Enum.Material.DiamondPlate
		)
		local rail = CityKit.detail(
			map,
			"DeckRail",
			Vector3.new(0.3, 3.4, 2 * HALF_Z),
			CFrame.new(sx * (EL_X - 0.2), DECK_Y + 1.7, 0),
			STEEL,
			Enum.Material.Metal
		)
		rail.Transparency = 0.3
		for z = -HALF_Z + 10, HALF_Z - 10, 20 do
			MapKit.box(
				map,
				"ElColumn",
				Vector3.new(sx * (EL_X - 0.5) - 0.7, 0, z - 0.7),
				Vector3.new(sx * (EL_X - 0.5) + 0.7, DECK_Y - 1, z + 0.7),
				STEEL,
				Enum.Material.Metal
			)
			CityKit.detail(
				map,
				"ElBrace",
				Vector3.new(0.4, 0.6, 8),
				CFrame.new(sx * (EL_X - 0.5), DECK_Y - 3.5, z) * CFrame.Angles(math.rad(35), 0, 0),
				STEEL,
				Enum.Material.Metal
			)
		end
		-- The track down the middle, platforms either side.
		CityKit.detail(
			map,
			"Rail",
			Vector3.new(0.3, 0.3, 2 * HALF_Z),
			CFrame.new(sx * 2.4, DECK_Y + 0.15, 0),
			Color3.fromRGB(150, 146, 140),
			Enum.Material.Metal
		)
		CityKit.detail(
			map,
			"PlatformEdge",
			Vector3.new(0.6, 0.06, 64),
			CFrame.new(sx * 4.8, DECK_Y + 0.03, 0),
			Color3.fromRGB(230, 200, 40),
			Enum.Material.SmoothPlastic
		)
	end
	for z = -HALF_Z + 2, HALF_Z - 2, 4 do
		CityKit.detail(
			map,
			"Ties",
			Vector3.new(7.4, 0.2, 1),
			CFrame.new(0, DECK_Y + 0.05, z),
			Color3.fromRGB(70, 56, 46),
			Enum.Material.Wood
		)
	end
end

-- A train stopped in the station, its cars apart so players can cross.
local function train(map: Instance)
	local silver = Color3.fromRGB(190, 192, 196)
	for _, car in { { -44, -23 }, { -20, 1 }, { 4, 25 } } do
		local z0, z1 = car[1], car[2]
		MapKit.box(
			map,
			"TrainCar",
			Vector3.new(-4, DECK_Y + 1, z0),
			Vector3.new(4, DECK_Y + 11, z1),
			silver,
			Enum.Material.Metal
		)
		for _, sx in { -1, 1 } do
			CityKit.detail(
				map,
				"TrainWindows",
				Vector3.new(0.1, 3, z1 - z0 - 3),
				CFrame.new(sx * 4.05, DECK_Y + 7, (z0 + z1) / 2),
				Color3.fromRGB(40, 46, 52),
				Enum.Material.Glass
			)
			CityKit.detail(
				map,
				"TrainStripe",
				Vector3.new(0.1, 0.8, z1 - z0),
				CFrame.new(sx * 4.05, DECK_Y + 4.4, (z0 + z1) / 2),
				Color3.fromRGB(40, 80, 160),
				Enum.Material.SmoothPlastic
			)
			for _, dz in { 0.3, 0.7 } do
				CityKit.detail(
					map,
					"TrainDoor",
					Vector3.new(0.12, 6.4, 3),
					CFrame.new(sx * 4.06, DECK_Y + 4.6, z0 + (z1 - z0) * dz),
					Color3.fromRGB(150, 152, 156),
					Enum.Material.Metal
				)
			end
		end
		CityKit.detail(
			map,
			"TrainRoof",
			Vector3.new(7, 0.6, z1 - z0 - 0.6),
			CFrame.new(0, DECK_Y + 11.3, (z0 + z1) / 2),
			Color3.fromRGB(150, 152, 156),
			Enum.Material.Metal
		)
	end
end

local function station(map: Instance)
	local green = Color3.fromRGB(46, 86, 70)
	for _, sx in { -1, 1 } do
		for z = -30, 30, 15 do
			MapKit.box(
				map,
				"CanopyPost",
				Vector3.new(sx * 13 - 0.4, DECK_Y, z - 0.4),
				Vector3.new(sx * 13 + 0.4, DECK_Y + 13, z + 0.4),
				green,
				Enum.Material.Metal
			)
		end
		MapKit.box(
			map,
			"Canopy",
			Vector3.new(sx * 15.4, DECK_Y + 13, -32),
			Vector3.new(sx * 9, DECK_Y + 13.6, 32),
			green,
			Enum.Material.Metal
		)
		CityKit.sign(
			map,
			CFrame.lookAt(Vector3.new(sx * 14.8, DECK_Y + 10.6, -10), Vector3.new(0, DECK_Y + 10.6, -10)),
			Vector2.new(9, 1.6),
			{ text = "LOOP STATION", sub = "ALL TRAINS" },
			{ bg = Color3.fromRGB(240, 240, 240), fg = Color3.fromRGB(20, 20, 24) },
			Enum.Font.Arial,
			true
		)
		MapKit.part(
			map,
			"Bench",
			Vector3.new(1.6, 1.2, 6),
			CFrame.new(sx * 14, DECK_Y + 0.65, 18),
			Color3.fromRGB(90, 66, 50),
			Enum.Material.WoodPlanks
		)
		MapKit.part(
			map,
			"Bench",
			Vector3.new(1.6, 1.2, 6),
			CFrame.new(sx * 14, DECK_Y + 0.65, -36),
			Color3.fromRGB(90, 66, 50),
			Enum.Material.WoodPlanks
		)
	end
	for _, z in { -24, 0, 24 } do
		for _, sx in { -1, 1 } do
			MapKit.lamp(map, Vector3.new(sx * 13, DECK_Y + 13.6, z), Color3.fromRGB(240, 240, 255), 0.01, 24)
		end
	end
end

-- The street under the tracks: blockers in the crossings close the long
-- views along Main Street and the alley; the stairs close North Street.
local function underEl(map: Instance)
	local brick = Color3.fromRGB(120, 66, 50)
	MapKit.box(
		map,
		"Substation",
		Vector3.new(-6, 0, MAIN[1]),
		Vector3.new(6, 11, MAIN[2]),
		brick,
		Enum.Material.Brick
	)
	CityKit.detail(
		map,
		"SubstationVent",
		Vector3.new(10, 2, 0.3),
		CFrame.new(0, 8, MAIN[1] - 0.15),
		Color3.fromRGB(60, 60, 64),
		Enum.Material.DiamondPlate
	)
	MapKit.box(
		map,
		"FareHouse",
		Vector3.new(-7, 0, ALLEY[1] - 3),
		Vector3.new(7, 10, ALLEY[2] + 3),
		Color3.fromRGB(150, 140, 120),
		Enum.Material.Limestone
	)
	CityKit.sign(
		map,
		CFrame.lookAt(Vector3.new(0, 8, ALLEY[1] - 3.15), Vector3.new(0, 8, -20)),
		Vector2.new(10, 1.6),
		{ text = "LOOP", sub = "TRAINS · UPSTAIRS" },
		{ bg = Color3.fromRGB(20, 20, 24), fg = Color3.fromRGB(240, 240, 240) },
		Enum.Font.Arial,
		true
	)
	for _, sx in { -1, 1 } do
		CityKit.sign(
			map,
			CFrame.lookAt(
				Vector3.new(sx * 7.15, 8, (ALLEY[1] + ALLEY[2]) / 2),
				Vector3.new(sx * 20, 8, (ALLEY[1] + ALLEY[2]) / 2)
			),
			Vector2.new(8, 1.6),
			{ text = "LOOP", sub = "TRAINS · UPSTAIRS" },
			{ bg = Color3.fromRGB(20, 20, 24), fg = Color3.fromRGB(240, 240, 240) },
			Enum.Font.Arial,
			true
		)
	end
	MapKit.car(map, "BoxVan", Vector3.new(-9, 0.06, -80), 0)
	MapKit.car(map, "CarGordw", Vector3.new(9, 0.06, 80), 180)
	MapKit.prop(map, "ConcreteBarrier", Vector3.new(-9, 0.06, 26), 0)
	MapKit.prop(map, "ConcreteBarrier", Vector3.new(9, 0.06, -26), 0)
end

-- Street life ----------------------------------------------------------------------

local function streets(map: Instance)
	for _, sx in { -1, 1 } do
		-- Dumpsters and crates in the alley, against the walls.
		MapKit.prop(map, "Dumpster", Vector3.new(sx * 62, 0.05, ALLEY[2] - 3.2), if sx < 0 then 180 else 0)
		MapKit.prop(map, "Dumpster", Vector3.new(sx * 28, 0.05, ALLEY[1] + 3.2), 0)
		MapKit.prop(map, "Pallet", Vector3.new(sx * 68, 0.05, ALLEY[2] - 3.8), 90)
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 58, 0.05, ALLEY[2] - 1.6),
			Vector3.new(3, 3, 2.6),
			Color3.fromRGB(120, 90, 60),
			0
		)
		CityRows.wires(
			map,
			if sx < 0 then -EDGE_X else EL_X,
			if sx < 0 then -EL_X else EDGE_X,
			ALLEY[1],
			ALLEY[2],
			0,
			if sx < 0 then 61 else 62
		)
		-- Parked cars and street lights.
		MapKit.car(map, "CarArti", Vector3.new(sx * 92, 0.05, MAIN[1] + 6), 90)
		MapKit.car(map, "CarGordw", Vector3.new(sx * 40, 0.05, NORTH[2] - 6), -90)
		MapKit.prop(map, "Cone", Vector3.new(sx * 70, 0.05, MAIN[2] - 2), 0)
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 76, 0.05, (GANGWAY[1] + GANGWAY[2]) / 2 + 30), 0)
		for _, x in { 104, 64, 28 } do
			MapKit.lamp(map, Vector3.new(sx * x, 0, MAIN[2] - 1), Color3.fromRGB(255, 214, 170), 13, 32)
			MapKit.lamp(map, Vector3.new(sx * x, 0, NORTH[1] + 1), Color3.fromRGB(255, 214, 170), 13, 32)
		end
		MapKit.lamp(map, Vector3.new(sx * 88, 0, ALLEY[2] - 0.8), Color3.fromRGB(255, 200, 140), 9, 20)
		-- A bus shelter and newspaper boxes on Main Street.
		local stop = Vector3.new(sx * 50, 0, MAIN[1] + 1.8)
		for _, dx in { -3.6, 3.6 } do
			MapKit.part(
				map,
				"ShelterPost",
				Vector3.new(0.3, 8, 0.3),
				CFrame.new(stop + Vector3.new(dx, 4, 0)),
				STEEL,
				Enum.Material.Metal
			)
		end
		CityKit.detail(
			map,
			"ShelterRoof",
			Vector3.new(8, 0.3, 3),
			CFrame.new(stop + Vector3.new(0, 8, 0.6)),
			Color3.fromRGB(120, 150, 160),
			Enum.Material.Glass
		)
	end
end

-- The skyline beyond: tall towers to the north, mid-rise elsewhere.
local function skyline(map: Instance)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 2604, {
		Color3.fromRGB(120, 124, 130),
		Color3.fromRGB(160, 150, 140),
		Color3.fromRGB(90, 96, 104),
		Color3.fromRGB(140, 80, 60),
	}, Enum.Material.Concrete, NumberRange.new(50, 80), { "N" })
	local towers = {
		{ -90, 150, 26, 210 },
		{ -40, 170, 30, 260 },
		{ 10, 160, 24, 190 },
		{ 60, 180, 34, 300 },
		{ 110, 150, 22, 170 },
	}
	for _, t in towers do
		local x, z, w, h = t[1], t[2], t[3], t[4]
		MapKit.box(
			map,
			"Tower",
			Vector3.new(x - w / 2, 0, z - w / 2),
			Vector3.new(x + w / 2, h, z + w / 2),
			Color3.fromRGB(70, 80, 92),
			Enum.Material.Glass
		)
		MapKit.box(
			map,
			"TowerCrown",
			Vector3.new(x - w / 3, h, z - w / 3),
			Vector3.new(x + w / 3, h + 14, z + w / 3),
			Color3.fromRGB(60, 66, 74),
			Enum.Material.Metal
		)
		CityKit.column(
			map,
			"TowerMast",
			Vector3.new(x, h + 14, z),
			30,
			1,
			Color3.fromRGB(200, 200, 200),
			Enum.Material.Metal
		)
	end
end

function IronLoop.build(map: Model)
	ground(map)
	rows(map)
	garage(map, 1)
	garage(map, -1)
	deck(map)
	train(map)
	station(map)
	underEl(map)
	streets(map)
	skyline(map)
	CityRows.spawns(map, SPAWN_X, 0, { -82, -55, -30, -2, 30, 55 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), SIDEWALK, Enum.Material.Pavement)
	MapKit.menuShot(map, 1, Vector3.new(-12, DECK_Y + 6, -80), Vector3.new(0, DECK_Y + 6, 0))
	MapKit.menuShot(map, 2, Vector3.new(-10, 6, -34), Vector3.new(4, 16, 20))
	MapKit.menuShot(map, 3, Vector3.new(-92, 25, -51), Vector3.new(-56, 26, -15))
end

return IronLoop
