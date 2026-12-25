--!strict
-- Jade Harbour (docs/CITY_MAPS_DESIGN.md, map 12): Hong Kong at night. Tall
-- tenements hung with neon, trams on the main road, a covered market, food
-- stalls under strings of bulbs, and a waterfront facing a lit skyline. The
-- west and east halves mirror each other. Lanes:
--   * Tram Road (long), closed in the middle by two stopped trams, a minibus
--     and the footbridge stairs;
--   * the harbour promenade (long), closed by the ferry pier, with a clock
--     tower in the little square behind it;
--   * the night market street (medium) and the wet market street (close),
--     which runs through the market hall;
--   * height: footbridge over the road onto the market hall's roof, and
--     stairs down from the roof to the night market.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)

local JadeHarbour = {}

JadeHarbour.id = "JadeHarbour"
JadeHarbour.displayName = "Jade Harbour"
JadeHarbour.city = "Hong Kong"
-- Night over the water: teal haze, bright signs, streets kept readable.
JadeHarbour.lighting = {
	clockTime = 21.2,
	brightness = 0.7,
	outdoorAmbient = Color3.fromRGB(104, 114, 132),
	colorShiftTop = Color3.fromRGB(110, 170, 200),
	atmosphereDensity = 0.22,
	atmosphereHaze = 1.2,
	atmosphereColor = Color3.fromRGB(50, 90, 110),
	atmosphereDecay = Color3.fromRGB(30, 40, 70),
	grade = { brightness = 0.04, contrast = 0.06, saturation = 0.1, tint = Color3.fromRGB(248, 248, 255) },
	bloom = { intensity = 0.45, size = 20, threshold = 1.3 },
	ambient = Color3.fromRGB(92, 96, 108),
	exposure = 0.1,
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local WATERFRONT = 80 -- the promenade's edge; the harbour lies north of it
local EDGE_X = 116
local SPAWN_X = 130
local ROAD = { -78, -54 } -- Tram Road, pavements included
local MARKET_STREET = { -30, -16 }
local NIGHT_STREET = { 8, 28 }
local PROMENADE = 56
local HALL = { x = 20, z0 = ROAD[2], z1 = NIGHT_STREET[1], top = 12 }
local FOOTBRIDGE_X = 4
local ROOF_STAIR_X = 14
local PIER = { x = 14, z = 62 }
local SQUARE = { x = 24, z = 44 } -- the clock tower's square, off the promenade

local WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(150, 164, 158), material = Enum.Material.Concrete },
	{ color = Color3.fromRGB(196, 172, 150), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(120, 150, 150), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(190, 140, 130), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(170, 170, 176), material = Enum.Material.Concrete },
	{ color = Color3.fromRGB(206, 196, 160), material = Enum.Material.Plaster },
}
-- Chinese with English beneath: what is sold, never a brand.
local SIGNS: { CityKit.SignText } = {
	{ text = "茶餐廳", sub = "TEA HOUSE" },
	{ text = "雲吞麵", sub = "WONTON NOODLES" },
	{ text = "藥房", sub = "PHARMACY" },
	{ text = "海鮮酒家", sub = "SEAFOOD" },
	{ text = "金行", sub = "GOLD" },
	{ text = "鐘錶", sub = "WATCHES" },
	{ text = "燒臘", sub = "ROAST MEATS" },
	{ text = "涼茶", sub = "HERBAL TEA" },
	{ text = "糖水", sub = "DESSERTS" },
	{ text = "理髮", sub = "BARBER" },
	{ text = "書店", sub = "BOOKS" },
	{ text = "裁縫", sub = "TAILOR" },
}
local HANGING = {
	"海鮮酒家",
	"夜總會",
	"燒臘飯店",
	"大押",
	"麻雀館",
	"茶餐廳",
	"桑拿",
	"金行",
	"酒樓",
	"藥房",
}
local NEON: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(26, 14, 24), fg = Color3.fromRGB(255, 70, 110) },
	{ bg = Color3.fromRGB(12, 26, 30), fg = Color3.fromRGB(70, 240, 210) },
	{ bg = Color3.fromRGB(30, 22, 10), fg = Color3.fromRGB(255, 190, 60) },
	{ bg = Color3.fromRGB(14, 16, 34), fg = Color3.fromRGB(110, 170, 255) },
	{ bg = Color3.fromRGB(34, 10, 10), fg = Color3.fromRGB(255, 96, 60) },
	{ bg = Color3.fromRGB(12, 28, 16), fg = Color3.fromRGB(120, 255, 130) },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(170, 30, 34), fg = Color3.fromRGB(255, 226, 120) },
	{ bg = Color3.fromRGB(20, 80, 70), fg = Color3.fromRGB(246, 236, 200) },
	{ bg = Color3.fromRGB(244, 238, 220), fg = Color3.fromRGB(180, 30, 34) },
	{ bg = Color3.fromRGB(24, 40, 90), fg = Color3.fromRGB(255, 226, 120) },
}
-- Under the glow threshold: a street of windows should not blind anyone.
local LIT = {
	Color3.fromRGB(148, 102, 56),
	Color3.fromRGB(152, 114, 70),
	Color3.fromRGB(138, 90, 50),
	Color3.fromRGB(110, 114, 124),
}
local TONG_LAU: CityKit.Style = {
	floorHeight = 11,
	windowWidth = 4.4,
	windowHeight = 5.4,
	windowSpacing = 8,
	frame = Color3.fromRGB(70, 90, 86),
	bars = Color3.fromRGB(150, 156, 156),
	barsChance = 0.3,
	band = Color3.fromRGB(120, 130, 126),
	bandFloors = 1,
	shopColors = { Color3.fromRGB(110, 120, 124), Color3.fromRGB(40, 90, 80), Color3.fromRGB(130, 40, 40) },
	openShopChance = 0.75,
	shopLightChance = 0.05,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(190, 40, 40), Color3.fromRGB(30, 110, 90), Color3.fromRGB(230, 220, 200) },
	awningChance = 0.4,
	awningDepth = 2.4,
	acChance = 0.35,
	tankColor = Color3.fromRGB(150, 156, 160),
	tankChance = 0.3,
	litChance = 0.6,
	litTints = LIT,
	font = Enum.Font.GothamBold,
}
local BACK: CityKit.Style = table.clone(TONG_LAU)
BACK.windowSpacing = 11
BACK.acChance = 0.2

