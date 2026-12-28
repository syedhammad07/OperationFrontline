--!strict
-- Girni Lane (docs/CITY_MAPS_DESIGN.md, map 4): an old mill district of
-- Mumbai, India, at midday under monsoon haze. Faded pastel chawls with
-- galleries round their courtyards, market streets of handcarts and stalls,
-- and a suburban railway through the middle. The two halves are the same
-- quarter turned half round, so neither team has the better side. Lanes:
--   * the railway (long, north to south): an island platform between two
--     stopped local trains, 140 studs from end to end, never pointing at a
--     spawn; a footbridge 18 studs up crosses it, with stairs down to the
--     platform;
--   * the market street (medium) from each yard to a level crossing;
--   * the chawl (close): a three-storey block whose galleries face its
--     courtyard, two flights up, gates from the lane and the station side;
--     a narrow gali behind the market.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)
local Vehicles = require(script.Parent.Vehicles)

local GirniLane = {}

GirniLane.id = "GirniLane"
GirniLane.displayName = "Girni Lane"
GirniLane.city = "Mumbai, India"
-- Midday in the monsoon: a bright white sky, thick humid haze, wet ground.
GirniLane.lighting = {
	clockTime = 13.2,
	brightness = 1.7,
	outdoorAmbient = Color3.fromRGB(150, 156, 150),
	colorShiftTop = Color3.fromRGB(236, 240, 236),
	atmosphereDensity = 0.42,
	atmosphereHaze = 2.6,
	atmosphereColor = Color3.fromRGB(206, 214, 206),
	atmosphereDecay = Color3.fromRGB(150, 162, 150),
	grade = { brightness = 0, contrast = 0.06, saturation = 0.04, tint = Color3.fromRGB(240, 248, 242) },
	bloom = { intensity = 0.3, size = 24, threshold = 2.2 },
	ambient = Color3.fromRGB(116, 122, 118),
	clouds = { cover = 0.9, density = 0.75, color = Color3.fromRGB(220, 224, 222) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local FENCE_X = 18 -- the railway: |x| < FENCE_X
local PLATFORM_X = 7 -- the island platform: |x| < PLATFORM_X
local PLATFORM_Y = 3
local PLATFORM_Z = 70
local TRACK_X = 12 -- each track's centre line, at -TRACK_X and TRACK_X
local BRIDGE_Y = 18 -- the footbridge deck's top, over |z| < 4
local BRIDGE_X = 22
local FORECOURT_X = 48 -- the station forecourt: FENCE_X < |x| < FORECOURT_X
-- In the west half's own coordinates (the east half turns them round):
local GALI = { -80, -72 }
local MARKET = { -42, -30 }
local CHAWL_LANE = { -2, 6 }
local CHAWL = { x0 = -108, x1 = -48, z0 = 6, z1 = 62 }
local BACK_LANE = { 62, 70 }
local WING = 8 -- depth of the chawl's room wings
local GALLERY = 6 -- width of its galleries (bots need 6)
local STOREY = 10

local WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(190, 210, 214), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(226, 196, 190), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(226, 218, 184), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(184, 204, 176), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(206, 200, 196), material = Enum.Material.Concrete },
	{ color = Color3.fromRGB(170, 160, 150), material = Enum.Material.Concrete },
	{ color = Color3.fromRGB(150, 74, 60), material = Enum.Material.Brick },
}
-- Marathi with English beneath: what is sold, never a brand.
local SIGNS: { CityKit.SignText } = {
	{ text = "चहा", sub = "TEA" },
	{ text = "वडा पाव", sub = "VADA PAV" },
	{ text = "किराणा", sub = "GROCERY" },
	{ text = "मोबाईल", sub = "MOBILE REPAIR" },
	{ text = "कपडे", sub = "CLOTHES" },
	{ text = "औषधे", sub = "MEDICAL" },
	{ text = "भाजी", sub = "VEGETABLES" },
	{ text = "फुले", sub = "FLOWERS" },
	{ text = "सलून", sub = "SALOON" },
	{ text = "भांडी", sub = "UTENSILS" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(250, 210, 40), fg = Color3.fromRGB(180, 20, 20) },
	{ bg = Color3.fromRGB(200, 30, 30), fg = Color3.fromRGB(255, 250, 230) },
	{ bg = Color3.fromRGB(30, 90, 170), fg = Color3.fromRGB(255, 255, 255) },
	{ bg = Color3.fromRGB(255, 255, 255), fg = Color3.fromRGB(20, 110, 60) },
	{ bg = Color3.fromRGB(240, 120, 30), fg = Color3.fromRGB(255, 255, 255) },
}
local MUMBAI: CityKit.Style = {
	floorHeight = STOREY,
	windowWidth = 3,
	windowHeight = 4,
	windowSpacing = 5.5,
	frame = Color3.fromRGB(214, 214, 206),
	bars = Color3.fromRGB(46, 50, 54),
	barsChance = 0.6,
	shutters = { Color3.fromRGB(60, 110, 140), Color3.fromRGB(90, 130, 90) },
	shutterChance = 0.15,
	balcony = "Rail",
	balconyColor = Color3.fromRGB(70, 80, 84),
	balconyChance = 0.18,
	band = Color3.fromRGB(176, 172, 164),
	bandFloors = 1,
	shopColors = {
		Color3.fromRGB(110, 120, 126),
		Color3.fromRGB(70, 110, 150),
		Color3.fromRGB(150, 70, 60),
		Color3.fromRGB(80, 120, 90),
	},
	openShopChance = 0.6,
	shopLightChance = 0.08,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = {
		Color3.fromRGB(40, 100, 180),
		Color3.fromRGB(240, 120, 30),
		Color3.fromRGB(200, 40, 40),
		Color3.fromRGB(60, 140, 90),
	},
	awningChance = 0.55,
	awningDepth = 2.6,
	acChance = 0.3,
	tankColor = Color3.fromRGB(30, 30, 32),
	tankChance = 0.5,
	litChance = 0.4,
	font = Enum.Font.GothamBlack,
}
local BACK: CityKit.Style = table.clone(MUMBAI)
BACK.windowSpacing = 7
BACK.balconyChance = 0.06
BACK.acChance = 0.12

