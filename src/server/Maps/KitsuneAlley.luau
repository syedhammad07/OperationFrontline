--!strict
-- Kitsune Alley (docs/CITY_MAPS_DESIGN.md, map 8): a Tokyo entertainment
-- district at night. Narrow yokocho bar alleys under red lanterns, a rail
-- viaduct with bars beneath it, a wide crossing under neon blade signs and a
-- giant screen, and a small fox shrine behind its wall (seen, never entered).
-- The west and east halves mirror each other. Lanes:
--   * the viaduct (long): the street beneath it and the deck on top, each
--     half ending at the station in the middle;
--   * the crossing avenue (medium), split by the police box island;
--   * the yokocho (close): two bar alleys and a cross alley, with a stair to
--     the roof terrace of the one-storey bars (height).

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)

local KitsuneAlley = {}

KitsuneAlley.id = "KitsuneAlley"
KitsuneAlley.displayName = "Kitsune Alley"
KitsuneAlley.city = "Tokyo, Japan"
-- Night: a violet sky, light haze, and everything lit by signs.
KitsuneAlley.lighting = {
	clockTime = 21.8,
	brightness = 0.6,
	outdoorAmbient = Color3.fromRGB(86, 88, 120),
	colorShiftTop = Color3.fromRGB(120, 130, 200),
	atmosphereDensity = 0.32,
	atmosphereHaze = 1.6,
	atmosphereColor = Color3.fromRGB(70, 60, 110),
	atmosphereDecay = Color3.fromRGB(40, 30, 70),
	grade = { brightness = 0.05, contrast = 0.16, saturation = 0.25, tint = Color3.fromRGB(240, 236, 255) },
	bloom = { intensity = 0.8, size = 24, threshold = 1.05 },
	ambient = Color3.fromRGB(72, 68, 92),
	exposure = 0.5,
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local STREET = { -82, -60 } -- the street under the viaduct
local DECK = { z0 = -80, z1 = -62, y = 16 }
local TRACK_Z = -75
local STATION_X = 12 -- the station fills |x| < STATION_X across street and deck
local VIADUCT_STAIR = { x = 84, z = -67, width = 6 } -- rises toward the station
local YOKO_A = { -60, -50 } -- the bar blocks south of the cross alley
local YOKO_B = { -36, -20 } -- and north of it
local ALLEYS = { { 78, 86 }, { 30, 38 } } -- |x| of the two bar alleys
local CENTRE_X = 30 -- the game hall block: |x| < CENTRE_X, viaduct street to avenue
local AVENUE = { -20, -4 }
local NEON_ALLEY = { 58, 66 }
local BACK_STREET = { 40, 54 }
local SHRINE_X = 12 -- the shrine: |x| < SHRINE_X, back street to the north edge
local BAR_STAIR = { x = 44, z = -47, width = 6 } -- up to the bar roof terrace

local SIGNS: { CityKit.SignText } = {
	{ text = "居酒屋", sub = "IZAKAYA" },
	{ text = "ラーメン", sub = "RAMEN" },
	{ text = "焼き鳥", sub = "YAKITORI" },
	{ text = "寿司", sub = "SUSHI" },
	{ text = "カラオケ", sub = "KARAOKE" },
	{ text = "喫茶店", sub = "CAFE" },
	{ text = "薬局", sub = "PHARMACY" },
	{ text = "古本", sub = "BOOKS" },
	{ text = "酒場", sub = "BAR" },
	{ text = "うどん", sub = "UDON" },
	{ text = "餃子", sub = "GYOZA" },
	{ text = "定食", sub = "SET MEALS" },
}
-- Words for the tall blade signs, read top to bottom.
local BLADES = {
	"居酒屋",
	"ラーメン",
	"カラオケ",
	"焼肉",
	"ゲーム",
	"寿司",
	"餃子",
	"喫茶",
	"酒場",
	"おでん",
}
local NEON: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(24, 20, 30), fg = Color3.fromRGB(255, 90, 170) },
	{ bg = Color3.fromRGB(250, 240, 222), fg = Color3.fromRGB(200, 30, 40) },
	{ bg = Color3.fromRGB(200, 30, 40), fg = Color3.fromRGB(255, 240, 220) },
	{ bg = Color3.fromRGB(20, 30, 64), fg = Color3.fromRGB(90, 220, 255) },
	{ bg = Color3.fromRGB(250, 210, 40), fg = Color3.fromRGB(30, 20, 20) },
	{ bg = Color3.fromRGB(30, 110, 60), fg = Color3.fromRGB(240, 255, 230) },
}
local TOKYO: CityKit.Style = {
	floorHeight = 10,
	windowWidth = 3.6,
	windowHeight = 4.4,
	windowSpacing = 9,
	frame = Color3.fromRGB(60, 62, 66),
	balcony = "Rail",
	balconyColor = Color3.fromRGB(200, 200, 196),
	balconyChance = 0.12,
	shopColors = { Color3.fromRGB(70, 72, 76), Color3.fromRGB(96, 96, 100) },
	openShopChance = 0.85,
	shopLightChance = 0.03,
	signs = SIGNS,
	signColors = NEON,
	awningColors = { Color3.fromRGB(180, 30, 40), Color3.fromRGB(30, 40, 80), Color3.fromRGB(40, 40, 44) },
	awningChance = 0.3,
	awningDepth = 1.8,
	acChance = 0.3,
	parapet = Color3.fromRGB(110, 110, 112),
	litChance = 0.55,
	font = Enum.Font.GothamBold,
}
local YOKO: CityKit.Style = table.clone(TOKYO)
YOKO.floorHeight = 9
YOKO.windowWidth = 2.6
YOKO.windowHeight = 3.6
YOKO.windowSpacing = 7
YOKO.balconyChance = 0
YOKO.awningChance = 0.5
YOKO.shopLightChance = 0
YOKO.litChance = 0.7
local ROOF_C = YOKO.floorHeight + 1.4 -- the one-storey bars' roof terrace