local CONCRETE = Color3.fromRGB(140, 146, 146)
local STEEL = Color3.fromRGB(64, 74, 78)
local RED = Color3.fromRGB(220, 44, 40)
local BULB = Color3.fromRGB(200, 130, 64)
local BAMBOO = Color3.fromRGB(196, 170, 104)
local TRAM_GREEN = Color3.fromRGB(26, 104, 78)
local CREAM = Color3.fromRGB(236, 228, 204)

-- Helpers -------------------------------------------------------------------------------

local function glowing(part: BasePart): BasePart
	part:SetAttribute("LampGlow", true)
	return part
end

local function light(part: BasePart, color: Color3, range: number, brightness: number)
	local lamp = Instance.new("PointLight")
	lamp.Color = color
	lamp.Range = range
	lamp.Brightness = brightness
	lamp.Shadows = false
	lamp:SetAttribute("PropLight", true)
	lamp.Parent = part
end

local function vertical(text: string): string
	local chars = {}
	for _, code in utf8.codes(text) do
		table.insert(chars, utf8.char(code))
	end
	return table.concat(chars, "\n")
end

-- A neon sign hung out over the street on a bracket, read from both ways
-- along it. `at` is on the wall at the sign's lower edge, `out` is 1 for
-- a wall facing north and -1 for one facing south.
local function hangingSign(
	map: Instance,
	at: Vector3,
	out: number,
	size: Vector2,
	text: string,
	colors: CityKit.SignColors
)
	local centre = at + Vector3.new(0, size.Y / 2, out * (size.X / 2 + 0.6))
	for _, dir in { -1, 1 } do
		CityKit.sign(
			map,
			CFrame.lookAt(centre + Vector3.new(dir * 0.16, 0, 0), centre + Vector3.new(dir * 10, 0, 0)),
			size,
			{ text = text },
			colors
		)
	end
	for _, dy in { -1, 1 } do
		glowing(
			CityKit.detail(
				map,
				"NeonEdge",
				Vector3.new(0.7, 0.25, size.X + 0.3),
				CFrame.new(centre + Vector3.new(0, dy * (size.Y / 2 + 0.12), 0)),
				colors.fg,
				Enum.Material.Glass
			)
		)
	end
	CityKit.detail(
		map,
		"SignBracket",
		Vector3.new(0.3, 0.3, size.X + 1),
		CFrame.new(centre + Vector3.new(0, size.Y / 2 + 0.6, 0)),
		STEEL,
		Enum.Material.Metal
	)
end

-- Bamboo scaffolding and its green net over a building's front.
local function scaffold(map: Instance, x0: number, x1: number, wall: number, out: number, top: number)
	local z = wall + out * 1.7
	local bays = math.max(2, math.floor((x1 - x0) / 4))
	for index = 0, bays do
		CityKit.decor(
			CityKit.column(
				map,
				"Bamboo",
				Vector3.new(x0 + (x1 - x0) * index / bays, 11, z),
				top - 11,
				0.3,
				BAMBOO,
				Enum.Material.Wood
			)
		)
	end
	for y = 13, top - 1, 5 do
		CityKit.detail(
			map,
			"BambooRail",
			Vector3.new(x1 - x0 + 1.4, 0.3, 0.3),
			CFrame.new((x0 + x1) / 2, y, z),
			BAMBOO,
			Enum.Material.Wood
		)
	end
	local net = CityKit.detail(
		map,
		"ScaffoldNet",
		Vector3.new(x1 - x0, (top - 12) * 0.6, 0.1),
		CFrame.new((x0 + x1) / 2, top - (top - 12) * 0.3, z + out * 0.25),
		Color3.fromRGB(50, 130, 90),
		Enum.Material.Fabric
	)
	net.Transparency = 0.45
end

-- Signs (or scaffolding) on each building of a row, over the street that its
-- `out` face looks onto.
local function neonFront(map: Instance, out: number, reach: number): (Vector2, Vector2, number, number) -> ()
	return function(min: Vector2, max: Vector2, top: number, seed: number)
		local rand = CityKit.random(seed)
		local wall = if out > 0 then max.Y else min.Y
		local width = max.X - min.X
		if width >= 10 and rand() < 0.07 then
			scaffold(map, min.X + 0.6, max.X - 0.6, wall, out, top)
			return
		end
		local x = min.X + 1.5 + rand() * (width - 3)
		if rand() < 0.5 then
			local length = reach * (0.7 + rand() * 0.3)
			hangingSign(
				map,
				Vector3.new(x, 13 + rand(0, 3) * 2.4, wall),
				out,
				Vector2.new(length, length * 0.42),
				CityKit.pick(rand, HANGING),
				CityKit.pick(rand, NEON)
			)
		else
			hangingSign(
				map,
				Vector3.new(x, 12, wall),
				out,
				Vector2.new(2.6, 9 + rand(0, 2) * 3),
				vertical(CityKit.pick(rand, HANGING)),
				CityKit.pick(rand, NEON)
			)
		end
	end
end

-- Ground and harbour ------------------------------------------------------------------------

local function ground(map: Instance)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, WATERFRONT),
		Color3.fromRGB(112, 114, 116),
		Enum.Material.Pavement
	)
	CityRows.ground(
		map,
		"TramRoad",
		-HALF_X,
		ROAD[1] + 6,
		HALF_X,
		ROAD[2] - 6,
		0.05,
		CityKit.ASPHALT,
		Enum.Material.Asphalt
	)
	for _, z in { -70, -67, -65, -62 } do
		CityKit.detail(
			map,
			"TramRail",
			Vector3.new(HALF_X * 2, 0.1, 0.25),
			CFrame.new(0, 0.1, z),
			Color3.fromRGB(170, 176, 180),
			Enum.Material.Metal
		)
	end
	CityRows.ground(
		map,
		"Promenade",
		-HALF_X,
		PROMENADE + 6,
		HALF_X,
		WATERFRONT,
		0.05,
		Color3.fromRGB(150, 120, 100),
		Enum.Material.WoodPlanks
	)
	local sea = MapKit.box(
		map,
		"Harbour",
		Vector3.new(-1200, -1.2, WATERFRONT),
		Vector3.new(1200, -0.3, 1200),
		Color3.fromRGB(14, 46, 62),
		Enum.Material.Glass
	)
	CityKit.decor(sea)
	sea.Reflectance = 0.15
	-- The railing: cover up to the chest, open between its posts.
	for x = -HALF_X + 4, HALF_X - 4, 8 do
		if math.abs(x) > PIER.x + 2 then
			MapKit.box(
				map,
				"Bollard",
				Vector3.new(x - 0.5, 0, WATERFRONT - 1.4),
				Vector3.new(x + 0.5, 3, WATERFRONT - 0.4),
				CONCRETE,
				Enum.Material.Concrete
			)
		end
	end
	for _, sx in { -1, 1 } do
		for _, y in { 1.5, 2.7 } do
			CityKit.detail(
				map,
				"Railing",
				Vector3.new(HALF_X - PIER.x, 0.25, 0.25),
				CFrame.new(sx * (HALF_X + PIER.x) / 2, y, WATERFRONT - 0.9),
				STEEL,
				Enum.Material.Metal
			)
		end
	end