-- The west half is built in its own coordinates; the east half is the same
-- turned half round about the centre: (x, z) becomes (-x, -z).
type Half = { sx: number }

local TURN: { [CityKit.Face]: CityKit.Face } = { N = "S", S = "N", E = "W", W = "E" }

local function at(h: Half, x: number, y: number, z: number): Vector3
	return Vector3.new(h.sx * x, y, h.sx * z)
end

local function faces(h: Half, list: { CityKit.Face }): { CityKit.Face }
	if h.sx > 0 then
		return list
	end
	local turned: { CityKit.Face } = {}
	for _, face in list do
		table.insert(turned, TURN[face])
	end
	return turned
end

local function box(
	h: Half,
	map: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	color: Color3?,
	material: Enum.Material?
): Part
	return MapKit.box(map, name, at(h, a.X, a.Y, a.Z), at(h, b.X, b.Y, b.Z), color, material)
end

local function ground(
	h: Half,
	map: Instance,
	name: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	y: number,
	color: Color3,
	material: Enum.Material
)
	box(h, map, name, Vector3.new(x0, y - 0.6, z0), Vector3.new(x1, y, z1), color, material)
end

type RowArgs = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	axis: ("X" | "Z")?,
	fronts: { CityKit.Face },
	shopFaces: { CityKit.Face }?,
	first: boolean?,
	last: boolean?,
	floors: CityRows.Range,
	seed: number,
	style: CityKit.Style?,
	cuts: { CityRows.Range }?,
	houses: { CityRows.OpenHouse }?,
}

-- A row given in the half's own coordinates.
local function row(h: Half, map: Instance, args: RowArgs)
	local cuts = args.cuts or {}
	local first, last = args.first, args.last
	local x0, x1, z0, z1 = args.x0, args.x1, args.z0, args.z1
	if h.sx < 0 then
		x0, x1, z0, z1 = -args.x1, -args.x0, -args.z1, -args.z0
		first, last = args.last, args.first
		local turned: { CityRows.Range } = {}
		for _, cut in cuts do
			table.insert(turned, { -cut[2], -cut[1] })
		end
		cuts = turned
	end
	CityRows.cutRow(map, {
		x0 = x0,
		x1 = x1,
		z0 = z0,
		z1 = z1,
		axis = args.axis,
		fronts = faces(h, args.fronts),
		shopFaces = if args.shopFaces then faces(h, args.shopFaces) else nil,
		first = first,
		last = last,
		floors = args.floors,
		seed = args.seed + (if h.sx < 0 then 5000 else 0),
		style = args.style or MUMBAI,
		walls = WALLS,
		houses = if h.sx < 0 then CityRows.mirrorHouses(args.houses) else args.houses,
		turned = h.sx < 0,
	}, cuts)
end

-- Streets -----------------------------------------------------------------------

local WET = Color3.fromRGB(96, 98, 100)