local TOKYO_WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(196, 190, 178), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(150, 146, 140), material = Enum.Material.Concrete },
	{ color = Color3.fromRGB(112, 98, 88), material = Enum.Material.Slate },
	{ color = Color3.fromRGB(226, 222, 214), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(74, 78, 84), material = Enum.Material.Concrete },
}
local YOKO_WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(96, 70, 50), material = Enum.Material.WoodPlanks },
	{ color = Color3.fromRGB(62, 50, 44), material = Enum.Material.Wood },
	{ color = Color3.fromRGB(150, 140, 124), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(48, 48, 52), material = Enum.Material.Concrete },
	{ color = Color3.fromRGB(160, 64, 48), material = Enum.Material.Plaster },
}

local STEEL = Color3.fromRGB(70, 74, 80)
local VERMILION = Color3.fromRGB(214, 64, 36)
local LANTERN_RED = Color3.fromRGB(220, 40, 36)
local LANTERNS = { LANTERN_RED, Color3.fromRGB(236, 110, 40), Color3.fromRGB(246, 180, 110) }

-- Helpers ---------------------------------------------------------------------------

local function face(position: Vector3, normal: Vector3): CFrame
	return CFrame.lookAt(position, position + normal)
end

local function span(a: number, b: number): (number, number)
	return math.min(a, b), math.max(a, b)
end

-- One character per line, for signs read top to bottom.
local function vertical(text: string): string
	local chars = {}
	for _, code in utf8.codes(text) do
		table.insert(chars, utf8.char(code))
	end
	return table.concat(chars, "\n")
end

local function glowing(part: BasePart): BasePart
	part:SetAttribute("LampGlow", true)
	return part
end

-- A blade sign standing out from a facade, readable from both ways along it.
local function blade(
	map: Instance,
	at: Vector3,
	outward: Vector3,
	height: number,
	text: string,
	colors: CityKit.SignColors
)
	local side = outward:Cross(Vector3.yAxis)
	local centre = at + outward * 1.6 + Vector3.new(0, height / 2, 0)
	for _, dir in { side, -side } do
		CityKit.sign(
			map,
			face(centre + dir * 0.16, dir),
			Vector2.new(2.4, height),
			{ text = vertical(text) },
			colors
		)
	end
	glowing(
		CityKit.detail(
			map,
			"NeonEdge",
			Vector3.new(0.3, height + 0.6, 0.3),
			CFrame.new(centre + outward * 1.3),
			colors.fg,
			Enum.Material.SmoothPlastic
		)
	)
end

-- A red paper lantern hanging by a bar's door.
local function akachochin(map: Instance, at: Vector3)
	local lamp = CityKit.ball(map, "Akachochin", at, 1.3, LANTERN_RED, Enum.Material.Glass)
	CityKit.decor(lamp)
	glowing(lamp)
end