end

-- Buildings -----------------------------------------------------------------------------------

local function rows(map: Instance)
	-- South side of Tram Road.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = 0,
		z0 = -HALF_Z,
		z1 = ROAD[1],
		fronts = { "N" },
		shopFaces = { "N" },
		first = true,
		floors = { 5, 7 },
		widths = { 10, 16 },
		seed = 600,
		style = TONG_LAU,
		walls = WALLS,
		onBlock = neonFront(map, 1, 9),
	})
	-- Between the road and the wet market street.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -HALL.x,
		z0 = ROAD[2],
		z1 = MARKET_STREET[1],
		fronts = { "S", "N" },
		shopFaces = { "S", "N" },
		first = true,
		last = true,
		floors = { 4, 6 },
		widths = { 10, 16 },
		seed = 610,
		houses = { { from = -46, to = -20, solidFloors = 2 } },
		style = TONG_LAU,
		walls = WALLS,
		onBlock = neonFront(map, -1, 9),
	}, { { -100, -91 }, { -58, -46 } })
	-- Between the wet market street and the night market.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -HALL.x,
		z0 = MARKET_STREET[2],
		z1 = NIGHT_STREET[1],
		fronts = { "S", "N" },
		shopFaces = { "S", "N" },
		first = true,
		last = true,
		floors = { 4, 6 },
		widths = { 10, 16 },
		seed = 620,
		houses = { { from = -72, to = -46 } },
		style = BACK,
		walls = WALLS,
		onBlock = neonFront(map, 1, 6.5),
	}, { { -84, -75 }, { -38, -29 } })
	-- Between the night market and the promenade.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -SQUARE.x,
		z0 = NIGHT_STREET[2],
		z1 = PROMENADE,
		fronts = { "S", "N" },
		shopFaces = { "S" },
		first = true,
		last = true,
		floors = { 4, 6 },
		widths = { 10, 16 },
		seed = 630,
		houses = { { from = -58, to = -32, cellar = "Side" } },
		style = BACK,
		walls = WALLS,
		onBlock = neonFront(map, -1, 6.5),
	}, { { -70, -60 } })
	local cellarZ = (NIGHT_STREET[2] + PROMENADE) / 2
	Houses.tunnel(map, { Vector2.new(-32, cellarZ), Vector2.new(32, cellarZ) })
	CityKit.block(map, {
		name = "SquareHouse",
		min = Vector2.new(-PIER.x, NIGHT_STREET[2]),
		max = Vector2.new(PIER.x, SQUARE.z),
		floors = 5,
		color = WALLS[2].color,
		material = WALLS[2].material,
		fronts = { "S", "N", "E", "W" },
		shops = true,
		shopFaces = { "S" },
		style = TONG_LAU,
		seed = 641,
	})
end

-- The market hall: walk in from all four sides; its roof is a garden.
local function hall(map: Instance)
	local h = HALL
	local wall = h.top - 1
	local green = Color3.fromRGB(110, 146, 132)
	local mid = (MARKET_STREET[1] + MARKET_STREET[2]) / 2
	local function side(a: Vector3, b: Vector3, openings: { MapKit.Opening })
		MapKit.wall(map, "HallWall", a, b, wall, openings, green)
	end
	local inset = MapKit.WALL / 2
	side(Vector3.new(-h.x, 0, h.z0 + inset), Vector3.new(h.x, 0, h.z0 + inset), {
		{ at = 6.5, width = 8, bottom = 0, top = 9 },
		{ at = h.x * 2 - 6.5, width = 8, bottom = 0, top = 9 },
	})
	side(
		Vector3.new(-h.x, 0, h.z1 - inset),
		Vector3.new(h.x, 0, h.z1 - inset),
		{ { at = h.x, width = 12, bottom = 0, top = 9 } }
	)
	for _, sx in { -1, 1 } do
		side(Vector3.new(sx * (h.x - inset), 0, h.z0), Vector3.new(sx * (h.x - inset), 0, h.z1), {
			{ at = mid - h.z0, width = 12, bottom = 0, top = 9 },
			{ at = 8, width = 5, bottom = 3.4, top = 8 },
			{ at = h.z1 - h.z0 - 9, width = 5, bottom = 3.4, top = 8 },
		})
	end
	MapKit.box(
		map,
		"HallRoof",
		Vector3.new(-h.x, wall, h.z0),
		Vector3.new(h.x, h.top, h.z1),
		CONCRETE,
		Enum.Material.Concrete
	)
	-- The cold store in the middle closes the view along the market street.
	MapKit.box(
		map,
		"ColdStore",
		Vector3.new(-5, 0, MARKET_STREET[1] - 6),
		Vector3.new(5, wall, MARKET_STREET[2] + 6),
		Color3.fromRGB(206, 214, 212),
		Enum.Material.CeramicTiles
	)
	for _, sx in { -1, 1 } do
		CityKit.sign(
			map,
			CFrame.lookAt(Vector3.new(sx * 5.2, 7.6, mid), Vector3.new(sx * 20, 7.6, mid)),
			Vector2.new(12, 3),
			{ text = "街市", sub = "WET MARKET" },
			SIGN_COLORS[1]
		)
		local rand = CityKit.random(650 + sx)
		local goods = {
			Color3.fromRGB(220, 90, 60),
			Color3.fromRGB(110, 170, 70),
			Color3.fromRGB(240, 190, 80),
			Color3.fromRGB(210, 220, 224),
		}
		for _, z in { -44, -12, -2 } do
			MapKit.box(
				map,
				"HallStall",
				Vector3.new(sx * 11, 0, z - 2.6),
				Vector3.new(sx * 14, 3.2, z + 2.6),
				Color3.fromRGB(170, 184, 186),
				Enum.Material.Metal
			)
			for index = -1, 1 do
				CityKit.shaped(
					map,
					"Produce",
					"Goods",
					Vector3.new(2.4, 0.9, 1.5),
					CFrame.new(sx * 12.5, 3.6, z + index * 1.7),
					CityKit.pick(rand, goods),
					Enum.Material.Plaster
				)
			end
			-- The red lamp over every stall.
			local lamp =
				CityKit.ball(map, "RedLamp", Vector3.new(sx * 12.5, 8, z), 1.4, RED, Enum.Material.Glass)
			CityKit.decor(lamp)
			glowing(lamp)
			if z ~= -12 then
				light(lamp, Color3.fromRGB(255, 150, 110), 22, 1.5)
			end
		end
	end
