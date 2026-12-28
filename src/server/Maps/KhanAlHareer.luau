--!strict
-- Khan al-Hareer (docs/CITY_MAPS_DESIGN.md, map 3): the old city of
-- Aleppo, Syria, on a working market morning (no ruins, no sides). Limestone
-- houses with wooden shutters and enclosed balconies, a vaulted souq, a
-- caravanserai, and the citadel rising beyond the south edge. Lanes:
--   * the plaza street under the citadel (south, ground level): cafés,
--     carts, carpets and a clock tower in the middle: long range, broken at the
--     centre so it never runs spawn to spawn;
--   * the souq (close): a vaulted lane of small shuttered shops that kinks
--     a full lane-width twice, lit by shafts through the vault;
--   * the khan (medium): an arcaded courtyard with a gallery all round its
--     upper floor, reached by two stairs; the middle street and two side
--     lanes lead in through its gates.
-- Over the usual 800 lines on purpose: one place, read top to bottom.

local CityKit = require(script.Parent.CityKit)
local CityLandmarks = require(script.Parent.CityLandmarks)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)
local Vehicles = require(script.Parent.Vehicles)

local KhanAlHareer = {}

KhanAlHareer.id = "KhanAlHareer"
KhanAlHareer.displayName = "Khan al-Hareer"
KhanAlHareer.city = "Aleppo, Syria"
-- Morning: low golden sun, dusty haze, long shadows across the plaza.
KhanAlHareer.lighting = {
	clockTime = 8.3,
	brightness = 2.6,
	outdoorAmbient = Color3.fromRGB(150, 138, 120),
	colorShiftTop = Color3.fromRGB(255, 226, 180),
	atmosphereDensity = 0.36,
	atmosphereHaze = 2,
	atmosphereColor = Color3.fromRGB(236, 214, 178),
	atmosphereDecay = Color3.fromRGB(190, 160, 120),
	grade = { brightness = 0.02, contrast = 0.1, saturation = 0.08, tint = Color3.fromRGB(255, 240, 218) },
	bloom = { intensity = 0.5, size = 26, threshold = 1.8 },
	sunRays = { intensity = 0.12, spread = 0.6 },
	ambient = Color3.fromRGB(110, 100, 88),
	clouds = { cover = 0.25, density = 0.4, color = Color3.fromRGB(255, 244, 228) },
} :: MapKit.Lighting

type Span = { x0: number, x1: number, s: number, n: number }

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local PLAZA_Z1 = -70 -- the plaza street runs from the south edge to here
local MIDDLE_Z0, MIDDLE_Z1 = -2, 8 -- the middle street
local KHAN_X = 32 -- the khan: |x| < KHAN_X, KHAN_Z0..KHAN_Z1
local KHAN_Z0, KHAN_Z1 = 8, 64
local COURT_X = 22 -- its open courtyard: |x| < COURT_X, COURT_Z0..COURT_Z1
local COURT_Z0, COURT_Z1 = 18, 54
local WEST_LANE: CityRows.Range = { 40, 48 } -- yard to the khan's west gate
local EAST_LANE: CityRows.Range = { 24, 32 } -- yard to its east gate
local GALLERY_Y = 12
local KHAN_TOP = 24
local VAULT_Y = 14 -- underside of the souq vault

-- The souq lane, west to east, with its south and north building lines.
local SOUQ: { Span } = {
	{ x0 = -EDGE_X, x1 = -64, s = -44, n = -36 },
	{ x0 = -64, x1 = -52, s = -44, n = -28 },
	{ x0 = -52, x1 = -12, s = -36, n = -28 },
	{ x0 = -12, x1 = 12, s = -44, n = -28 },
	{ x0 = 12, x1 = 52, s = -36, n = -28 },
	{ x0 = 52, x1 = 64, s = -44, n = -28 },
	{ x0 = 64, x1 = EDGE_X, s = -44, n = -36 },
}
local PLAZA_CUTS: { CityRows.Range } = { { -90, -82 }, { -4, 4 }, { 82, 90 } } -- plaza to souq
local MIDDLE_CUTS: { CityRows.Range } = { { -96, -88 }, { -12, 12 }, { 88, 96 } } -- souq to middle street

-- Houses players can go into; rows take the ones that lie in them.
local PLAZA_HOUSES: { CityRows.OpenHouse } = { { from = -46, to = -20 }, { from = 20, to = 46 } }
local SOUQ_HOUSES: { CityRows.OpenHouse } = { { from = -88, to = -64 }, { from = 64, to = 88 } }
-- The two cellars; the lanes behind the khan are not opposite each other.
local KHAN_WEST: CityRows.OpenHouse = { from = -60, to = -34, cellar = "Side", plan = "Hall" }
local KHAN_EAST: CityRows.OpenHouse = { from = 34, to = 60, depth = 32, cellar = "Side", plan = "Hall" }