-- A vending machine against a wall: solid, its front lit.
local function vending(map: Instance, base: Vector3, outward: Vector3, color: Color3)
	local yaw = math.deg(math.atan2(-outward.X, -outward.Z))
	MapKit.cover(map, "Vending", base, Vector3.new(2.6, 6, 2.2), color, yaw)
	glowing(
		CityKit.detail(
			map,
			"VendingFront",
			Vector3.new(2, 3.4, 0.1),
			face(base + outward * 1.12 + Vector3.new(0, 4, 0), outward),
			Color3.fromRGB(230, 240, 250),
			Enum.Material.SmoothPlastic
		)
	)
end

-- Ground -----------------------------------------------------------------------------

local function ground(map: Instance)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		CityKit.ASPHALT,
		Enum.Material.Asphalt
	)
	-- The shrine forecourt is paved in stone.
	CityRows.ground(
		map,
		"Forecourt",
		-SHRINE_X,
		AVENUE[2],
		SHRINE_X,
		BACK_STREET[1],
		0.2,
		Color3.fromRGB(150, 146, 138),
		Enum.Material.Cobblestone
	)
end

-- Buildings --------------------------------------------------------------------------

-- Each tall building on the avenue gets a blade sign, some a roof billboard.
local function neonFront(map: Instance)
	return function(min: Vector2, max: Vector2, top: number, seed: number)
		local rand = CityKit.random(seed)
		local x = if rand() < 0.5 then min.X + 1.4 else max.X - 1.4
		local height = math.min(top - 14, 9 + rand(0, 3) * 3)
		if height >= 6 then
			blade(
				map,
				Vector3.new(x, 10.5, min.Y),
				Vector3.new(0, 0, -1),
				height,
				CityKit.pick(rand, BLADES),
				CityKit.pick(rand, NEON)
			)
		end
		local width = max.X - min.X
		if rand() < 0.4 and width >= 10 then
			local mid = (min.X + max.X) / 2
			CityKit.sign(
				map,
				face(Vector3.new(mid, top + 4, min.Y + 1.5), Vector3.new(0, 0, -1)),
				Vector2.new(width - 2, 5),
				CityKit.pick(rand, SIGNS),
				CityKit.pick(rand, NEON)
			)
			for _, dx in { -width / 3, width / 3 } do
				CityKit.detail(
					map,
					"BillboardLeg",
					Vector3.new(0.4, 4, 0.4),
					CFrame.new(mid + dx, top + 1, min.Y + 1.8),
					STEEL,
					Enum.Material.Metal
				)
			end
		end
	end
end

-- A red lantern at the door on each dressed face of a bar.
local function barLanterns(map: Instance)
	return function(min: Vector2, max: Vector2, _top: number, seed: number)
		local rand = CityKit.random(seed)
		local x = (min.X + max.X) / 2 + (rand() - 0.5) * 2
		akachochin(map, Vector3.new(x, 6.4, min.Y - 0.9))
		akachochin(map, Vector3.new(x, 6.4, max.Y + 0.9))
	end
end

local function yokocho(map: Instance)
	local lanterns = barLanterns(map)
	local function bars(
		x0: number,
		x1: number,
		z: { number },
		floors: { number },
		seed: number,
		onBlock: any?
	)
		CityRows.mirrored(map, {
			x0 = x0,
			x1 = x1,
			z0 = z[1],
			z1 = z[2],
			fronts = { "N", "S" },
			shopFaces = { "N", "S" },
			first = true,
			last = true,
			floors = floors,
			widths = { 6, 9 },
			seed = seed,
			style = YOKO,
			walls = YOKO_WALLS,
			onBlock = onBlock or lanterns,
		})
	end
	bars(-EDGE_X, -ALLEYS[1][2], YOKO_A, { 2, 2 }, 410)
	bars(-EDGE_X, -ALLEYS[1][2], YOKO_B, { 2, 3 }, 420)
	bars(-ALLEYS[1][1], -ALLEYS[2][2], YOKO_B, { 2, 3 }, 430)
	-- The one-storey bars: their roof is a terrace.
	bars(-ALLEYS[1][1], -ALLEYS[2][2], YOKO_A, { 1, 1 }, 440, function(min, max, top, seed)
		assert(math.abs(top - ROOF_C) < 0.01, "the bar terrace must be one storey")
		lanterns(min, max, top, seed)
	end)
end