local function streets(h: Half, map: Instance)
	ground(h, map, "Market", -HALF_X, MARKET[1], -FENCE_X, MARKET[2], 0.06, WET, Enum.Material.Asphalt)
	ground(
		h,
		map,
		"Gali",
		-EDGE_X,
		GALI[1],
		-FORECOURT_X,
		GALI[2],
		0.06,
		Color3.fromRGB(120, 116, 110),
		Enum.Material.Concrete
	)
	ground(
		h,
		map,
		"ChawlLane",
		-EDGE_X,
		CHAWL_LANE[1],
		-FORECOURT_X,
		CHAWL_LANE[2],
		0.06,
		Color3.fromRGB(120, 116, 110),
		Enum.Material.Concrete
	)
	ground(
		h,
		map,
		"Forecourt",
		-FORECOURT_X,
		-30,
		-FENCE_X,
		HALF_Z,
		0.06,
		Color3.fromRGB(140, 136, 128),
		Enum.Material.Pavement
	)
	-- Puddles from the last shower.
	local rand = CityKit.random(if h.sx > 0 then 11 else 12)
	for _ = 1, 7 do
		local x = -EDGE_X + rand() * (EDGE_X - FENCE_X - 6)
		local z = MARKET[1] + 2 + rand() * 8
		local puddle = CityKit.detail(
			map,
			"Puddle",
			Vector3.new(4 + rand() * 4, 0.05, 2 + rand() * 3),
			CFrame.new(at(h, x, 0.1, z)),
			Color3.fromRGB(70, 80, 88),
			Enum.Material.Glass
		)
		puddle.Reflectance = 0.3
	end
end

-- A wooden handcart: a solid bed on two wheels, loaded.
local function handcart(h: Half, map: Instance, x: number, z: number, yaw: number, load: Color3)
	local base = at(h, x, 0.06, z)
	local frame = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw + (if h.sx < 0 then 180 else 0)), 0)
	MapKit.part(
		map,
		"Handcart",
		Vector3.new(4, 0.6, 8),
		frame * CFrame.new(0, 2.6, 0),
		MapKit.WOOD,
		Enum.Material.WoodPlanks
	)
	MapKit.part(
		map,
		"CartLoad",
		Vector3.new(3.6, 1.4, 6),
		frame * CFrame.new(0, 3.6, 0.4),
		load,
		Enum.Material.Leather
	)
	for _, side in { -1, 1 } do
		local wheel = CityKit.detail(
			map,
			"CartWheel",
			Vector3.new(0.4, 3, 3),
			frame * CFrame.new(side * 2.2, 1.5, 0),
			Color3.fromRGB(70, 50, 36),
			Enum.Material.Wood
		)
		wheel.Shape = Enum.PartType.Cylinder
	end
	CityKit.detail(
		map,
		"CartHandle",
		Vector3.new(3, 0.3, 4),
		frame * CFrame.new(0, 2.6, -6),
		MapKit.WOOD,
		Enum.Material.Wood
	)
end

local function marketLife(h: Half, map: Instance)
	local rand = CityKit.random(if h.sx > 0 then 21 else 22)
	local produce = {
		Color3.fromRGB(230, 120, 40),
		Color3.fromRGB(110, 160, 60),
		Color3.fromRGB(200, 40, 40),
		Color3.fromRGB(240, 210, 60),
	}
	handcart(h, map, -98, MARKET[1] + 3, 80, CityKit.pick(rand, produce))
	handcart(h, map, -64, MARKET[2] - 3, -100, CityKit.pick(rand, produce))
	handcart(h, map, -34, MARKET[1] + 4, 90, CityKit.pick(rand, produce))
	CityProps.stall(
		map,
		at(h, -80, 0.06, MARKET[2] - 2),
		if h.sx > 0 then 180 else 0,
		Color3.fromRGB(40, 100, 180),
		produce,
		rand
	)
	CityProps.stall(
		map,
		at(h, -50, 0.06, MARKET[1] + 2),
		if h.sx > 0 then 0 else 180,
		Color3.fromRGB(240, 120, 30),
		produce,
		rand
	)
	CityRows.wires(
		map,
		if h.sx > 0 then -EDGE_X else FENCE_X,
		if h.sx > 0 then -FENCE_X else EDGE_X,
		math.min(h.sx * MARKET[1], h.sx * MARKET[2]),
		math.max(h.sx * MARKET[1], h.sx * MARKET[2]),
		0,
		if h.sx > 0 then 31 else 32
	)
	CityRows.wires(
		map,
		if h.sx > 0 then -EDGE_X else FORECOURT_X,
		if h.sx > 0 then -FORECOURT_X else EDGE_X,
		math.min(h.sx * GALI[1], h.sx * GALI[2]),
		math.max(h.sx * GALI[1], h.sx * GALI[2]),
		0,
		if h.sx > 0 then 33 else 34
	)
	for _, x in { -100, -60 } do
		MapKit.lamp(map, at(h, x, 0.06, MARKET[2] - 0.8), Color3.fromRGB(255, 214, 160), 11, 28)
	end
	MapKit.lamp(map, at(h, -90, 0.06, GALI[2] - 0.8), Color3.fromRGB(255, 214, 160), 9, 22)
end

-- Houses ------------------------------------------------------------------------