local STONE = Color3.fromRGB(214, 200, 170)
local CYPRESS = Color3.fromRGB(58, 84, 52)
local CARPETS = {
	Color3.fromRGB(140, 34, 40),
	Color3.fromRGB(30, 62, 104),
	Color3.fromRGB(176, 96, 40),
	Color3.fromRGB(44, 92, 80),
}
local SAILS = {
	Color3.fromRGB(190, 64, 50),
	Color3.fromRGB(236, 220, 180),
	Color3.fromRGB(46, 124, 124),
	Color3.fromRGB(222, 160, 60),
}
local PAVING = Color3.fromRGB(176, 164, 140)
local WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(214, 200, 170), material = Enum.Material.Limestone },
	{ color = Color3.fromRGB(200, 184, 150), material = Enum.Material.Limestone },
	{ color = Color3.fromRGB(226, 214, 186), material = Enum.Material.Limestone },
	{ color = Color3.fromRGB(190, 170, 136), material = Enum.Material.Sandstone },
	{ color = Color3.fromRGB(220, 206, 178), material = Enum.Material.Plaster },
}
-- Arabic with English beneath: what is sold, never a brand.
local SIGNS: { CityKit.SignText } = {
	{ text = "صابون", sub = "SOAP" },
	{ text = "توابل", sub = "SPICES" },
	{ text = "قهوة", sub = "COFFEE" },
	{ text = "حلويات", sub = "SWEETS" },
	{ text = "أقمشة", sub = "CLOTH" },
	{ text = "حرير", sub = "SILK" },
	{ text = "عطور", sub = "PERFUMES" },
	{ text = "مكسرات", sub = "NUTS" },
	{ text = "خبز", sub = "BREAD" },
	{ text = "نحاس", sub = "COPPER" },
	{ text = "سجاد", sub = "CARPETS" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(30, 70, 60), fg = Color3.fromRGB(240, 220, 160) },
	{ bg = Color3.fromRGB(240, 232, 210), fg = Color3.fromRGB(110, 40, 30) },
	{ bg = Color3.fromRGB(110, 30, 30), fg = Color3.fromRGB(250, 236, 200) },
	{ bg = Color3.fromRGB(30, 50, 90), fg = Color3.fromRGB(250, 250, 240) },
}
local SHUTTERS = {
	Color3.fromRGB(70, 110, 90),
	Color3.fromRGB(60, 90, 120),
	Color3.fromRGB(120, 84, 56),
	Color3.fromRGB(90, 70, 56),
}
local ALEPPO: CityKit.Style = {
	floorHeight = 11,
	windowWidth = 2.6,
	windowHeight = 4.6,
	windowSpacing = 6,
	frame = Color3.fromRGB(236, 226, 204),
	shutters = SHUTTERS,
	shutterChance = 0.45,
	bars = Color3.fromRGB(50, 46, 44),
	barsChance = 0.4,
	balcony = "Jharokha",
	balconyColor = Color3.fromRGB(110, 76, 50),
	balconyChance = 0.18,
	band = Color3.fromRGB(196, 180, 148),
	bandFloors = 1,
	shopColors = {
		Color3.fromRGB(96, 160, 150),
		Color3.fromRGB(70, 130, 170),
		Color3.fromRGB(190, 140, 80),
		Color3.fromRGB(150, 170, 130),
	},
	openShopChance = 0.6,
	shopLightChance = 0.1,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(200, 70, 50), Color3.fromRGB(230, 200, 140), Color3.fromRGB(60, 110, 90) },
	awningChance = 0.4,
	awningDepth = 2.4,
	acChance = 0.12,
	tankColor = Color3.fromRGB(220, 220, 214),
	tankChance = 0.35,
	litChance = 0.4,
	font = Enum.Font.GothamBold,
}
-- Fronts under the souq vault: no balconies or awnings to hit the vault.
local SOUQ_STYLE: CityKit.Style = table.clone(ALEPPO)
SOUQ_STYLE.balconyChance = 0
SOUQ_STYLE.awningChance = 0
SOUQ_STYLE.acChance = 0
SOUQ_STYLE.openShopChance = 0.7
-- Walls along the quieter lanes: fewer openings.
local BACK: CityKit.Style = table.clone(ALEPPO)
BACK.windowSpacing = 8
BACK.barsChance = 0.2
BACK.balconyChance = 0.08
BACK.acChance = 0.05

local function row(map: Model, spec: { [string]: any }, cuts: { CityRows.Range }?)
	local full: CityRows.RowSpec = {
		x0 = spec.x0,
		x1 = spec.x1,
		z0 = spec.z0,
		z1 = spec.z1,
		axis = spec.axis,
		fronts = spec.fronts,
		shopFaces = spec.shopFaces,
		first = spec.first,
		last = spec.last,
		floors = spec.floors,
		widths = spec.widths,
		seed = spec.seed,
		style = spec.style or ALEPPO,
		walls = WALLS,
		houses = spec.houses,
	}
	CityRows.cutRow(map, full, cuts or {})
end

-- Ground ------------------------------------------------------------------------

local function ground(map: Model)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		PAVING,
		Enum.Material.Limestone
	)
	CityRows.ground(
		map,
		"Plaza",
		-HALF_X,
		-HALF_Z,
		HALF_X,
		PLAZA_Z1,
		0.1,
		Color3.fromRGB(196, 184, 158),
		Enum.Material.Cobblestone
	)
	for _, span in SOUQ do
		CityRows.ground(
			map,
			"SouqFloor",
			span.x0,
			span.s,
			span.x1,
			span.n,
			0.06,
			Color3.fromRGB(150, 140, 122),
			Enum.Material.Slate
		)
	end
	CityRows.ground(
		map,
		"MiddleStreet",
		-HALF_X,
		MIDDLE_Z0,
		HALF_X,
		MIDDLE_Z1,
		0.06,
		Color3.fromRGB(168, 156, 132),
		Enum.Material.Cobblestone
	)
	CityRows.ground(
		map,
		"Courtyard",
		-COURT_X,
		COURT_Z0,
		COURT_X,
		COURT_Z1,
		0.08,
		Color3.fromRGB(222, 212, 190),
		Enum.Material.Marble
	)