local function rows(map: Instance)
	-- South of the viaduct street: bars under the tracks' shadow.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = 0,
		z0 = -HALF_Z,
		z1 = STREET[1],
		fronts = { "N" },
		shopFaces = { "N" },
		first = true,
		last = false,
		floors = { 3, 5 },
		seed = 400,
		style = TOKYO,
		walls = TOKYO_WALLS,
	})
	-- The game hall block between the bar alleys and the station.
	CityRows.mirrored(map, {
		x0 = -CENTRE_X,
		x1 = 0,
		z0 = STREET[2],
		z1 = AVENUE[1],
		axis = "Z",
		fronts = { "W" },
		shopFaces = { "W" },
		first = true,
		last = true,
		floors = { 4, 6 },
		seed = 450,
		style = TOKYO,
		walls = TOKYO_WALLS,
	})
	-- The neon blocks on the north side of the avenue.
	local neon = neonFront(map)
	for index, x in { { -EDGE_X, -NEON_ALLEY[2] }, { -NEON_ALLEY[1], -SHRINE_X } } do
		CityRows.mirrored(map, {
			x0 = x[1],
			x1 = x[2],
			z0 = AVENUE[2],
			z1 = BACK_STREET[1],
			fronts = { "S", "N" },
			shopFaces = { "S" },
			first = true,
			last = true,
			floors = { 5, 8 },
			seed = 460 + index * 10,
			style = TOKYO,
			walls = TOKYO_WALLS,
			onBlock = neon,
			houses = if index == 1
				then { { from = -92, to = -66, solidFloors = 3 } }
				else { { from = -44, to = -18, cellar = "Side" } },
		})
	end
	local cellarZ = (AVENUE[2] + BACK_STREET[1]) / 2
	Houses.tunnel(map, { Vector2.new(-18, cellarZ), Vector2.new(18, cellarZ) })
	-- North of the back street.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -SHRINE_X,
		z0 = BACK_STREET[2],
		z1 = HALF_Z,
		fronts = { "S" },
		shopFaces = { "S" },
		first = true,
		last = false,
		floors = { 3, 6 },
		seed = 490,
		houses = { { from = -100, to = -74 } },
		style = TOKYO,
		walls = TOKYO_WALLS,
	})
end

-- The viaduct ------------------------------------------------------------------------

local function station(map: Instance)
	local x0, z0, z1 = STATION_X, STREET[1], STREET[2]
	MapKit.box(
		map,
		"Station",
		Vector3.new(-x0, 0, z0),
		Vector3.new(x0, 28, z1),
		Color3.fromRGB(200, 196, 188),
		Enum.Material.Concrete
	)
	MapKit.box(
		map,
		"StationRoof",
		Vector3.new(-x0 - 1, 28, z0 - 1),
		Vector3.new(x0 + 1, 29, z1 + 1),
		STEEL,
		Enum.Material.Metal
	)
	-- Its doors open on the street below the deck, its name faces both.
	for _, sx in { -1, 1 } do
		local n = Vector3.new(sx, 0, 0)
		local glass = CityKit.detail(
			map,
			"StationGlass",
			Vector3.new(14, 7, 0.2),
			face(Vector3.new(sx * (x0 + 0.1), 3.6, (z0 + z1) / 2), n),
			Color3.fromRGB(150, 190, 210),
			Enum.Material.Glass
		)
		CityKit.glow(glass, CityKit.random(600 + sx), { Color3.fromRGB(200, 230, 255) })
		for _, y in { 9.5, 22 } do
			CityKit.sign(
				map,
				face(Vector3.new(sx * (x0 + 0.2), y, (z0 + z1) / 2), n),
				Vector2.new(14, 3.4),
				{ text = "狐小路駅", sub = "KITSUNE-KOJI STATION" },
				{ bg = Color3.fromRGB(240, 240, 236), fg = Color3.fromRGB(30, 60, 120) }
			)
		end
	end
end