end

-- The hall's roof: parapet, shacks, tanks, plants and two great signs; the
-- footbridge arrives from the south, two stairs go down to the north.
local function roofGarden(map: Instance)
	local h = HALL
	local y = h.top
	local function rail(x0: number, z0: number, x1: number, z1: number)
		MapKit.box(
			map,
			"RoofParapet",
			Vector3.new(x0, y, z0),
			Vector3.new(x1, y + 2.6, z1),
			CONCRETE,
			Enum.Material.Concrete
		)
	end
	local stair = { ROOF_STAIR_X - 3, ROOF_STAIR_X + 3 }
	rail(-stair[1], h.z1 - 0.8, stair[1], h.z1)
	MapKit.box(
		map,
		"RoofShack",
		Vector3.new(-6, y, -30),
		Vector3.new(6, y + 8, -18),
		Color3.fromRGB(120, 150, 150),
		Enum.Material.CorrodedMetal
	)
	for _, sx in { -1, 1 } do
		local function X(x: number): number
			return sx * x
		end
		rail(X(FOOTBRIDGE_X), h.z0, X(h.x), h.z0 + 0.8)
		rail(X(h.x - 0.8), h.z0, X(h.x), h.z1)
		rail(X(stair[2]), h.z1 - 0.8, X(h.x), h.z1)
		local run = y * MapKit.STEP_RUN
		MapKit.stairs(
			map,
			"RoofStairs",
			Vector3.new(X(ROOF_STAIR_X), 0, h.z1 + run),
			Vector3.new(X(ROOF_STAIR_X), y, h.z1),
			6,
			CONCRETE
		)
		CityKit.tank(map, Vector3.new(X(13), y, -42), 4, 5, Color3.fromRGB(150, 156, 160))
		for _, spot in { Vector3.new(14, y, -10), Vector3.new(9, y, -2), Vector3.new(14, y, -30) } do
			MapKit.box(
				map,
				"RoofPlanter",
				Vector3.new(X(spot.X) - 2.4, y, spot.Z - 1),
				Vector3.new(X(spot.X) + 2.4, y + 2.6, spot.Z + 1),
				Color3.fromRGB(150, 80, 60),
				Enum.Material.Brick
			)
			CityKit.decor(
				MapKit.box(
					map,
					"PlanterLeaves",
					Vector3.new(X(spot.X) - 2.2, y + 2.6, spot.Z - 0.8),
					Vector3.new(X(spot.X) + 2.2, y + 3.8, spot.Z + 0.8),
					CityKit.LEAVES,
					Enum.Material.LeafyGrass
				)
			)
		end
	end
	for _, sign in
		{
			{ z = h.z0 + 0.6, face = -1, text = "海港街市", sub = "HARBOUR MARKET", colors = NEON[2] },
			{ z = h.z1 - 0.6, face = 1, text = "夜市", sub = "NIGHT MARKET", colors = NEON[1] },
		}
	do
		local at = Vector3.new(0, y + 13, sign.z)
		CityKit.sign(
			map,
			CFrame.lookAt(at, at + Vector3.new(0, 0, sign.face)),
			Vector2.new(24, 6),
			{ text = sign.text, sub = sign.sub },
			sign.colors
		)
		for _, dy in { -3.2, 3.2 } do
			glowing(
				CityKit.detail(
					map,
					"NeonEdge",
					Vector3.new(24.4, 0.3, 0.5),
					CFrame.new(at + Vector3.new(0, dy, 0)),
					sign.colors.fg,
					Enum.Material.Glass
				)
			)
		end
		for _, x in { -11, 11 } do
			CityKit.detail(
				map,
				"SignLeg",
				Vector3.new(0.5, 10, 0.5),
				CFrame.new(x, y + 5, sign.z),
				STEEL,
				Enum.Material.Metal
			)
		end
	end
end

-- Tram Road --------------------------------------------------------------------------------------

local function footbridge(map: Instance)
	local top = HALL.top
	local x = FOOTBRIDGE_X
	local run = top * MapKit.STEP_RUN
	MapKit.box(
		map,
		"FootbridgeDeck",
		Vector3.new(-x, top - 1, ROAD[1]),
		Vector3.new(x, top, ROAD[2]),
		CONCRETE,
		Enum.Material.Concrete
	)
	MapKit.box(
		map,
		"FootbridgePier",
		Vector3.new(-1, 0, -67),
		Vector3.new(1, top - 1, -65),
		CONCRETE,
		Enum.Material.Concrete
	)
	for _, sx in { -1, 1 } do
		MapKit.stairs(
			map,
			"FootbridgeStairs",
			Vector3.new(sx * (x + run), 0, ROAD[1] + 3),
			Vector3.new(sx * x, top, ROAD[1] + 3),
			6,
			CONCRETE
		)
		MapKit.box(
			map,
			"FootbridgeRail",
			Vector3.new(sx * (x - 0.6), top, ROAD[1] + 6),
			Vector3.new(sx * x, top + 2.8, ROAD[2]),
			TRAM_GREEN,
			Enum.Material.Metal
		)
		-- Lit adverts-that-are-not: a red band along each side.
		glowing(
			CityKit.detail(
				map,
				"FootbridgeLight",
				Vector3.new(0.2, 0.4, ROAD[2] - ROAD[1] - 7),
				CFrame.new(sx * (x + 0.1), top - 0.5, (ROAD[1] + ROAD[2]) / 2 + 3),
				Color3.fromRGB(70, 240, 210),
				Enum.Material.Glass
			)
		)
	end