end

-- The souq --------------------------------------------------------------------

-- A hanging lantern on a chain; `lit` ones cast real light at dusk and night.
local function lantern(map: Model, at: Vector3, lit: boolean)
	CityKit.detail(
		map,
		"LanternChain",
		Vector3.new(0.12, 2, 0.12),
		CFrame.new(at + Vector3.new(0, 1.6, 0)),
		CityKit.WIRE,
		Enum.Material.Metal
	)
	local glass = CityKit.detail(
		map,
		"Lantern",
		Vector3.new(1.2, 1.6, 1.2),
		CFrame.new(at),
		Color3.fromRGB(255, 196, 120),
		Enum.Material.Glass
	)
	glass:SetAttribute("LampGlow", true)
	if lit then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 196, 130)
		light.Range = 18
		light.Brightness = 1.4
		light.Shadows = false
		light:SetAttribute("PropLight", true)
		light.Parent = glass
	end
end

-- The vault over each span: stone bays with a light shaft every third bay,
-- transverse ribs, and lanterns hanging between.
local function souqVault(map: Model)
	local bay = 6
	local count = 0
	for _, span in SOUQ do
		local width = span.n - span.s
		local x = span.x0
		local index = 0
		while x < span.x1 - 0.5 do
			local length = math.min(bay, span.x1 - x)
			index += 1
			local shaft = index % 3 == 0
			if not shaft then
				MapKit.box(
					map,
					"Vault",
					Vector3.new(x, VAULT_Y, span.s),
					Vector3.new(x + length, VAULT_Y + 1.6, span.n),
					STONE,
					Enum.Material.Limestone
				)
			end
			CityKit.detail(
				map,
				"VaultRib",
				Vector3.new(0.8, 1.2, width),
				CFrame.new(x, VAULT_Y - 0.6, (span.s + span.n) / 2),
				Color3.fromRGB(190, 174, 140),
				Enum.Material.Limestone
			)
			if index % 2 == 1 and length > 3 then
				count += 1
				lantern(
					map,
					Vector3.new(x + length / 2, VAULT_Y - 3.4, (span.s + span.n) / 2),
					count % 3 == 1
				)
			end
			x += length
		end
	end
end

local function souqRows(map: Model)
	for index, span in SOUQ do
		-- South of the lane: shops both on the plaza and in the souq.
		row(map, {
			x0 = span.x0,
			x1 = span.x1,
			z0 = PLAZA_Z1,
			z1 = span.s,
			fronts = { "S", "N" },
			shopFaces = { "S", "N" },
			floors = { 2, 3 },
			seed = 300 + index,
			houses = PLAZA_HOUSES,
			style = ALEPPO,
		}, PLAZA_CUTS)
		-- North of the lane: shops in the souq and on the middle street.
		row(map, {
			x0 = span.x0,
			x1 = span.x1,
			z0 = span.n,
			z1 = MIDDLE_Z0,
			fronts = { "S", "N" },
			shopFaces = { "S", "N" },
			floors = { 2, 3 },
			seed = 320 + index,
			houses = SOUQ_HOUSES,
			style = SOUQ_STYLE,
		}, MIDDLE_CUTS)
	end
end

-- The khan ----------------------------------------------------------------------

-- An arcade of piers along a line at height `y`, with a lintel over them.
local function arcade(map: Model, from: Vector3, to: Vector3, height: number, spacing: number)
	local flat = to - from
	local length = flat.Magnitude
	local count = math.max(1, math.floor(length / spacing + 0.5))
	local step = length / count
	local along = flat.Unit
	for i = 0, count do
		local at = from + along * (i * step)
		MapKit.part(
			map,
			"Pier",
			Vector3.new(1.4, height - 2, 1.4),
			CFrame.new(at + Vector3.new(0, (height - 2) / 2, 0)),
			STONE,
			Enum.Material.Limestone
		)
	end
	MapKit.part(
		map,
		"Lintel",
		Vector3.new(1.4, 2, length + 1.4),
		CFrame.lookAt((from + to) / 2 + Vector3.new(0, height - 1, 0), to + Vector3.new(0, height - 1, 0)),
		Color3.fromRGB(200, 186, 152),
		Enum.Material.Limestone
	)
end