local function deckSide(map: Instance, sx: number)
	local run = DECK.y * MapKit.STEP_RUN
	local x0, x1 = span(sx * STATION_X, sx * EDGE_X)
	local hx0, hx1 = span(sx * VIADUCT_STAIR.x, sx * (VIADUCT_STAIR.x - run))
	local half = VIADUCT_STAIR.width / 2
	MapKit.slab(map, "Deck", Vector2.new(x0, DECK.z0), Vector2.new(x1, DECK.z1), DECK.y, {
		min = Vector2.new(hx0, VIADUCT_STAIR.z - half),
		max = Vector2.new(hx1, VIADUCT_STAIR.z + half),
	}, Color3.fromRGB(96, 94, 90))
	MapKit.stairs(
		map,
		"ViaductStairs",
		Vector3.new(sx * VIADUCT_STAIR.x, 0, VIADUCT_STAIR.z),
		Vector3.new(sx * (VIADUCT_STAIR.x - run), DECK.y, VIADUCT_STAIR.z),
		VIADUCT_STAIR.width,
		STEEL
	)
	local mid, length = (x0 + x1) / 2, x1 - x0
	for _, z in { DECK.z0, DECK.z1 } do
		-- Girders, a rail you can see through, piers down to the street.
		local inward = if z == DECK.z0 then 1 else -1
		CityKit.detail(
			map,
			"Girder",
			Vector3.new(length, 3, 1),
			CFrame.new(mid, DECK.y - 2.5, z + inward * 0.5),
			STEEL,
			Enum.Material.DiamondPlate
		)
		local rail = CityKit.detail(
			map,
			"DeckRail",
			Vector3.new(length, 3.2, 0.3),
			CFrame.new(mid, DECK.y + 1.6, z + inward * 0.2),
			STEEL,
			Enum.Material.Metal
		)
		rail.Transparency = 0.35
		for _, x in { 22, 40, 58, 76, 94, 112 } do
			local px, pz = sx * x, z + inward * 1
			MapKit.box(
				map,
				"Pier",
				Vector3.new(px - 0.8, 0, pz - 0.8),
				Vector3.new(px + 0.8, DECK.y - 1, pz + 0.8),
				STEEL,
				Enum.Material.Concrete
			)
		end
	end
	-- The track, and a parked train at the far end.
	for _, dz in { -2.4, 2.4 } do
		CityKit.detail(
			map,
			"Rail",
			Vector3.new(length, 0.3, 0.3),
			CFrame.new(mid, DECK.y + 0.15, TRACK_Z + dz),
			Color3.fromRGB(150, 146, 140),
			Enum.Material.Metal
		)
	end
	for x = STATION_X + 2, EDGE_X - 2, 5 do
		CityKit.detail(
			map,
			"Ties",
			Vector3.new(1, 0.2, 7.4),
			CFrame.new(sx * x, DECK.y + 0.05, TRACK_Z),
			Color3.fromRGB(70, 56, 46),
			Enum.Material.Wood
		)
	end
	local tx0, tx1 = span(sx * 86, sx * 108)
	MapKit.box(
		map,
		"TrainCar",
		Vector3.new(tx0, DECK.y, TRACK_Z - 4),
		Vector3.new(tx1, DECK.y + 10, TRACK_Z + 4),
		Color3.fromRGB(200, 204, 208),
		Enum.Material.Metal
	)
	for _, dz in { -4.06, 4.06 } do
		CityKit.detail(
			map,
			"TrainStripe",
			Vector3.new(22, 0.8, 0.1),
			CFrame.new((tx0 + tx1) / 2, DECK.y + 2.6, TRACK_Z + dz),
			Color3.fromRGB(230, 60, 140),
			Enum.Material.SmoothPlastic
		)
		glowing(
			CityKit.detail(
				map,
				"TrainWindows",
				Vector3.new(20, 2.4, 0.1),
				CFrame.new((tx0 + tx1) / 2, DECK.y + 5.6, TRACK_Z + dz),
				Color3.fromRGB(250, 240, 210),
				Enum.Material.Glass
			)
		)
	end
	-- Lanterns strung along the underside, over the bars below.
	local rand = CityKit.random(510 + sx)
	for _, z in { STREET[1] + 1.4, STREET[2] - 1.4 } do
		CityProps.lanterns(
			map,
			Vector3.new(sx * (STATION_X + 2), DECK.y - 2.2, z),
			Vector3.new(sx * (EDGE_X - 4), DECK.y - 2.2, z),
			14,
			0.6,
			LANTERNS,
			rand
		)
	end
end

local function viaduct(map: Instance)
	station(map)
	for _, sx in { -1, 1 } do
		deckSide(map, sx)
	end
end

-- The bar terrace ------------------------------------------------------------------

local function terrace(map: Instance)
	local run = ROOF_C * MapKit.STEP_RUN
	local rand = CityKit.random(520)
	for _, sx in { -1, 1 } do
		MapKit.stairs(
			map,
			"BarStairs",
			Vector3.new(sx * BAR_STAIR.x, 0, BAR_STAIR.z),
			Vector3.new(sx * (BAR_STAIR.x + run), ROOF_C, BAR_STAIR.z),
			BAR_STAIR.width,
			Color3.fromRGB(80, 60, 44)
		)
		-- Crates and a table to hide behind, lanterns overhead.
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 66, ROOF_C, -55),
			Vector3.new(3, 2.6, 3),
			Color3.fromRGB(40, 90, 150),
			10
		)
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 48, ROOF_C, -56),
			Vector3.new(3, 2.6, 3),
			Color3.fromRGB(200, 160, 40),
			-15
		)
		MapKit.cover(
			map,
			"BarTable",
			Vector3.new(sx * 74, ROOF_C, -54),
			Vector3.new(4, 3, 2),
			Color3.fromRGB(110, 80, 56),
			0
		)
		for _, x in { 52, 62, 72 } do
			CityProps.lanterns(
				map,
				Vector3.new(sx * x, ROOF_C + 5, YOKO_A[1]),
				Vector3.new(sx * x, ROOF_C + 5, YOKO_B[1]),
				4,
				0.8,
				LANTERNS,
				rand
			)
		end
	end