end

-- A double-decker tram stopped along x, centred on (x, z).
local function tram(map: Instance, x: number, z: number, color: Color3, seed: number)
	local rand = CityKit.random(seed)
	local length, width = 28, 6.4
	local function slab(name: string, y0: number, y1: number, grow: number, tint: Color3)
		MapKit.box(
			map,
			name,
			Vector3.new(x - length / 2 - grow, y0, z - width / 2 - grow),
			Vector3.new(x + length / 2 + grow, y1, z + width / 2 + grow),
			tint,
			Enum.Material.SmoothPlastic
		)
	end
	slab("TramBody", 0.1, 7, 0, color)
	slab("TramUpper", 7, 13.4, 0, color)
	slab("TramBand", 6.6, 7.4, 0.12, CREAM)
	slab("TramRoof", 13.4, 14, 0.2, CREAM)
	for _, side in { -1, 1 } do
		for _, y in { 4.9, 10.8 } do
			for index = 0, 4 do
				local pane = CityKit.detail(
					map,
					"TramWindow",
					Vector3.new(4.4, 2.6, 0.2),
					CFrame.new(x + (index - 2) * 5.2, y, z + side * (width / 2 + 0.06)),
					CityKit.WINDOW_DAY,
					Enum.Material.Glass
				)
				CityKit.glow(pane, rand, { Color3.fromRGB(222, 196, 140) })
			end
		end
		CityKit.sign(
			map,
			CFrame.lookAt(
				Vector3.new(x + side * (length / 2 + 0.1), 8.2, z),
				Vector3.new(x + side * (length / 2 + 9), 8.2, z)
			),
			Vector2.new(4.6, 1.3),
			{ text = "海旁 HARBOUR" },
			SIGN_COLORS[4]
		)
		for _, dz in { -2.2, 2.2 } do
			local lamp = CityKit.detail(
				map,
				"TramLamp",
				Vector3.new(0.2, 0.7, 0.7),
				CFrame.new(x + side * (length / 2 + 0.1), 1.9, z + dz),
				Color3.fromRGB(255, 240, 200),
				Enum.Material.Glass
			)
			glowing(lamp)
		end
	end
end

-- The green-and-cream public light bus.
local function minibus(map: Instance, x: number, z: number, length: number)
	MapKit.box(
		map,
		"MinibusBody",
		Vector3.new(x - length / 2, 0.8, z - 3),
		Vector3.new(x + length / 2, 6.6, z + 3),
		CREAM,
		Enum.Material.SmoothPlastic
	)
	MapKit.box(
		map,
		"MinibusRoof",
		Vector3.new(x - length / 2 + 0.3, 6.6, z - 2.8),
		Vector3.new(x + length / 2 - 0.3, 7.6, z + 2.8),
		TRAM_GREEN,
		Enum.Material.SmoothPlastic
	)
	for _, side in { -1, 1 } do
		CityKit.detail(
			map,
			"MinibusWindows",
			Vector3.new(length - 2, 2.2, 0.2),
			CFrame.new(x, 4.8, z + side * 3.05),
			CityKit.WINDOW_DAY,
			Enum.Material.Glass
		)
		for _, dx in { -length / 3, length / 3 } do
			local wheel = CityKit.detail(
				map,
				"Wheel",
				Vector3.new(0.8, 2.2, 2.2),
				CFrame.new(x + dx, 1.1, z + side * 2.7) * CFrame.Angles(0, math.pi / 2, 0),
				Color3.fromRGB(26, 26, 28),
				Enum.Material.SmoothPlastic
			)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
end

-- A red city taxi, its roof light lit.
local function taxi(map: Instance, base: Vector3, yaw: number)
	local frame = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw), 0)
	MapKit.part(
		map,
		"TaxiBody",
		Vector3.new(6.2, 2.8, 15),
		frame * CFrame.new(0, 2.1, 0),
		Color3.fromRGB(200, 34, 34),
		Enum.Material.SmoothPlastic
	)
	MapKit.part(
		map,
		"TaxiCabin",
		Vector3.new(5.6, 2.2, 7.4),
		frame * CFrame.new(0, 4.6, 0.6),
		CityKit.WINDOW_DAY,
		Enum.Material.Glass
	)
	CityKit.detail(
		map,
		"TaxiTop",
		Vector3.new(5.4, 0.3, 6.6),
		frame * CFrame.new(0, 5.8, 0.6),
		Color3.fromRGB(230, 232, 232),
		Enum.Material.SmoothPlastic
	)
	glowing(
		CityKit.detail(
			map,
			"TaxiSign",
			Vector3.new(1.8, 0.7, 0.6),
			frame * CFrame.new(0, 6.3, 0.6),
			Color3.fromRGB(255, 220, 110),
			Enum.Material.Glass
		)
	)
	for _, sx in { -1, 1 } do
		glowing(
			CityKit.detail(
				map,
				"Headlight",
				Vector3.new(1.2, 0.6, 0.2),
				frame * CFrame.new(sx * 2.2, 2.3, -7.55),
				Color3.fromRGB(255, 244, 214),
				Enum.Material.Glass
			)
		)
		glowing(
			CityKit.detail(
				map,
				"Taillight",
				Vector3.new(1.2, 0.5, 0.2),
				frame * CFrame.new(sx * 2.2, 2.5, 7.55),
				RED,
				Enum.Material.Glass
			)
		)
		for _, dz in { -4.6, 4.6 } do
			local wheel = CityKit.detail(
				map,
				"Wheel",
				Vector3.new(0.9, 2.2, 2.2),
				frame * CFrame.new(sx * 2.8, 1.1, dz),
				Color3.fromRGB(26, 26, 28),
				Enum.Material.SmoothPlastic
			)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
end