local function khan(map: Model)
	local model = Instance.new("Model")
	model.Name = "Khan"
	model.Parent = map
	local x0, x1, z0, z1 = -KHAN_X, KHAN_X, KHAN_Z0, KHAN_Z1
	local gate = { width = 6, bottom = 0, top = 9 }
	local window = { width = 2.4, bottom = 5, top = 9 }
	local function windows(length: number, every: number, skip: { number }?): { any }
		local list = {}
		local at = every
		while at < length - 2 do
			local clear = true
			for _, s in skip or {} do
				if math.abs(at - s) < 6 then
					clear = false
				end
			end
			if clear then
				table.insert(
					list,
					{ at = at, width = window.width, bottom = window.bottom, top = window.top }
				)
			end
			at += every
		end
		return list
	end
	-- Ground floor: outer walls with the three gates.
	local south = windows(x1 - x0, 9, { KHAN_X })
	table.insert(south, { at = KHAN_X, width = gate.width, bottom = 0, top = gate.top })
	MapKit.wall(model, "KhanWall", Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z0), GALLERY_Y, south, STONE)
	MapKit.wall(
		model,
		"KhanWall",
		Vector3.new(x0, 0, z1),
		Vector3.new(x1, 0, z1),
		GALLERY_Y,
		windows(x1 - x0, 9),
		STONE
	)
	local westGate = (WEST_LANE[1] + WEST_LANE[2]) / 2 - z0
	local west = windows(z1 - z0, 9, { westGate })
	table.insert(west, { at = westGate, width = 8, bottom = 0, top = gate.top })
	MapKit.wall(model, "KhanWall", Vector3.new(x0, 0, z0), Vector3.new(x0, 0, z1), GALLERY_Y, west, STONE)
	local eastGate = (EAST_LANE[1] + EAST_LANE[2]) / 2 - z0
	local east = windows(z1 - z0, 9, { eastGate })
	table.insert(east, { at = eastGate, width = 8, bottom = 0, top = gate.top })
	MapKit.wall(model, "KhanWall", Vector3.new(x1, 0, z0), Vector3.new(x1, 0, z1), GALLERY_Y, east, STONE)
	-- Upper floor: windows all round.
	for _, edge in
		{
			{ Vector3.new(x0, GALLERY_Y, z0), Vector3.new(x1, GALLERY_Y, z0) },
			{ Vector3.new(x0, GALLERY_Y, z1), Vector3.new(x1, GALLERY_Y, z1) },
			{ Vector3.new(x0, GALLERY_Y, z0), Vector3.new(x0, GALLERY_Y, z1) },
			{ Vector3.new(x1, GALLERY_Y, z0), Vector3.new(x1, GALLERY_Y, z1) },
		}
	do
		MapKit.wall(
			model,
			"KhanWall",
			edge[1],
			edge[2],
			KHAN_TOP - GALLERY_Y,
			windows((edge[2] - edge[1]).Magnitude, 7),
			STONE
		)
	end
	-- The gallery floor round the courtyard, with a stair hole in the west
	-- and east wings.
	local stairRun = GALLERY_Y * MapKit.STEP_RUN
	local wx0, wx1 = x0 + 1, x0 + 5
	local ex0, ex1 = x1 - 5, x1 - 1
	local westStair = { z0 = COURT_Z0 + 2, z1 = COURT_Z0 + 2 + stairRun }
	local eastStair = { z0 = COURT_Z1 - 2 - stairRun, z1 = COURT_Z1 - 2 }
	MapKit.slab(model, "Gallery", Vector2.new(x0, z0), Vector2.new(x1, COURT_Z0), GALLERY_Y, nil, PAVING)
	MapKit.slab(model, "Gallery", Vector2.new(x0, COURT_Z1), Vector2.new(x1, z1), GALLERY_Y, nil, PAVING)
	MapKit.slab(model, "Gallery", Vector2.new(x0, COURT_Z0), Vector2.new(-COURT_X, COURT_Z1), GALLERY_Y, {
		min = Vector2.new(wx0, westStair.z0),
		max = Vector2.new(wx1, westStair.z1),
	}, PAVING)
	MapKit.slab(model, "Gallery", Vector2.new(COURT_X, COURT_Z0), Vector2.new(x1, COURT_Z1), GALLERY_Y, {
		min = Vector2.new(ex0, eastStair.z0),
		max = Vector2.new(ex1, eastStair.z1),
	}, PAVING)
	MapKit.stairs(
		model,
		"Stairs",
		Vector3.new((wx0 + wx1) / 2, 0, westStair.z0),
		Vector3.new((wx0 + wx1) / 2, GALLERY_Y, westStair.z1),
		4,
		PAVING
	)
	MapKit.stairs(
		model,
		"Stairs",
		Vector3.new((ex0 + ex1) / 2, 0, eastStair.z1),
		Vector3.new((ex0 + ex1) / 2, GALLERY_Y, eastStair.z0),
		4,
		PAVING
	)
	-- Roof over the wings.
	MapKit.slab(model, "KhanRoof", Vector2.new(x0, z0), Vector2.new(x1, COURT_Z0), KHAN_TOP, nil, STONE)
	MapKit.slab(model, "KhanRoof", Vector2.new(x0, COURT_Z1), Vector2.new(x1, z1), KHAN_TOP, nil, STONE)
	MapKit.slab(
		model,
		"KhanRoof",
		Vector2.new(x0, COURT_Z0),
		Vector2.new(-COURT_X, COURT_Z1),
		KHAN_TOP,
		nil,
		STONE
	)
	MapKit.slab(
		model,
		"KhanRoof",
		Vector2.new(COURT_X, COURT_Z0),
		Vector2.new(x1, COURT_Z1),
		KHAN_TOP,
		nil,
		STONE
	)
	-- Arcades facing the courtyard on both floors, and the gallery's
	-- balustrade between the upper piers.
	local corners = {
		Vector3.new(-COURT_X, 0, COURT_Z0),
		Vector3.new(COURT_X, 0, COURT_Z0),
		Vector3.new(COURT_X, 0, COURT_Z1),
		Vector3.new(-COURT_X, 0, COURT_Z1),
	}
	for i = 1, 4 do
		local a, b = corners[i], corners[i % 4 + 1]
		arcade(model, a, b, GALLERY_Y - 1, 5.5)
		arcade(
			model,
			a + Vector3.new(0, GALLERY_Y, 0),
			b + Vector3.new(0, GALLERY_Y, 0),
			KHAN_TOP - GALLERY_Y - 1,
			5.5
		)
		local mid = (a + b) / 2 + Vector3.new(0, GALLERY_Y + 1.5, 0)
		MapKit.part(
			model,
			"Balustrade",
			Vector3.new(0.8, 3, (b - a).Magnitude),
			CFrame.lookAt(mid, b + Vector3.new(0, GALLERY_Y + 1.5, 0)),
			Color3.fromRGB(200, 186, 152),
			Enum.Material.Limestone
		)
	end
	-- Striped ablaq stonework over the gateways and a carved portal on the
	-- middle street, wide enough to close the street's sightline.
	MapKit.box(
		model,
		"Portal",
		Vector3.new(-8, 0, 3),
		Vector3.new(-3, 18, KHAN_Z0),
		STONE,
		Enum.Material.Limestone
	)
	MapKit.box(
		model,
		"Portal",
		Vector3.new(3, 0, 3),
		Vector3.new(8, 18, KHAN_Z0),
		STONE,
		Enum.Material.Limestone
	)
	MapKit.box(
		model,
		"Portal",
		Vector3.new(-3, 10, 3),
		Vector3.new(3, 18, KHAN_Z0),
		STONE,
		Enum.Material.Limestone
	)
	for i = 0, 3 do
		CityKit.detail(
			model,
			"Ablaq",
			Vector3.new(16.2, 0.8, 5.2),
			CFrame.new(0, 11 + i * 1.8, 5.5),
			Color3.fromRGB(60, 54, 50),
			Enum.Material.Basalt
		)
	end
	CityKit.sign(
		model,
		CFrame.lookAt(Vector3.new(0, 15.6, 2.85), Vector3.new(0, 15.6, -10)),
		Vector2.new(9, 2.2),
		{ text = "خان الحرير", sub = "KHAN AL-HAREER" },
		SIGN_COLORS[1],
		Enum.Font.GothamBold,
		false
	)
	-- The courtyard: a fountain kiosk, citrus trees and the silk traders.
	local rand = CityKit.random(33)
	local cz = (COURT_Z0 + COURT_Z1) / 2
	MapKit.box(
		model,
		"Fountain",
		Vector3.new(-5, 0, cz - 5),
		Vector3.new(5, 2.4, cz + 5),
		Color3.fromRGB(230, 222, 204),
		Enum.Material.Marble
	)
	MapKit.box(
		model,
		"FountainWater",
		Vector3.new(-4.2, 2.4, cz - 4.2),
		Vector3.new(4.2, 2.5, cz + 4.2),
		MapKit.WATER,
		Enum.Material.Glass
	).CanQuery =
		false
	MapKit.part(model, "Kiosk", Vector3.new(4, 9, 4), CFrame.new(0, 6.9, cz), STONE, Enum.Material.Limestone)
	CityProps.dome(
		model,
		Vector3.new(0, 11.4, cz),
		5,
		Color3.fromRGB(110, 140, 120),
		Color3.fromRGB(220, 190, 110)
	)
	for _, spot in
		{
			Vector3.new(-14, 0, cz - 10),
			Vector3.new(14, 0, cz + 10),
			Vector3.new(-14, 0, cz + 10),
			Vector3.new(14, 0, cz - 10),
		}
	do
		CityProps.tree(model, spot, 9, 8, rand, Color3.fromRGB(70, 118, 56))
	end
	local goods = {
		Color3.fromRGB(180, 40, 60),
		Color3.fromRGB(230, 190, 60),
		Color3.fromRGB(40, 90, 160),
		Color3.fromRGB(240, 236, 226),
	}
	CityProps.stall(model, Vector3.new(-12, 0.08, COURT_Z0 + 4), 0, Color3.fromRGB(150, 40, 40), goods, rand)
	CityProps.stall(model, Vector3.new(12, 0.08, COURT_Z1 - 4), 180, Color3.fromRGB(40, 80, 130), goods, rand)
	MapKit.cover(
		model,
		"Bales",
		Vector3.new(8, 0.08, COURT_Z0 + 5),
		Vector3.new(4, 3, 3),
		Color3.fromRGB(220, 206, 176),
		10
	)
	MapKit.cover(
		model,
		"Bales",
		Vector3.new(-8, 0.08, COURT_Z1 - 5),
		Vector3.new(4, 3, 3),
		Color3.fromRGB(220, 206, 176),
		-10
	)
	for _, spot in { Vector3.new(-COURT_X + 3, 0, COURT_Z0 + 3), Vector3.new(COURT_X - 3, 0, COURT_Z1 - 3) } do
		MapKit.lamp(model, spot, Color3.fromRGB(255, 210, 150), 9, 26)
	end
	for _, spot in
		{
			Vector3.new(-27, GALLERY_Y - 2.4, 12),
			Vector3.new(27, GALLERY_Y - 2.4, 60),
			Vector3.new(0, KHAN_TOP - 3.4, 59),
		}
	do
		lantern(model, spot, true)
	end