local function rows(h: Half, map: Instance)
	row(h, map, {
		x0 = -EDGE_X,
		x1 = -FORECOURT_X,
		z0 = -HALF_Z,
		z1 = GALI[1],
		fronts = { "N" },
		floors = { 3, 4 },
		seed = 100,
		style = BACK,
		last = true,
	})
	row(h, map, {
		x0 = -EDGE_X,
		x1 = -FORECOURT_X,
		z0 = GALI[2],
		z1 = MARKET[1],
		fronts = { "S", "N" },
		shopFaces = { "N" },
		floors = { 3, 4 },
		seed = 110,
		houses = { { from = -112, to = -86, solidFloors = 1 }, { from = -78, to = -52, cellar = "Side" } },
		last = true,
	})
	row(h, map, {
		x0 = -FORECOURT_X,
		x1 = -24,
		z0 = -HALF_Z,
		z1 = MARKET[1],
		fronts = { "N", "E" },
		shopFaces = { "N" },
		floors = { 2, 3 },
		seed = 120,
		first = true,
	})
	row(h, map, {
		x0 = -EDGE_X,
		x1 = -FORECOURT_X,
		z0 = MARKET[2],
		z1 = CHAWL_LANE[1],
		fronts = { "S", "N" },
		shopFaces = { "S" },
		floors = { 3, 4 },
		seed = 130,
		houses = { { from = -96, to = -70 } },
		last = true,
	})
	row(h, map, {
		x0 = -EDGE_X,
		x1 = -FORECOURT_X,
		z0 = BACK_LANE[2],
		z1 = HALF_Z,
		fronts = { "S" },
		floors = { 3, 4 },
		seed = 140,
		style = BACK,
		last = true,
	})
	-- The booking office along the forecourt's north end.
	row(h, map, {
		x0 = -FORECOURT_X,
		x1 = -26,
		z0 = 40,
		z1 = HALF_Z,
		axis = "Z",
		fronts = { "E", "S" },
		shopFaces = { "E" },
		floors = { 1, 2 },
		seed = 150,
	})
end