local function tramRoad(map: Instance)
	footbridge(map)
	tram(map, -20, -68.5, TRAM_GREEN, 701)
	tram(map, 20, -63.5, Color3.fromRGB(150, 40, 44), 702)
	minibus(map, 0, -57.4, 15)
	for i, sx in { -1, 1 } do
		local near = if sx < 0 then -60 else -72
		taxi(map, Vector3.new(sx * 58, 0.05, near), 90 * sx)
		taxi(map, Vector3.new(sx * 94, 0.05, -132 - near), -90 * sx)
		MapKit.car(
			map,
			if i == 1 then "BoxVan" else "CarGordw",
			Vector3.new(sx * 78, 0.05, near + sx * 0.5),
			90
		)
		for _, x in { 108, 84, 48 } do
			local head = MapKit.lamp(
				map,
				Vector3.new(sx * x, 0, if x == 84 then ROAD[2] - 1.4 else ROAD[1] + 1.4),
				Color3.fromRGB(255, 226, 190),
				13,
				30
			)
			head.Name = "RoadLampHead"
		end
		-- Overhead tram wires.
		for _, z in { -68.5, -63.5 } do
			CityProps.wire(map, Vector3.new(sx * HALF_X, 19, z), Vector3.new(0, 19, z), 0.4)
		end
		MapKit.prop(map, "Dumpster", Vector3.new(sx * 95.5, 0, -48), 90)
		MapKit.prop(map, "Pallet", Vector3.new(sx * 48.5, 0, -34), 0)
	end
end

-- Markets ----------------------------------------------------------------------------------------

local function wetMarket(map: Instance)
	local goods = {
		Color3.fromRGB(110, 170, 70),
		Color3.fromRGB(220, 90, 60),
		Color3.fromRGB(240, 190, 80),
		Color3.fromRGB(230, 236, 238),
	}
	for i, sx in { -1, 1 } do
		local rand = CityKit.random(720 + i)
		for index, x in { 104, 86, 68, 40, 28 } do
			local south = index % 2 == 1
			local z = if south then MARKET_STREET[1] + 2.6 else MARKET_STREET[2] - 2.6
			CityProps.stall(
				map,
				Vector3.new(sx * x, 0, z),
				if south then 180 else 0,
				if index % 3 == 0 then Color3.fromRGB(30, 110, 90) else Color3.fromRGB(180, 40, 40),
				goods,
				rand
			)
			local lamp =
				CityKit.ball(map, "RedLamp", Vector3.new(sx * x, 6.4, z), 1.2, RED, Enum.Material.Glass)
			CityKit.decor(lamp)
			glowing(lamp)
			if index % 2 == 1 then
				light(lamp, Color3.fromRGB(255, 150, 110), 24, 1.6)
			end
		end
		for x = 32, 108, 19 do
			CityProps.lanterns(
				map,
				Vector3.new(sx * x, 14, MARKET_STREET[1]),
				Vector3.new(sx * (x + 5), 14, MARKET_STREET[2]),
				3,
				0.8,
				{ RED, Color3.fromRGB(255, 140, 60) },
				rand
			)
		end
		MapKit.cover(map, "Crates", Vector3.new(sx * 54, 0, -20), Vector3.new(4, 3.4, 3), MapKit.WOOD, 8)
	end
end

-- An open-air kitchen: a steel counter, a lit menu and folding tables.
local function kitchen(map: Instance, base: Vector3, sx: number, seed: number)
	local rand = CityKit.random(seed)
	MapKit.box(
		map,
		"KitchenCounter",
		base + Vector3.new(-4, 0, -1.4),
		base + Vector3.new(4, 3.4, 1.4),
		Color3.fromRGB(176, 184, 186),
		Enum.Material.Metal
	)
	CityKit.detail(
		map,
		"KitchenCanopy",
		Vector3.new(10, 0.3, 6),
		CFrame.new(base + Vector3.new(0, 9, 0)) * CFrame.Angles(math.rad(6), 0, 0),
		if sx < 0 then Color3.fromRGB(30, 120, 90) else Color3.fromRGB(190, 50, 50),
		Enum.Material.Leather
	)
	for _, dx in { -4.6, 4.6 } do
		CityKit.detail(
			map,
			"KitchenPole",
			Vector3.new(0.25, 9, 0.25),
			CFrame.new(base + Vector3.new(dx, 4.5, 1.2)),
			STEEL,
			Enum.Material.Metal
		)
	end
	CityKit.sign(
		map,
		CFrame.lookAt(base + Vector3.new(0, 7.4, -1.6), base + Vector3.new(0, 7.4, -9)),
		Vector2.new(7, 1.8),
		{ text = "大排檔", sub = "STREET KITCHEN" },
		CityKit.pick(rand, SIGN_COLORS)
	)
	local bulb = CityKit.ball(map, "Bulb", base + Vector3.new(0, 7.8, 0), 0.9, BULB, Enum.Material.Glass)
	CityKit.decor(bulb)
	glowing(bulb)
	light(bulb, BULB, 24, 1.5)
end

local function foldingTable(map: Instance, base: Vector3, color: Color3)
	CityKit.column(map, "FoldingTable", base, 2.8, 3.6, color, Enum.Material.SmoothPlastic)
	for _, offset in { Vector3.new(2.6, 0, 0.6), Vector3.new(-2.4, 0, 1), Vector3.new(0.4, 0, -2.6) } do
		CityKit.decor(CityKit.column(map, "Stool", base + offset, 1.5, 1.2, RED, Enum.Material.SmoothPlastic))
	end
end

local function nightMarket(map: Instance)
	local z0, z1 = NIGHT_STREET[1], NIGHT_STREET[2]
	-- A delivery truck closes the last gap in the street's long view.
	MapKit.box(
		map,
		"TruckCargo",
		Vector3.new(-3.6, 1, z1 - 6.4),
		Vector3.new(5, 9, z1 - 0.2),
		Color3.fromRGB(60, 90, 140),
		Enum.Material.Metal
	)
	MapKit.box(
		map,
		"TruckCab",
		Vector3.new(-7.4, 0.8, z1 - 6),
		Vector3.new(-3.6, 6.6, z1 - 0.6),
		CREAM,
		Enum.Material.SmoothPlastic
	)
	for i, sx in { -1, 1 } do
		local rand = CityKit.random(740 + i)
		kitchen(map, Vector3.new(sx * 56, 0, z1 - 2.2), sx, 750 + i)
		kitchen(map, Vector3.new(sx * 92, 0, z1 - 2.2), -sx, 755 + i)
		for _, spot in
			{
				Vector3.new(50, 0, 19),
				Vector3.new(62, 0, 18),
				Vector3.new(88, 0, 19),
				Vector3.new(98, 0, 17),
			}
		do
			foldingTable(
				map,
				Vector3.new(sx * spot.X, 0, spot.Z),
				if spot.X < 70 then Color3.fromRGB(60, 110, 130) else TRAM_GREEN
			)
		end
		for _, x in { 108, 76, 44, 26 } do
			CityProps.stall(
				map,
				Vector3.new(sx * x, 0, z0 + 2.6),
				180,
				CityKit.pick(rand, TONG_LAU.awningColors :: { Color3 }),
				{ Color3.fromRGB(240, 90, 130), Color3.fromRGB(90, 190, 220), Color3.fromRGB(250, 210, 80) },
				rand
			)
		end
		-- Strings of bulbs over the whole street.
		for x = 26, 110, 14 do
			CityProps.lanterns(
				map,
				Vector3.new(sx * x, 13, z0),
				Vector3.new(sx * (x + 6), 13, z1),
				5,
				0.8,
				{ BULB, BULB, RED },
				rand
			)
		end
		MapKit.lamp(map, Vector3.new(sx * 34, 0, z1 - 1), BULB, 10, 28)
		MapKit.lamp(map, Vector3.new(sx * 74, 0, z1 - 1), BULB, 10, 28)
	end