end

-- The quarters west and east of the khan, north of the middle street.
local function northRows(map: Model)
	for _, sx in { -1, 1 } do
		local lane = if sx < 0 then WEST_LANE else EAST_LANE
		local a, b = math.min(sx * EDGE_X, sx * KHAN_X), math.max(sx * EDGE_X, sx * KHAN_X)
		local seed = if sx < 0 then 400 else 500
		row(map, {
			x0 = a,
			x1 = b,
			z0 = MIDDLE_Z1,
			z1 = lane[1],
			fronts = { "S", "N" },
			shopFaces = { "S" },
			floors = { 2, 3 },
			seed = seed + 1,
			houses = { KHAN_WEST },
		})
		row(map, {
			x0 = a,
			x1 = b,
			z0 = lane[2],
			z1 = HALF_Z,
			fronts = { "S" },
			floors = { 2, 3 },
			seed = seed + 2,
			houses = if sx > 0 then { KHAN_EAST } else nil,
			style = BACK,
		})
	end
	-- Behind the khan: plain backs seen only from its gallery.
	row(map, {
		x0 = -KHAN_X,
		x1 = KHAN_X,
		z0 = KHAN_Z1 + 6,
		z1 = HALF_Z,
		fronts = { "S" },
		floors = { 2, 3 },
		widths = { 12, 18 },
		seed = 600,
		style = BACK,
	})
	local west, east = (MIDDLE_Z1 + WEST_LANE[1]) / 2, EAST_LANE[2] + (KHAN_EAST.depth :: number) / 2
	Houses.tunnel(map, {
		Vector2.new(KHAN_WEST.to, west),
		Vector2.new(0, west),
		Vector2.new(0, east),
		Vector2.new(KHAN_EAST.from, east),
	})
	-- A narrow passage behind the khan joins the two quarters.
	CityRows.ground(
		map,
		"Passage",
		-KHAN_X,
		KHAN_Z1,
		KHAN_X,
		KHAN_Z1 + 6,
		0.06,
		Color3.fromRGB(160, 148, 124),
		Enum.Material.Cobblestone
	)