end

-- Streets ----------------------------------------------------------------------------

-- Lantern strings across the two bar alleys.
local function alleyLanterns(map: Instance)
	local rand = CityKit.random(530)
	for _, sx in { -1, 1 } do
		for _, alley in ALLEYS do
			for _, z in { -57, -53, -32, -26, -22 } do
				CityProps.lanterns(
					map,
					Vector3.new(sx * alley[1], 10, z),
					Vector3.new(sx * alley[2], 10, z),
					3,
					0.5,
					LANTERNS,
					rand
				)
			end
		end
		for _, z in { 6, 22, 34 } do
			CityProps.lanterns(
				map,
				Vector3.new(sx * NEON_ALLEY[1], 12, z),
				Vector3.new(sx * NEON_ALLEY[2], 12, z),
				3,
				0.5,
				LANTERNS,
				rand
			)
		end
	end
end

local function crossing(map: Instance)
	local white = Color3.fromRGB(230, 230, 226)
	-- The police box island splits the avenue.
	MapKit.box(
		map,
		"Island",
		Vector3.new(-8, 0, AVENUE[1] + 3),
		Vector3.new(8, 0.6, AVENUE[2] - 3),
		Color3.fromRGB(150, 148, 142),
		Enum.Material.Concrete
	)
	MapKit.box(
		map,
		"Koban",
		Vector3.new(-3.5, 0.6, AVENUE[1] + 5),
		Vector3.new(3.5, 8, AVENUE[2] - 5),
		Color3.fromRGB(226, 222, 212),
		Enum.Material.Plaster
	)
	local lamp = CityKit.ball(
		map,
		"KobanLamp",
		Vector3.new(0, 9, (AVENUE[1] + AVENUE[2]) / 2),
		1.2,
		LANTERN_RED,
		Enum.Material.Glass
	)
	CityKit.decor(lamp)
	glowing(lamp)
	for _, n in { Vector3.zAxis, -Vector3.zAxis } do
		local z = if n.Z > 0 then AVENUE[2] - 5 else AVENUE[1] + 5
		CityKit.sign(
			map,
			face(Vector3.new(0, 6.6, z) + n * 0.2, n),
			Vector2.new(5, 1.4),
			{ text = "交番", sub = "POLICE BOX" },
			{ bg = white, fg = Color3.fromRGB(30, 50, 110) }
		)
	end
	for _, sx in { -1, 1 } do
		-- Zebra crossings over the avenue.
		for _, x in { 20, 62 } do
			for z = AVENUE[1] + 1, AVENUE[2] - 1, 1.3 do
				CityKit.detail(
					map,
					"Zebra",
					Vector3.new(4, 0.05, 0.65),
					CFrame.new(sx * x, 0.03, z),
					white,
					Enum.Material.SmoothPlastic
				)
			end
		end
		CityProps.dashes(
			map,
			Vector3.new(sx * 10, 0.03, (AVENUE[1] + AVENUE[2]) / 2),
			Vector3.new(sx * 112, 0.03, (AVENUE[1] + AVENUE[2]) / 2),
			6,
			3,
			white
		)
		-- Taxis.
		MapKit.car(
			map,
			if sx < 0 then "CarArti" else "CarGordw",
			Vector3.new(sx * 74, 0.05, AVENUE[1] + 4.2),
			90
		)
		MapKit.car(
			map,
			if sx < 0 then "CarGordw" else "CarArti",
			Vector3.new(sx * 30, 0.05, AVENUE[2] - 4.2),
			90
		)
	end
	-- The giant screen over the crossing.
	CityKit.detail(
		map,
		"ScreenFrame",
		Vector3.new(36, 14, 0.6),
		CFrame.new(0, 27, AVENUE[1] + 0.3),
		Color3.fromRGB(24, 24, 28),
		Enum.Material.Metal
	)
	CityKit.sign(
		map,
		face(Vector3.new(0, 27, AVENUE[1] + 0.7), Vector3.zAxis),
		Vector2.new(34, 12),
		{ text = "夜の街", sub = "TOKYO NIGHTS" },
		{ bg = Color3.fromRGB(40, 20, 80), fg = Color3.fromRGB(120, 230, 255) }
	)