end

-- The waterfront ------------------------------------------------------------------------------------

local function pier(map: Instance)
	local p = PIER
	MapKit.box(
		map,
		"FerryPier",
		Vector3.new(-p.x, 0, p.z),
		Vector3.new(p.x, 14, WATERFRONT + 14),
		CREAM,
		Enum.Material.Plaster
	)
	MapKit.box(
		map,
		"PierBand",
		Vector3.new(-p.x - 0.3, 9, p.z - 0.3),
		Vector3.new(p.x + 0.3, 10, WATERFRONT + 14.3),
		TRAM_GREEN,
		Enum.Material.SmoothPlastic
	)
	CityProps.gable(
		map,
		Vector2.new(-p.x - 1, p.z - 1),
		Vector2.new(p.x + 1, WATERFRONT + 15),
		14,
		5,
		Color3.fromRGB(60, 100, 92),
		Enum.Material.Metal
	)
	local at = Vector3.new(0, 11.9, p.z - 0.4)
	CityKit.sign(
		map,
		CFrame.lookAt(at, at - Vector3.new(0, 0, 1)),
		Vector2.new(20, 3),
		{ text = "渡輪碼頭  FERRY PIER" },
		NEON[3]
	)
	for _, sx in { -1, 1 } do
		for _, z in { 66, 72, 78 } do
			local pane = CityKit.detail(
				map,
				"PierWindow",
				Vector3.new(0.2, 4.4, 4),
				CFrame.new(sx * (p.x + 0.1), 5, z),
				CityKit.WINDOW_DAY,
				Enum.Material.Glass
			)
			CityKit.glow(pane, CityKit.random(760 + z))
		end
		CityKit.detail(
			map,
			"PierGate",
			Vector3.new(6, 7, 0.3),
			CFrame.new(sx * 7, 3.5, p.z - 0.1),
			STEEL,
			Enum.Material.DiamondPlate
		)
	end
end

local function clockTower(map: Instance)
	local z0, z1 = 51, 59
	local mid = (z0 + z1) / 2
	local brick = Color3.fromRGB(160, 82, 62)
	MapKit.box(map, "ClockTower", Vector3.new(-4, 0, z0), Vector3.new(4, 40, z1), brick, Enum.Material.Brick)
	for _, y in { 0, 26, 38 } do
		MapKit.box(
			map,
			"TowerBand",
			Vector3.new(-4.6, y, z0 - 0.6),
			Vector3.new(4.6, y + 2, z1 + 0.6),
			CREAM,
			Enum.Material.Limestone
		)
	end
	for _, turn in { 0, 90, 180, 270 } do
		local face = CFrame.new(0, 33, mid) * CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(4.1, 0, 0)
		local dial = CityKit.detail(
			map,
			"ClockFace",
			Vector3.new(0.3, 5.4, 5.4),
			face,
			Color3.fromRGB(250, 240, 210),
			Enum.Material.Glass
		)
		dial.Shape = Enum.PartType.Cylinder
		glowing(dial)
		for _, hand in { { angle = 40, length = 2.2 }, { angle = -80, length = 1.6 } } do
			CityKit.detail(
				map,
				"ClockHand",
				Vector3.new(0.15, hand.length, 0.3),
				face * CFrame.Angles(math.rad(hand.angle), 0, 0) * CFrame.new(0.2, hand.length / 2, 0),
				Color3.fromRGB(30, 30, 34),
				Enum.Material.SmoothPlastic
			)
		end
	end
	CityKit.column(map, "Cupola", Vector3.new(0, 40, mid), 6, 5.6, CREAM, Enum.Material.Limestone)
	CityProps.dome(map, Vector3.new(0, 46, mid), 6, TRAM_GREEN)
end

-- A junk under red sails and a ferry, out on the water.
local function boats(map: Instance)
	local x, z = -52, 128
	local hull = Color3.fromRGB(92, 56, 36)
	MapKit.box(
		map,
		"JunkHull",
		Vector3.new(x - 15, -1, z - 4),
		Vector3.new(x + 15, 3, z + 4),
		hull,
		Enum.Material.WoodPlanks
	)
	MapKit.box(
		map,
		"JunkStern",
		Vector3.new(x + 8, 3, z - 4),
		Vector3.new(x + 16, 7, z + 4),
		hull,
		Enum.Material.WoodPlanks
	)
	for _, sail in { { dx = -10, h = 17 }, { dx = 0, h = 25 }, { dx = 10, h = 14 } } do
		local width = sail.h * 0.5
		CityKit.detail(
			map,
			"JunkMast",
			Vector3.new(0.6, sail.h + 5, 0.6),
			CFrame.new(x + sail.dx, 3 + (sail.h + 5) / 2, z),
			MapKit.WOOD,
			Enum.Material.Wood
		)
		for panel = 0, 3 do
			local height = sail.h / 4
			CityKit.detail(
				map,
				"JunkSail",
				Vector3.new(width * (1 - panel * 0.14), height - 0.3, 0.3),
				CFrame.new(x + sail.dx - panel * 0.5, 6 + (panel + 0.5) * height, z - 0.6),
				Color3.fromRGB(122, 30, 26),
				Enum.Material.SmoothPlastic
			)
		end
		-- Lamps along the rail light the sails from below.
		local lamp =
			CityKit.ball(map, "JunkLamp", Vector3.new(x + sail.dx, 5, z - 4.6), 1, BULB, Enum.Material.Glass)
		CityKit.decor(lamp)
		glowing(lamp)
		light(lamp, Color3.fromRGB(255, 170, 110), 30, 1.6)
	end
	local fx, fz = 62, 142
	MapKit.box(
		map,
		"FerryHull",
		Vector3.new(fx - 20, -1, fz - 5),
		Vector3.new(fx + 20, 4, fz + 5),
		TRAM_GREEN,
		Enum.Material.SmoothPlastic
	)
	MapKit.box(
		map,
		"FerryDeck",
		Vector3.new(fx - 16, 4, fz - 4.4),
		Vector3.new(fx + 16, 11, fz + 4.4),
		CREAM,
		Enum.Material.SmoothPlastic
	)
	CityKit.column(map, "FerryFunnel", Vector3.new(fx, 11, fz), 5, 3, STEEL, Enum.Material.Metal)
	for index = -3, 3 do
		local pane = CityKit.detail(
			map,
			"FerryWindow",
			Vector3.new(3, 2.6, 0.2),
			CFrame.new(fx + index * 4.4, 8, fz - 4.5),
			CityKit.WINDOW_DAY,
			Enum.Material.Glass
		)
		CityKit.glow(pane, CityKit.random(770 + index), { Color3.fromRGB(222, 190, 120) })
	end