end

-- Streets -----------------------------------------------------------------------

local function plaza(map: Model)
	local rand = CityKit.random(51)
	-- The fountain kiosk (sebil) at the plaza's heart breaks the long lane.
	CityLandmarks.clockTower(map, Vector3.new(0, 0, -86), STONE)
	-- Carpets, spices, palms and cypresses down both halves of the square.
	for _, sx in { -1, 1 } do
		CityLandmarks.carpets(map, Vector3.new(sx * 14, 0.1, -88), { CARPETS[1], CARPETS[2], CARPETS[3] })
		CityLandmarks.carpets(map, Vector3.new(sx * 78, 0.1, -87), { CARPETS[4], CARPETS[1] })
		CityLandmarks.carpets(map, Vector3.new(sx * 108, 0.1, -78), { CARPETS[2], CARPETS[3] }, true)
		CityLandmarks.spices(map, Vector3.new(sx * 28, 0.1, -76), true)
		CityLandmarks.spices(map, Vector3.new(sx * 55, 0.1, -76.5), true)
		for index, x in { 36, 72, 112 } do
			CityProps.palm(map, Vector3.new(sx * x, 0.1, -96.5), 13 + index, rand)
		end
		for _, x in { 10, 24, 88 } do
			CityLandmarks.fir(map, Vector3.new(sx * x, 0.1, -98), 14, CYPRESS, { slim = true })
		end
	end
	-- Café tables, carts and parked vans.
	local red = Color3.fromRGB(150, 50, 40)
	for _, spot in
		{
			Vector3.new(-40, 0.1, -76),
			Vector3.new(-34, 0.1, -78),
			Vector3.new(36, 0.1, -76),
			Vector3.new(44, 0.1, -77),
		}
	do
		MapKit.part(
			map,
			"CafeTable",
			Vector3.new(2.4, 0.2, 2.4),
			CFrame.new(spot + Vector3.new(0, 2.4, 0)),
			red,
			Enum.Material.Metal
		)
		CityKit.detail(
			map,
			"TableLeg",
			Vector3.new(0.3, 2.3, 0.3),
			CFrame.new(spot + Vector3.new(0, 1.15, 0)),
			red,
			Enum.Material.Metal
		)
	end
	CityProps.stall(
		map,
		Vector3.new(-62, 0.1, -88),
		90,
		Color3.fromRGB(200, 70, 50),
		{ Color3.fromRGB(240, 150, 40), Color3.fromRGB(120, 160, 60) },
		rand
	)
	CityProps.stall(
		map,
		Vector3.new(62, 0.1, -88),
		-90,
		Color3.fromRGB(60, 110, 90),
		{ Color3.fromRGB(200, 60, 50), Color3.fromRGB(230, 220, 190) },
		rand
	)
	Vehicles.van(map, Vector3.new(-96, 0.1, -88), 90)
	Vehicles.car(map, Vector3.new(100, 0.1, -86), -90)
	MapKit.prop(map, "Pallet", Vector3.new(-24, 0.1, -94))
	MapKit.prop(map, "OilBarrel", Vector3.new(24, 0.1, -95))
	MapKit.cover(
		map,
		"Crates",
		Vector3.new(-20, 0.1, -84),
		Vector3.new(3, 3, 3),
		Color3.fromRGB(150, 110, 70),
		20
	)
	MapKit.cover(
		map,
		"Crates",
		Vector3.new(22, 0.1, -86),
		Vector3.new(3, 3, 3),
		Color3.fromRGB(150, 110, 70),
		-15
	)
	for _, x in { -104, -70, -30, 30, 70, 104 } do
		MapKit.lamp(map, Vector3.new(x, 0.1, -72), Color3.fromRGB(255, 214, 160), 11, 28)
	end
	for _, x in { -50, 50 } do
		CityProps.tree(map, Vector3.new(x, 0.1, -96), 12, 10, rand, Color3.fromRGB(80, 120, 60))
	end