-- The chawl: room wings round a courtyard, galleries on the courtyard side
-- of both upper floors, a stair up to each.
local function chawl(h: Half, map: Instance)
	local c = CHAWL
	local inner = { x0 = c.x0 + WING, x1 = c.x1 - WING, z0 = c.z0 + WING, z1 = c.z1 - WING }
	local southGate = { -80, -72 }
	local eastGate = { 30, 38 }
	row(h, map, {
		x0 = c.x0,
		x1 = c.x1,
		z0 = c.z0,
		z1 = inner.z0,
		fronts = { "S", "N" },
		shopFaces = { "S" },
		floors = { 3, 3 },
		seed = 200,
		cuts = { southGate },
		first = true,
		last = true,
	})
	row(h, map, {
		x0 = c.x0,
		x1 = c.x1,
		z0 = inner.z1,
		z1 = c.z1,
		fronts = { "S", "N" },
		floors = { 3, 3 },
		seed = 210,
		first = true,
		last = true,
	})
	row(h, map, {
		x0 = c.x0,
		x1 = inner.x0,
		z0 = inner.z0,
		z1 = inner.z1,
		axis = "Z",
		fronts = { "W", "E" },
		floors = { 3, 3 },
		seed = 220,
	})
	row(h, map, {
		x0 = inner.x1,
		x1 = c.x1,
		z0 = inner.z0,
		z1 = inner.z1,
		axis = "Z",
		fronts = { "W", "E" },
		floors = { 3, 3 },
		seed = 230,
		cuts = { eastGate },
	})
	-- Galleries round the courtyard on both upper floors, railings on their
	-- inner edge (bodies stop, bullets pass).
	local court =
		{ x0 = inner.x0 + GALLERY, x1 = inner.x1 - GALLERY, z0 = inner.z0 + GALLERY, z1 = inner.z1 - GALLERY }
	local railing = Color3.fromRGB(70, 90, 96)
	for level = 1, 2 do
		local y = level * STOREY
		local strips = {
			{ inner.x0, inner.z0, inner.x1, court.z0 },
			{ inner.x0, court.z1, inner.x1, inner.z1 },
			{ inner.x0, court.z0, court.x0, court.z1 },
			{ court.x1, court.z0, inner.x1, court.z1 },
		}
		for _, s in strips do
			box(
				h,
				map,
				"Gallery",
				Vector3.new(s[1], y - 0.8, s[2]),
				Vector3.new(s[3], y, s[4]),
				Color3.fromRGB(170, 166, 158),
				Enum.Material.Concrete
			)
		end
		-- Gaps where the flights arrive head-on: the west flight at the
		-- first gallery's south side, the east flight at the second
		-- gallery's north side.
		local southGap: { CityRows.Range } = if level == 1 then { { court.x0 + 2, court.x0 + 6 } } else {}
		local northGap: { CityRows.Range } = if level == 2 then { { court.x1 - 6, court.x1 - 2 } } else {}
		local function rail(a: Vector3, b: Vector3)
			local wa, wb = at(h, a.X, a.Y, a.Z), at(h, b.X, b.Y, b.Z)
			local length = (wb - wa).Magnitude
			if length < 0.1 then
				return
			end
			local mid = (wa + wb) / 2 + Vector3.new(0, 1.6, 0)
			local part = MapKit.part(
				map,
				"Railing",
				Vector3.new(0.3, 3.2, length),
				CFrame.lookAt(mid, wb + Vector3.new(0, 1.6, 0)),
				railing,
				Enum.Material.Metal
			)
			part.CanQuery = false
			part.Transparency = 0.2
		end
		for _, piece in CityRows.without(court.x0, court.x1, southGap) do
			rail(Vector3.new(piece[1], y, court.z0), Vector3.new(piece[2], y, court.z0))
		end
		for _, piece in CityRows.without(court.x0, court.x1, northGap) do
			rail(Vector3.new(piece[1], y, court.z1), Vector3.new(piece[2], y, court.z1))
		end
		rail(Vector3.new(court.x0, y, court.z0), Vector3.new(court.x0, y, court.z1))
		rail(Vector3.new(court.x1, y, court.z0), Vector3.new(court.x1, y, court.z1))
		-- Columns under the galleries at the courtyard corners.
		for _, corner in
			{ { court.x0, court.z0 }, { court.x1, court.z0 }, { court.x0, court.z1 }, { court.x1, court.z1 } }
		do
			box(
				h,
				map,
				"GalleryPost",
				Vector3.new(corner[1] - 0.4, y - STOREY, corner[2] - 0.4),
				Vector3.new(corner[1] + 0.4, y - 0.8, corner[2] + 0.4),
				Color3.fromRGB(170, 166, 158),
				Enum.Material.Concrete
			)
		end
	end
	-- Two flights in the courtyard, each climbing straight onto its
	-- gallery: south onto the first, north onto the second.
	local run1 = STOREY * MapKit.STEP_RUN
	local run2 = 2 * STOREY * MapKit.STEP_RUN
	local wx = court.x0 + 4
	MapKit.stairs(
		map,
		"Stairs",
		at(h, wx, 0, court.z0 + run1),
		at(h, wx, STOREY, court.z0),
		4,
		Color3.fromRGB(150, 146, 138)
	)
	local ex = court.x1 - 4
	MapKit.stairs(
		map,
		"Stairs",
		at(h, ex, 0, court.z1 - run2),
		at(h, ex, 2 * STOREY, court.z1),
		4,
		Color3.fromRGB(150, 146, 138)
	)
	-- Laundry across the courtyard and a tulsi planter and bench below.
	local rand = CityKit.random(if h.sx > 0 then 41 else 42)
	for i = 1, 3 do
		local z = court.z0 + 6 + i * 6
		CityProps.laundry(
			map,
			at(h, court.x0 + 0.5, STOREY + 6, z),
			at(h, court.x1 - 0.5, STOREY + 6.5, z + 1),
			rand
		)
		CityProps.laundry(
			map,
			at(h, court.x0 + 0.5, 2 * STOREY + 6, z + 3),
			at(h, court.x1 - 0.5, 2 * STOREY + 6.5, z + 2),
			rand
		)
	end
	local cx, cz = (court.x0 + court.x1) / 2, (court.z0 + court.z1) / 2
	box(
		h,
		map,
		"Planter",
		Vector3.new(cx - 2, 0, cz - 2),
		Vector3.new(cx + 2, 3, cz + 2),
		Color3.fromRGB(200, 120, 80),
		Enum.Material.Brick
	)
	CityProps.tree(map, at(h, cx, 3, cz), 4, 4, rand, Color3.fromRGB(60, 120, 50))
	box(
		h,
		map,
		"Bench",
		Vector3.new(cx + 6, 0, cz - 4),
		Vector3.new(cx + 8, 1.6, cz + 4),
		Color3.fromRGB(110, 84, 60),
		Enum.Material.WoodPlanks
	)
	MapKit.lamp(map, at(h, court.x0 + 1, 0, court.z1 - 1), Color3.fromRGB(240, 246, 255), 8, 22)
	-- A tin shed in the back lane.
	box(
		h,
		map,
		"Shed",
		Vector3.new(-104, 0, BACK_LANE[1] + 0.5),
		Vector3.new(-96, 7, BACK_LANE[2] - 0.5),
		Color3.fromRGB(120, 124, 128),
		Enum.Material.CorrodedMetal
	)
end