end

local function promenade(map: Instance)
	pier(map)
	clockTower(map)
	boats(map)
	for i, sx in { -1, 1 } do
		local rand = CityKit.random(780 + i)
		for _, x in { 104, 80, 56, 34 } do
			MapKit.box(
				map,
				"PlanterBox",
				Vector3.new(sx * x - 3.4, 0, 68),
				Vector3.new(sx * x + 3.4, 2.4, 71),
				CONCRETE,
				Enum.Material.Concrete
			)
			CityProps.palm(map, Vector3.new(sx * x, 2.4, 69.5), 12, rand)
		end
		for _, x in { 92, 68, 45, 24 } do
			MapKit.lamp(map, Vector3.new(sx * x, 0, 77), Color3.fromRGB(200, 236, 240), 11, 30)
		end
		taxi(map, Vector3.new(sx * 90, 0, 60), 90 * sx)
		MapKit.car(map, "CarArti", Vector3.new(sx * 46, 0, 60), 90)
		kitchen(map, Vector3.new(sx * 19, 0, 47.4), sx, 790 + i)
		MapKit.cover(map, "Crates", Vector3.new(sx * 66, 0, 75), Vector3.new(4, 3.4, 4), MapKit.WOOD, 10)
	end
end

-- The city beyond ----------------------------------------------------------------------------------

-- Across the water: a wall of lit towers, their edges in neon.
local function farShore(map: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "FarShore"
	folder.Parent = map
	local rand = CityKit.random(8801)
	local edges = {
		Color3.fromRGB(70, 240, 210),
		Color3.fromRGB(255, 80, 130),
		Color3.fromRGB(110, 170, 255),
		Color3.fromRGB(255, 190, 70),
	}
	MapKit.box(
		folder,
		"FarBank",
		Vector3.new(-420, -2, 296),
		Vector3.new(420, 1, 420),
		CONCRETE,
		Enum.Material.Concrete
	).CanQuery =
		false
	local x = -390
	while x < 390 do
		local width = 18 + rand() * 16
		local tall = 1 - math.abs(x) / 620
		local height = (60 + rand() * 120) * tall + 20
		local z = 310 + rand() * 50
		local tower = MapKit.box(
			folder,
			"Tower",
			Vector3.new(x, 0, z),
			Vector3.new(x + width, height, z + 22),
			Color3.fromRGB(40, 56, 70):Lerp(Color3.fromRGB(80, 96, 110), rand()),
			Enum.Material.Glass
		)
		CityKit.decor(tower)
		for level = 1, math.floor(height / 14) do
			local strip = CityKit.detail(
				folder,
				"TowerWindows",
				Vector3.new(width * (0.5 + rand() * 0.4), 3, 0.4),
				CFrame.new(x + width / 2, level * 14 - 5, z - 0.3),
				CityKit.WINDOW_DAY,
				Enum.Material.Glass
			)
			CityKit.glow(strip, rand, LIT)
		end
		if rand() < 0.6 then
			local color = CityKit.pick(rand, edges)
			for _, side in { 0.4, width - 0.4 } do
				glowing(
					CityKit.detail(
						folder,
						"TowerEdge",
						Vector3.new(0.8, height, 0.4),
						CFrame.new(x + side, height / 2, z - 0.4),
						color,
						Enum.Material.Glass
					)
				)
			end
			glowing(
				CityKit.detail(
					folder,
					"TowerCrown",
					Vector3.new(width, 1.4, 0.4),
					CFrame.new(x + width / 2, height, z - 0.4),
					color,
					Enum.Material.Glass
				)
			)
		end
		-- Its light lying on the water.
		local streak = CityKit.detail(
			folder,
			"WaterGlow",
			Vector3.new(width * 0.5, 0.05, 70 + rand() * 60),
			CFrame.new(x + width / 2, -0.25, 230),
			CityKit.pick(rand, edges),
			Enum.Material.Glass
		)
		streak.Transparency = 0.93
		glowing(streak)
		x += width + 4 + rand() * 6
	end
end

function JadeHarbour.build(map: Model)
	ground(map)
	rows(map)
	hall(map)
	roofGarden(map)
	tramRoad(map)
	wetMarket(map)
	nightMarket(map)
	promenade(map)
	farShore(map)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 6607, {
		Color3.fromRGB(120, 134, 134),
		Color3.fromRGB(150, 136, 124),
		Color3.fromRGB(96, 112, 122),
	}, Enum.Material.Concrete, NumberRange.new(64, 104), { "N" })
	CityRows.spawns(map, SPAWN_X, 0, { -90, -64, -42, -6, 18, 50 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, WATERFRONT), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), Color3.fromRGB(60, 66, 70), Enum.Material.Pavement)
	MapKit.menuShot(map, 1, Vector3.new(-64, 8, -68), Vector3.new(0, 15, -66))
	MapKit.menuShot(map, 2, Vector3.new(67, 18, 58), Vector3.new(64, 14, 105))
	MapKit.menuShot(map, 3, Vector3.new(-84, 6, 14), Vector3.new(-20, 9, 18))
end

return JadeHarbour