end

-- Cloth stretched over the open lanes, and wares under it.
local function shade(map: Model)
	for index = 0, 6 do
		local x = 18 + index * 13
		for _, sx in { -1, 1 } do
			local color = SAILS[index % #SAILS + 1]
			local second = SAILS[(index + 1) % #SAILS + 1]
			local y = 13.4 + (index % 2) * 1.2
			CityLandmarks.sail(
				map,
				Vector3.new(sx * x, y, MIDDLE_Z0 + 0.2),
				Vector3.new(sx * x, y, MIDDLE_Z1 - 0.2),
				7,
				color,
				second
			)
			if index < 5 then
				local lane = if sx < 0 then WEST_LANE else EAST_LANE
				CityLandmarks.sail(
					map,
					Vector3.new(sx * (40 + index * 16), y, lane[1] + 0.2),
					Vector3.new(sx * (40 + index * 16), y, lane[2] - 0.2),
					6,
					second,
					color
				)
			end
		end
	end
	for _, sx in { -1, 1 } do
		CityLandmarks.spices(map, Vector3.new(sx * 58, 0.06, -30.5), true)
	end
end

-- The yards at both ends, where the teams start.
local function ends(map: Model)
	local rand = CityKit.random(77)
	local goods = { Color3.fromRGB(230, 140, 40), Color3.fromRGB(190, 50, 60), Color3.fromRGB(120, 150, 60) }
	for _, sx in { -1, 1 } do
		CityLandmarks.carpets(map, Vector3.new(sx * 122, 0, -51), { CARPETS[1], CARPETS[4] }, true)
		CityLandmarks.carpets(map, Vector3.new(sx * 121, 0, -27), { CARPETS[3], CARPETS[2] })
		-- Hides the start from the rooftops along the square.
		CityLandmarks.hoarding(map, Vector3.new(sx * 119.5, 0, -86), 8, CARPETS)
		CityLandmarks.spices(map, Vector3.new(sx * 137, 0, -51))
		CityProps.stall(
			map,
			Vector3.new(sx * 134, 0, 20),
			if sx < 0 then 90 else -90,
			SAILS[if sx < 0 then 1 else 3],
			goods,
			rand
		)
		CityLandmarks.carpets(map, Vector3.new(sx * 122, 0, 54), { CARPETS[2], CARPETS[4], CARPETS[1] }, true)
		for _, spot in
			{ Vector2.new(136, -76), Vector2.new(136, -5), Vector2.new(119, 60), Vector2.new(136, 88) }
		do
			CityProps.palm(map, Vector3.new(sx * spot.X, 0, spot.Y), 14, rand)
		end
		for _, z in { -31, 27, 72, 80 } do
			CityLandmarks.fir(map, Vector3.new(sx * 137, 0, z), 15, CYPRESS, { slim = true })
		end
	end
end

local function middleStreet(map: Model)
	-- A second fountain kiosk at the khan's portal closes the middle street.
	MapKit.box(map, "Sebil", Vector3.new(-5, 0, -8), Vector3.new(5, 8, 3), STONE, Enum.Material.Limestone)
	CityProps.dome(map, Vector3.new(0, 8, -2.5), 7, Color3.fromRGB(196, 180, 148))
	Vehicles.car(map, Vector3.new(-60, 0.06, 3), 90)
	MapKit.prop(map, "Pallet", Vector3.new(64, 0.06, 4))
	MapKit.cover(
		map,
		"Sacks",
		Vector3.new(-106, 0.06, 2),
		Vector3.new(4, 2.4, 3),
		Color3.fromRGB(200, 180, 140),
		0
	)
	MapKit.cover(
		map,
		"Sacks",
		Vector3.new(106, 0.06, 4),
		Vector3.new(4, 2.4, 3),
		Color3.fromRGB(200, 180, 140),
		0
	)
	for _, x in { -76, 76 } do
		MapKit.lamp(map, Vector3.new(x, 0.06, 7), Color3.fromRGB(255, 214, 160), 10, 26)
	end
	for _, spot in { Vector3.new(-80, 0, WEST_LANE[2] - 1), Vector3.new(80, 0, EAST_LANE[2] - 1) } do
		MapKit.lamp(map, spot, Color3.fromRGB(255, 214, 160), 10, 24)
	end
	CityRows.wires(map, -EDGE_X, -KHAN_X, WEST_LANE[1], WEST_LANE[2], 0, 71)
	CityRows.wires(map, KHAN_X, EDGE_X, EAST_LANE[1], EAST_LANE[2], 0, 72)
	CityRows.wires(map, -EDGE_X, -12, MIDDLE_Z0, MIDDLE_Z1, 0, 73)
	CityRows.wires(map, 12, EDGE_X, MIDDLE_Z0, MIDDLE_Z1, 0, 74)
end

-- Beyond the edges: the citadel on its glacis to the south, across a dry
-- moat, with the gate tower and the ramp on arches; the old city's roofs,
-- domes and minarets on the other sides.
local function citadel(map: Model)
	local stone = Color3.fromRGB(196, 176, 140)
	local glacis = Instance.new("WedgePart")
	glacis.Name = "Glacis"
	glacis.Anchored = true
	glacis.Size = Vector3.new(560, 46, 50)
	glacis.CFrame = CFrame.new(0, 23, -136) * CFrame.Angles(0, math.rad(180), 0)
	glacis.Color = Color3.fromRGB(170, 150, 116)
	glacis.Material = Enum.Material.Limestone
	glacis.CastShadow = false
	glacis.Parent = map
	MapKit.box(
		map,
		"CitadelHill",
		Vector3.new(-280, 0, -260),
		Vector3.new(280, 46, -161),
		Color3.fromRGB(170, 150, 116),
		Enum.Material.Limestone
	)
	MapKit.box(
		map,
		"CitadelWall",
		Vector3.new(-260, 46, -166),
		Vector3.new(260, 64, -161),
		stone,
		Enum.Material.Limestone
	)
	for x = -240, 240, 40 do
		MapKit.box(
			map,
			"CitadelTower",
			Vector3.new(x - 6, 46, -170),
			Vector3.new(x + 6, 70, -158),
			stone,
			Enum.Material.Limestone
		)
	end
	for x = -256, 256, 8 do
		CityKit.detail(
			map,
			"Merlon",
			Vector3.new(3, 3, 5),
			CFrame.new(x, 65.5, -163.5),
			stone,
			Enum.Material.Limestone
		)
	end
	-- The gate block and the ramp down to the moat on its arches.
	MapKit.box(
		map,
		"GateTower",
		Vector3.new(-16, 30, -168),
		Vector3.new(16, 84, -146),
		stone,
		Enum.Material.Limestone
	)
	CityKit.detail(
		map,
		"GateArch",
		Vector3.new(8, 12, 0.4),
		CFrame.new(0, 36, -145.8),
		Color3.fromRGB(60, 48, 40),
		Enum.Material.Slate
	)
	local rampLength = math.sqrt(40 ^ 2 + 30 ^ 2)
	MapKit.part(
		map,
		"Ramp",
		Vector3.new(10, 2, rampLength),
		CFrame.lookAt(Vector3.new(0, 15, -126), Vector3.new(0, 30, -146)),
		stone,
		Enum.Material.Limestone
	)
	for i, z in { -112, -122, -132 } do
		MapKit.box(
			map,
			"RampPier",
			Vector3.new(-4, 0, z - 2),
			Vector3.new(4, 4 + i * 7.5, z + 2),
			stone,
			Enum.Material.Limestone
		)
	end
	CityProps.skyline(
		map,
		Vector2.new(HALF_X, HALF_Z),
		1924,
		{ Color3.fromRGB(214, 200, 170), Color3.fromRGB(200, 184, 150), Color3.fromRGB(226, 214, 186) },
		Enum.Material.Limestone,
		NumberRange.new(22, 40),
		{ "S" }
	)
	for _, spot in { Vector3.new(-60, 0, 150), Vector3.new(90, 0, 170), Vector3.new(190, 0, 40) } do
		CityProps.minaret(map, spot, 60, 5, stone, Color3.fromRGB(150, 130, 100))
	end
	CityProps.dome(map, Vector3.new(-20, 36, 150), 20, Color3.fromRGB(150, 160, 150))
	CityProps.dome(map, Vector3.new(-180, 30, -30), 16, Color3.fromRGB(196, 180, 148))
end

function KhanAlHareer.build(map: Model)
	ground(map)
	souqRows(map)
	souqVault(map)
	khan(map)
	northRows(map)
	plaza(map)
	middleStreet(map)
	shade(map)
	ends(map)
	citadel(map)
	CityRows.spawns(map, SPAWN_X, 0, { -88, -62, -40, -14, 4, 36 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 90)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), PAVING, Enum.Material.Limestone)
	MapKit.weather(map, "Dust", Vector3.new(0, 40, -40), Vector2.new(240, 120))
	MapKit.menuShot(map, 1, Vector3.new(-52, 10, -80), Vector3.new(0, 19, -88))
	MapKit.menuShot(map, 2, Vector3.new(-17, GALLERY_Y + 6, 22), Vector3.new(10, 4, 46))
	MapKit.menuShot(map, 3, Vector3.new(12, 22, 27), Vector3.new(-22, 20, 62))
end

return KhanAlHareer