-- The station side of each half: footbridge stairs, autos and a tea stall.
local function forecourt(h: Half, map: Instance)
	local rand = CityKit.random(if h.sx > 0 then 61 else 62)
	local stairRun = BRIDGE_Y * MapKit.STEP_RUN
	MapKit.stairs(
		map,
		"BridgeStairs",
		at(h, -BRIDGE_X - stairRun, 0, 0),
		at(h, -BRIDGE_X, BRIDGE_Y, 0),
		8,
		Color3.fromRGB(150, 146, 138)
	)
	CityProps.rickshaw(map, at(h, -40, 0.06, -20), if h.sx > 0 then 90 else -90, Color3.fromRGB(30, 30, 30))
	CityProps.rickshaw(map, at(h, -40, 0.06, -12), if h.sx > 0 then 90 else -90, Color3.fromRGB(30, 30, 30))
	CityProps.rickshaw(map, at(h, -36, 0.06, 24), if h.sx > 0 then -90 else 90, Color3.fromRGB(30, 30, 30))
	Vehicles.car(map, at(h, -30, 0.06, 26), if h.sx > 0 then 0 else 180)
	CityProps.stall(
		map,
		at(h, -44, 0.06, 14),
		if h.sx > 0 then 90 else -90,
		Color3.fromRGB(200, 40, 40),
		{ Color3.fromRGB(240, 220, 180), Color3.fromRGB(220, 140, 60) },
		rand
	)
	CityProps.tree(map, at(h, -44, 0.06, -26), 14, 12, rand, Color3.fromRGB(56, 110, 48))
	MapKit.lamp(map, at(h, -26, 0.06, -26), Color3.fromRGB(255, 214, 160), 11, 28)
	MapKit.lamp(map, at(h, -26, 0.06, 20), Color3.fromRGB(255, 214, 160), 11, 28)
	CityKit.sign(
		map,
		CFrame.lookAt(at(h, -26.2, 12, 60), at(h, -10, 12, 60)),
		Vector2.new(14, 3),
		{ text = "गिरणी लेन", sub = "GIRNI LANE STATION" },
		SIGN_COLORS[1],
		Enum.Font.GothamBlack,
		true
	)
end

-- The railway ---------------------------------------------------------------------

-- A stopped local train: three coaches, gaps between them to slip through.
local function train(map: Instance, x: number, coaches: { CityRows.Range })
	local maroon = Color3.fromRGB(120, 30, 40)
	local cream = Color3.fromRGB(230, 214, 170)
	for _, coach in coaches do
		local z0, z1 = coach[1], coach[2]
		MapKit.box(
			map,
			"Coach",
			Vector3.new(x - 3.6, 1.4, z0),
			Vector3.new(x + 3.6, 6.4, z1),
			maroon,
			Enum.Material.Metal
		)
		MapKit.box(
			map,
			"Coach",
			Vector3.new(x - 3.6, 6.4, z0),
			Vector3.new(x + 3.6, 11.4, z1),
			cream,
			Enum.Material.Metal
		)
		MapKit.box(
			map,
			"CoachRoof",
			Vector3.new(x - 3.2, 11.4, z0 + 0.2),
			Vector3.new(x + 3.2, 12.4, z1 - 0.2),
			Color3.fromRGB(150, 150, 146),
			Enum.Material.Metal
		)
		for _, side in { -1, 1 } do
			CityKit.detail(
				map,
				"CoachWindows",
				Vector3.new(0.1, 2.2, z1 - z0 - 3),
				CFrame.new(x + side * 3.65, 8.4, (z0 + z1) / 2),
				Color3.fromRGB(40, 44, 48),
				Enum.Material.Glass
			)
			for _, dz in { 0.25, 0.75 } do
				CityKit.detail(
					map,
					"CoachDoor",
					Vector3.new(0.12, 8, 3.4),
					CFrame.new(x + side * 3.66, 6, z0 + (z1 - z0) * dz),
					Color3.fromRGB(60, 56, 54),
					Enum.Material.Metal
				)
			end
		end
		for _, dz in { 4, z1 - z0 - 4 } do
			CityKit.detail(
				map,
				"Bogie",
				Vector3.new(5, 1.4, 4),
				CFrame.new(x, 0.9, z0 + dz),
				Color3.fromRGB(40, 40, 42),
				Enum.Material.Metal
			)
		end
	end
end