end

local function lamps(map: Instance)
	local warm, cool = Color3.fromRGB(255, 220, 170), Color3.fromRGB(200, 220, 255)
	for _, sx in { -1, 1 } do
		for _, x in { 48, 100 } do
			MapKit.lamp(map, Vector3.new(sx * x, 0.05, AVENUE[1] + 0.8), cool, 10, 28)
			MapKit.lamp(map, Vector3.new(sx * (x - 6), 0.05, AVENUE[2] - 0.8), cool, 10, 28)
		end
		for _, x in { 40, 100 } do
			MapKit.lamp(map, Vector3.new(sx * x, 0.05, STREET[2] - 0.8), warm, 9, 24)
		end
		MapKit.lamp(map, Vector3.new(sx * 80, 0.05, BACK_STREET[2] - 0.8), warm, 9, 24)
	end
end

local function streets(map: Instance)
	for _, sx in { -1, 1 } do
		-- Vending machines on the avenue and in the forecourt.
		vending(map, Vector3.new(sx * 50, 0.05, AVENUE[2] - 1.4), -Vector3.zAxis, Color3.fromRGB(220, 40, 44))
		vending(
			map,
			Vector3.new(sx * 53, 0.05, AVENUE[2] - 1.4),
			-Vector3.zAxis,
			Color3.fromRGB(240, 240, 240)
		)
		vending(
			map,
			Vector3.new(sx * (SHRINE_X - 1.4), 0.25, 12),
			Vector3.new(-sx, 0, 0),
			Color3.fromRGB(40, 110, 200)
		)
		-- The viaduct street and the back street.
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 50, 0.05, -75),
			Vector3.new(3, 3, 3),
			Color3.fromRGB(40, 90, 150),
			8
		)
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 102, 0.05, -71),
			Vector3.new(3, 3, 3),
			Color3.fromRGB(200, 160, 40),
			-12
		)
		MapKit.prop(map, "Dumpster", Vector3.new(sx * 96, 0.05, BACK_STREET[1] + 3.4), 180)
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 70, 0.05, BACK_STREET[1] + 1.6))
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 30, 0.05, BACK_STREET[1] + 2),
			Vector3.new(3, 3, 3),
			Color3.fromRGB(150, 110, 70),
			12
		)
		CityRows.wires(
			map,
			if sx < 0 then -EDGE_X else SHRINE_X,
			if sx < 0 then -SHRINE_X else EDGE_X,
			BACK_STREET[1],
			BACK_STREET[2],
			0,
			540 + sx
		)
	end
end