local function railway(map: Instance)
	local ballast = Color3.fromRGB(96, 90, 84)
	MapKit.box(
		map,
		"Ballast",
		Vector3.new(-FENCE_X, -0.6, -HALF_Z),
		Vector3.new(FENCE_X, 0.2, HALF_Z),
		ballast,
		Enum.Material.Pebble
	)
	for _, tx in { -TRACK_X, TRACK_X } do
		for _, dx in { -2.4, 2.4 } do
			CityKit.detail(
				map,
				"Rail",
				Vector3.new(0.4, 0.4, 2 * HALF_Z),
				CFrame.new(tx + dx, 0.4, 0),
				Color3.fromRGB(120, 110, 100),
				Enum.Material.Metal
			)
		end
		CityProps.dashes(
			map,
			Vector3.new(tx, 0.22, -HALF_Z + 2),
			Vector3.new(tx, 0.22, HALF_Z - 2),
			3,
			1,
			Color3.fromRGB(80, 66, 54)
		)
	end
	-- The island platform with ramps at both ends and a canopy away from
	-- the footbridge.
	MapKit.box(
		map,
		"Platform",
		Vector3.new(-PLATFORM_X, 0, -PLATFORM_Z),
		Vector3.new(PLATFORM_X, PLATFORM_Y, PLATFORM_Z),
		Color3.fromRGB(170, 160, 146),
		Enum.Material.Concrete
	)
	for _, edge in { -1, 1 } do
		CityKit.detail(
			map,
			"PlatformEdge",
			Vector3.new(0.8, 0.1, 2 * PLATFORM_Z),
			CFrame.new(edge * (PLATFORM_X - 0.4), PLATFORM_Y + 0.05, 0),
			Color3.fromRGB(240, 210, 50),
			Enum.Material.SmoothPlastic
		)
		local zEnd = edge * PLATFORM_Z
		MapKit.stairs(
			map,
			"PlatformSteps",
			Vector3.new(0, 0, zEnd + edge * PLATFORM_Y * MapKit.STEP_RUN),
			Vector3.new(0, PLATFORM_Y, zEnd),
			2 * PLATFORM_X,
			Color3.fromRGB(170, 160, 146)
		)
	end
	for _, span in { { -PLATFORM_Z + 4, -26 }, { 26, PLATFORM_Z - 4 } } do
		MapKit.box(
			map,
			"Canopy",
			Vector3.new(-PLATFORM_X - 1, 14, span[1]),
			Vector3.new(PLATFORM_X + 1, 14.6, span[2]),
			Color3.fromRGB(110, 120, 124),
			Enum.Material.CorrodedMetal
		)
		for z = span[1] + 2, span[2] - 2, 12 do
			MapKit.box(
				map,
				"CanopyPost",
				Vector3.new(-0.4, PLATFORM_Y, z - 0.4),
				Vector3.new(0.4, 14, z + 0.4),
				Color3.fromRGB(70, 90, 96),
				Enum.Material.Metal
			)
		end
		for z = span[1] + 8, span[2] - 4, 18 do
			local light = MapKit.lamp(map, Vector3.new(0, 13.2, z), Color3.fromRGB(240, 246, 255), 0.01, 26)
			light.Size = Vector3.new(4, 0.4, 0.8)
		end
	end
	-- Benches and a tea counter on the platform.
	for _, z in { -50, -36, 40, 54 } do
		MapKit.part(
			map,
			"Bench",
			Vector3.new(1.6, 1.4, 6),
			CFrame.new(0, PLATFORM_Y + 0.7, z),
			Color3.fromRGB(70, 110, 140),
			Enum.Material.Metal
		)
	end
	MapKit.box(
		map,
		"TeaCounter",
		Vector3.new(-2.4, PLATFORM_Y, 30),
		Vector3.new(2.4, PLATFORM_Y + 4, 36),
		Color3.fromRGB(150, 110, 70),
		Enum.Material.WoodPlanks
	)
	-- Two stopped trains with gaps between their coaches.
	train(map, -TRACK_X, { { -66, -36 }, { -31, -1 }, { 4, 34 } })
	train(map, TRACK_X, { { -34, -4 }, { 1, 31 }, { 36, 66 } })
	-- Fences along both sides, open at the level crossings and the forecourts.
	for _, side in { -1, 1 } do
		local gaps: { CityRows.Range } = if side < 0
			then { { MARKET[1], MARKET[2] }, { -30, 30 } }
			else { { -MARKET[2], -MARKET[1] }, { -30, 30 } }
		for _, piece in CityRows.without(-HALF_Z, HALF_Z, gaps) do
			local fence = MapKit.box(
				map,
				"Fence",
				Vector3.new(side * FENCE_X - 0.15, 0, piece[1]),
				Vector3.new(side * FENCE_X + 0.15, 5, piece[2]),
				Color3.fromRGB(80, 90, 92),
				Enum.Material.DiamondPlate
			)
			fence.Transparency = 0.45
			fence.CanQuery = false
		end
	end
	-- The footbridge: a covered deck over both tracks, stairs down to each
	-- forecourt and to the platform.
	MapKit.box(
		map,
		"BridgeDeck",
		Vector3.new(-BRIDGE_X, BRIDGE_Y - 1, -4),
		Vector3.new(BRIDGE_X, BRIDGE_Y, 4),
		Color3.fromRGB(150, 146, 138),
		Enum.Material.Concrete
	)
	for _, side in { -1, 1 } do
		-- Side walls, open where the platform stairs leave the deck.
		for _, piece in { { -BRIDGE_X, -3 }, { 3, BRIDGE_X } } do
			MapKit.box(
				map,
				"BridgeWall",
				Vector3.new(piece[1], BRIDGE_Y, side * 4 - 0.3),
				Vector3.new(piece[2], BRIDGE_Y + 3.4, side * 4 + 0.3),
				Color3.fromRGB(170, 176, 170),
				Enum.Material.Concrete
			)
		end
		MapKit.box(
			map,
			"BridgePier",
			Vector3.new(side * FENCE_X - 0.6, 0, -3.6),
			Vector3.new(side * FENCE_X + 0.6, BRIDGE_Y - 1, -2.4),
			Color3.fromRGB(150, 146, 138),
			Enum.Material.Concrete
		)
		MapKit.box(
			map,
			"BridgePier",
			Vector3.new(side * FENCE_X - 0.6, 0, 2.4),
			Vector3.new(side * FENCE_X + 0.6, BRIDGE_Y - 1, 3.6),
			Color3.fromRGB(150, 146, 138),
			Enum.Material.Concrete
		)
		local platformRun = (BRIDGE_Y - PLATFORM_Y) * MapKit.STEP_RUN
		MapKit.stairs(
			map,
			"BridgeStairs",
			Vector3.new(0, PLATFORM_Y, side * (4 + platformRun)),
			Vector3.new(0, BRIDGE_Y, side * 4),
			6,
			Color3.fromRGB(150, 146, 138)
		)
	end
	MapKit.box(
		map,
		"BridgeRoof",
		Vector3.new(-BRIDGE_X, BRIDGE_Y + 9, -5),
		Vector3.new(BRIDGE_X, BRIDGE_Y + 9.5, 5),
		Color3.fromRGB(110, 120, 124),
		Enum.Material.CorrodedMetal
	)
	for _, x in { -BRIDGE_X + 1, 0, BRIDGE_X - 1 } do
		for _, z in { -4.6, 4.6 } do
			CityKit.detail(
				map,
				"RoofPost",
				Vector3.new(0.4, 9, 0.4),
				CFrame.new(x, BRIDGE_Y + 4.5, z),
				Color3.fromRGB(70, 90, 96),
				Enum.Material.Metal
			)
		end
	end
	-- Overhead line masts.
	for z = -90, 90, 30 do
		for _, side in { -1, 1 } do
			CityKit.detail(
				map,
				"Mast",
				Vector3.new(0.6, 16, 0.6),
				CFrame.new(side * (FENCE_X - 1), 8, z),
				Color3.fromRGB(90, 96, 100),
				Enum.Material.Metal
			)
		end
		CityKit.detail(
			map,
			"MastBeam",
			Vector3.new(2 * FENCE_X - 2, 0.6, 0.6),
			CFrame.new(0, 15.7, z),
			Color3.fromRGB(90, 96, 100),
			Enum.Material.Metal
		)
	end
	for _, tx in { -TRACK_X, TRACK_X } do
		CityKit.detail(
			map,
			"OverheadLine",
			Vector3.new(0.12, 0.12, 2 * HALF_Z),
			CFrame.new(tx, 14.8, 0),
			CityKit.WIRE,
			Enum.Material.Metal
		)
	end
end

local function backdrop(map: Instance)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 1854, {
		Color3.fromRGB(190, 210, 214),
		Color3.fromRGB(226, 196, 190),
		Color3.fromRGB(206, 200, 196),
		Color3.fromRGB(150, 74, 60),
	}, Enum.Material.Concrete, NumberRange.new(30, 60), nil, { face = "N", half = 22 })
	-- The old mill chimney and a far tower block.
	CityKit.column(
		map,
		"MillChimney",
		Vector3.new(-170, 0, 150),
		110,
		9,
		Color3.fromRGB(140, 70, 54),
		Enum.Material.Brick
	)
	MapKit.box(
		map,
		"Tower",
		Vector3.new(160, 0, -190),
		Vector3.new(196, 150, -160),
		Color3.fromRGB(200, 204, 206),
		Enum.Material.Concrete
	)
end

function GirniLane.build(map: Model)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		Color3.fromRGB(124, 120, 114),
		Enum.Material.Concrete
	)
	for _, sx in { 1, -1 } do
		local h: Half = { sx = sx }
		streets(h, map)
		rows(h, map)
		chawl(h, map)
		marketLife(h, map)
		forecourt(h, map)
	end
	-- The cellars' tunnel, under the forecourt and turned like the rest.
	local z = (GALI[2] + MARKET[1]) / 2
	Houses.tunnel(map, { Vector2.new(-52, z), Vector2.new(0, z), Vector2.new(0, -z), Vector2.new(52, -z) })
	railway(map)
	backdrop(map)
	CityRows.spawns(map, SPAWN_X, 0, { -90, -76, -36, 2, 30, 66 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 90)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), Color3.fromRGB(124, 120, 114), Enum.Material.Concrete)
	MapKit.menuShot(map, 1, Vector3.new(4, PLATFORM_Y + 6, -76), Vector3.new(4, 12, 0))
	MapKit.menuShot(map, 2, Vector3.new(-68, 2 * STOREY + 12, 22), Vector3.new(-80, 8, 40))
	MapKit.menuShot(map, 3, Vector3.new(-16, 21, -80), Vector3.new(19, 20, -45))
end

return GirniLane