-- The fox shrine, behind its wall: seen from the forecourt, never entered.
local function shrine(map: Instance)
	local wall = Color3.fromRGB(226, 220, 204)
	local z0, z1 = BACK_STREET[1], HALF_Z
	MapKit.box(
		map,
		"ShrineWall",
		Vector3.new(-SHRINE_X, 0, z0),
		Vector3.new(SHRINE_X, 11, z0 + 1.4),
		wall,
		Enum.Material.Plaster
	)
	MapKit.box(
		map,
		"ShrineWall",
		Vector3.new(-SHRINE_X, 0, z0),
		Vector3.new(-SHRINE_X + 1.4, 11, z1),
		wall,
		Enum.Material.Plaster
	)
	MapKit.box(
		map,
		"ShrineWall",
		Vector3.new(SHRINE_X - 1.4, 0, z0),
		Vector3.new(SHRINE_X, 11, z1),
		wall,
		Enum.Material.Plaster
	)
	CityKit.detail(
		map,
		"ShrineGate",
		Vector3.new(6, 5.4, 0.3),
		face(Vector3.new(0, 2.7, z0 - 0.15), -Vector3.zAxis),
		VERMILION,
		Enum.Material.WoodPlanks
	)
	-- The torii in the forecourt, and two foxes on guard.
	for _, sx in { -1, 1 } do
		CityKit.column(
			map,
			"Torii",
			Vector3.new(sx * 5.5, 0.2, z0 - 6),
			12,
			1.2,
			VERMILION,
			Enum.Material.Wood
		).CanCollide =
			true
		MapKit.box(
			map,
			"FoxPlinth",
			Vector3.new(sx * 9 - 1, 0.2, z0 - 4),
			Vector3.new(sx * 9 + 1, 2.4, z0 - 2),
			Color3.fromRGB(140, 136, 128),
			Enum.Material.Granite
		)
		CityKit.detail(
			map,
			"Fox",
			Vector3.new(1, 2.4, 1.6),
			CFrame.new(sx * 9, 3.6, z0 - 3),
			Color3.fromRGB(236, 232, 222),
			Enum.Material.Marble
		)
		CityKit.detail(
			map,
			"FoxBib",
			Vector3.new(1.1, 0.6, 0.4),
			CFrame.new(sx * 9, 3.4, z0 - 3.8),
			LANTERN_RED,
			Enum.Material.Leather
		)
	end
	CityKit.detail(
		map,
		"ToriiKasagi",
		Vector3.new(15, 1, 1.8),
		CFrame.new(0, 12.6, z0 - 6),
		Color3.fromRGB(30, 26, 24),
		Enum.Material.Wood
	)
	CityKit.detail(
		map,
		"ToriiNuki",
		Vector3.new(13, 0.8, 1),
		CFrame.new(0, 10, z0 - 6),
		VERMILION,
		Enum.Material.Wood
	)
	-- A tiled cap on the wall, stone lanterns lit either side of the path,
	-- paper lanterns under the torii.
	local cap = Color3.fromRGB(56, 60, 66)
	CityKit.detail(
		map,
		"WallCap",
		Vector3.new(2 * SHRINE_X + 0.8, 0.8, 2.4),
		CFrame.new(0, 11.4, z0 + 0.7),
		cap,
		Enum.Material.Slate
	)
	for _, sx in { -1, 1 } do
		CityKit.detail(
			map,
			"WallCap",
			Vector3.new(2.4, 0.8, z1 - z0),
			CFrame.new(sx * (SHRINE_X - 0.7), 11.4, (z0 + z1) / 2),
			cap,
			Enum.Material.Slate
		)
		MapKit.lamp(map, Vector3.new(sx * 8.5, 0.2, z0 - 12), Color3.fromRGB(255, 200, 140), 6, 22)
	end
	CityProps.lanterns(
		map,
		Vector3.new(-5, 9.4, z0 - 6),
		Vector3.new(5, 9.4, z0 - 6),
		3,
		0.3,
		{ LANTERN_RED },
		CityKit.random(560)
	)
	-- Inside: the hall roof and trees above the wall.
	CityKit.detail(
		map,
		"ShrineHall",
		Vector3.new(12, 8, 12),
		CFrame.new(0, 4, 76),
		Color3.fromRGB(120, 40, 30),
		Enum.Material.Wood
	)
	for _, sx in { -1, 1 } do
		CityKit.detail(
			map,
			"ShrineRoof",
			Vector3.new(9, 0.6, 15),
			CFrame.new(sx * 3.6, 10, 76) * CFrame.Angles(0, 0, math.rad(-sx * 32)),
			Color3.fromRGB(40, 70, 60),
			Enum.Material.Slate
		)
	end
	local rand = CityKit.random(550)
	for _, at in
		{ Vector3.new(-6, 0, 52), Vector3.new(6, 0, 60), Vector3.new(-5, 0, 92), Vector3.new(5, 0, 88) }
	do
		CityProps.tree(map, at, 13, 7, rand)
	end
end

local function skyline(map: Instance)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 3108, {
		Color3.fromRGB(70, 74, 84),
		Color3.fromRGB(110, 112, 120),
		Color3.fromRGB(150, 146, 140),
		Color3.fromRGB(50, 52, 60),
	}, Enum.Material.Concrete, NumberRange.new(40, 80))
end

function KitsuneAlley.build(map: Model)
	ground(map)
	rows(map)
	yokocho(map)
	viaduct(map)
	terrace(map)
	alleyLanterns(map)
	crossing(map)
	lamps(map)
	streets(map)
	shrine(map)
	skyline(map)
	CityRows.spawns(map, SPAWN_X, 0, { -92, -56, -28, 18, 62, 88 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), CityKit.ASPHALT, Enum.Material.Asphalt)
	MapKit.menuShot(map, 1, Vector3.new(-44, 7, -8), Vector3.new(0, 26, -20))
	MapKit.menuShot(map, 2, Vector3.new(87, 25, -64), Vector3.new(52, 26, -29))
	MapKit.menuShot(map, 3, Vector3.new(-81, 23, -56), Vector3.new(-31, 24, -56))
end

return KitsuneAlley
