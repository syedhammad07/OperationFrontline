--!strict
-- Paseo Azul (docs/CITY_MAPS_DESIGN.md, map 7): old Havana, Cuba, on a
-- bright morning. Pastel colonial houses with tall shuttered windows and
-- iron balconies, a columned arcade street, a church square, classic cars,
-- and the seawall promenade with the sea beyond. The west and east halves
-- mirror each other. Lanes:
--   * the seawall promenade (long), each half ending at a small stone
--     fort whose top terrace looks both ways along it;
--   * the arcade street (medium), under columned porticoes, ending at the
--     square's kiosk; the back street behind the church;
--   * the courtyard house (close): a patio entered through passages from
--     both streets, a stair up to the roof of its low north wing (height).

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)

local PaseoAzul = {}

PaseoAzul.id = "PaseoAzul"
PaseoAzul.displayName = "Paseo Azul"
PaseoAzul.city = "Havana, Cuba"
-- Morning: a low warm sun off the sea, salty haze, clean colours.
PaseoAzul.lighting = {
	clockTime = 8.6,
	brightness = 2.6,
	outdoorAmbient = Color3.fromRGB(150, 146, 140),
	colorShiftTop = Color3.fromRGB(255, 222, 180),
	atmosphereDensity = 0.3,
	atmosphereHaze = 1.4,
	atmosphereColor = Color3.fromRGB(214, 224, 232),
	atmosphereDecay = Color3.fromRGB(150, 180, 210),
	grade = { brightness = 0.03, contrast = 0.1, saturation = 0.18, tint = Color3.fromRGB(255, 246, 236) },
	bloom = { intensity = 0.6, size = 24, threshold = 1.6 },
	sunRays = { intensity = 0.1, spread = 0.6 },
	ambient = Color3.fromRGB(120, 116, 110),
	exposure = 0.15,
	clouds = { cover = 0.4, density = 0.4, color = Color3.fromRGB(255, 250, 244) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local BACK_STREET = { -62, -50 }
local ARCADE = { 22, 40 } -- the arcade street, porticoes included
local PORTICO = 4.5 -- depth of the porticoes each side of the arcade street
local SEAFRONT = 74 -- building fronts along the promenade
local PLAZA_X = 26 -- the church square: |x| < PLAZA_X, back street to arcade street
local CHURCH = { x = 14, z0 = BACK_STREET[1], z1 = -26 }
local FORT = { x = 14, z0 = SEAFRONT, top = 9 }
local CALLEJON = { -62, -54 } -- a lane from the arcade street to the sea
local HOUSE = { x0 = -96, x1 = -56, z0 = BACK_STREET[2], z1 = ARCADE[1] } -- the courtyard house
local PATIO = { x0 = -88, x1 = -64, z0 = -36, z1 = 8 }
local ZAGUAN = { -80, -72 } -- the passages into the patio

local PASTELS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(120, 200, 210), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(240, 190, 120), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(236, 150, 160), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(170, 210, 150), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(246, 226, 150), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(200, 170, 220), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(240, 236, 226), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(110, 160, 220), material = Enum.Material.Plaster },
}
-- Spanish with English beneath: what is sold, never a brand.
local SIGNS: { CityKit.SignText } = {
	{ text = "CAFETERÍA", sub = "CAFÉ" },
	{ text = "PANADERÍA", sub = "BAKERY" },
	{ text = "BODEGA", sub = "GROCERY" },
	{ text = "BARBERÍA", sub = "BARBER" },
	{ text = "PALADAR", sub = "RESTAURANT" },
	{ text = "HELADOS", sub = "ICE CREAM" },
	{ text = "LIBROS", sub = "BOOKS" },
	{ text = "MÚSICA", sub = "LIVE MUSIC" },
	{ text = "FARMACIA", sub = "PHARMACY" },
	{ text = "TABAQUERÍA", sub = "CIGARS" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(250, 246, 236), fg = Color3.fromRGB(30, 90, 140) },
	{ bg = Color3.fromRGB(30, 90, 140), fg = Color3.fromRGB(250, 246, 236) },
	{ bg = Color3.fromRGB(200, 60, 50), fg = Color3.fromRGB(250, 240, 210) },
	{ bg = Color3.fromRGB(40, 110, 80), fg = Color3.fromRGB(250, 240, 210) },
}
local HAVANA: CityKit.Style = {
	floorHeight = 11.6,
	windowWidth = 3,
	windowHeight = 7.4,
	windowSpacing = 7,
	frame = Color3.fromRGB(246, 242, 232),
	shutters = { Color3.fromRGB(40, 110, 90), Color3.fromRGB(60, 100, 160), Color3.fromRGB(120, 70, 50) },
	shutterChance = 0.7,
	balcony = "Rail",
	balconyColor = Color3.fromRGB(30, 32, 34),
	balconyChance = 0.35,
	band = Color3.fromRGB(246, 242, 232),
	bandFloors = 1,
	shopColors = {
		Color3.fromRGB(60, 40, 30),
		Color3.fromRGB(40, 70, 60),
		Color3.fromRGB(40, 60, 90),
	},
	openShopChance = 0.7,
	shopLightChance = 0.1,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(30, 90, 140), Color3.fromRGB(200, 60, 50), Color3.fromRGB(240, 200, 60) },
	awningChance = 0.25,
	awningDepth = 2.2,
	acChance = 0.08,
	tankColor = Color3.fromRGB(40, 60, 110),
	tankChance = 0.2,
	rebarChance = 0.1,
	litChance = 0.15,
	font = Enum.Font.Garamond,
}
local BACK: CityKit.Style = table.clone(HAVANA)
BACK.windowSpacing = 9
BACK.balconyChance = 0.15

local STONE = Color3.fromRGB(214, 200, 170)
local CREAM = Color3.fromRGB(246, 240, 224)

-- Ground and sea -------------------------------------------------------------------

local function ground(map: Instance)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		Color3.fromRGB(196, 186, 168),
		Enum.Material.Pavement
	)
	CityRows.ground(
		map,
		"Malecon",
		-HALF_X,
		SEAFRONT + 4,
		HALF_X,
		90,
		0.05,
		Color3.fromRGB(112, 112, 116),
		Enum.Material.Asphalt
	)
	CityRows.ground(
		map,
		"ArcadeStreet",
		-HALF_X,
		ARCADE[1] + PORTICO,
		HALF_X,
		ARCADE[2] - PORTICO,
		0.05,
		Color3.fromRGB(120, 112, 100),
		Enum.Material.Cobblestone
	)
	CityRows.ground(
		map,
		"Plaza",
		-PLAZA_X,
		CHURCH.z1,
		PLAZA_X,
		ARCADE[1],
		0.06,
		Color3.fromRGB(200, 170, 140),
		Enum.Material.Brick
	)
	CityRows.ground(
		map,
		"Patio",
		-PATIO.x1,
		PATIO.z0,
		-PATIO.x0,
		PATIO.z1,
		0.06,
		Color3.fromRGB(180, 80, 60),
		Enum.Material.Slate
	)
	CityRows.ground(
		map,
		"Patio",
		PATIO.x0,
		PATIO.z0,
		PATIO.x1,
		PATIO.z1,
		0.06,
		Color3.fromRGB(180, 80, 60),
		Enum.Material.Slate
	)
	-- The seawall and the sea beyond it.
	MapKit.box(
		map,
		"Seawall",
		Vector3.new(-HALF_X, 0, 98),
		Vector3.new(HALF_X, 3, HALF_Z),
		STONE,
		Enum.Material.Limestone
	)
	local sea = MapKit.box(
		map,
		"Sea",
		Vector3.new(-1200, -1.2, HALF_Z),
		Vector3.new(1200, -0.2, 1200),
		Color3.fromRGB(40, 120, 160),
		Enum.Material.Glass
	)
	sea.Transparency = 0.1
	sea.CanQuery = false
	sea.CanCollide = false
	for _, x in { -100, -60, -24, 24, 60, 100 } do
		MapKit.lamp(map, Vector3.new(x, 3, 99), Color3.fromRGB(255, 220, 170), 9, 30)
	end
	CityProps.dashes(
		map,
		Vector3.new(-EDGE_X, 0.12, 84),
		Vector3.new(-FORT.x - 2, 0.12, 84),
		9,
		4,
		Color3.fromRGB(240, 240, 240)
	)
	CityProps.dashes(
		map,
		Vector3.new(FORT.x + 2, 0.12, 84),
		Vector3.new(EDGE_X, 0.12, 84),
		9,
		4,
		Color3.fromRGB(240, 240, 240)
	)
end

-- Houses ------------------------------------------------------------------------

local function rows(map: Instance)
	-- The seafront: shops on the promenade, the arcade street behind.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = -FORT.x + 4,
		z0 = ARCADE[2],
		z1 = SEAFRONT,
		fronts = { "N", "S" },
		shopFaces = { "N", "S" },
		first = true,
		last = true,
		floors = { 3, 4 },
		seed = 200,
		style = HAVANA,
		walls = PASTELS,
		houses = {
			{ from = -100, to = -74 },
			{ from = -46, to = -20, cellar = "Side" }, -- the tunnel runs under the kiosk and fort stair
		},
	}, { CALLEJON })
	-- South side of the arcade street, beside the courtyard house.
	CityRows.mirrored(map, {
		x0 = HOUSE.x1,
		x1 = -PLAZA_X,
		z0 = BACK_STREET[2],
		z1 = ARCADE[1],
		axis = "Z",
		fronts = { "E" },
		shopFaces = { "E" },
		first = true,
		last = true,
		floors = { 2, 4 },
		seed = 210,
		style = HAVANA,
		walls = PASTELS,
	})
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = HOUSE.x0,
		z0 = BACK_STREET[2],
		z1 = ARCADE[1],
		axis = "Z",
		fronts = { "W" },
		first = true,
		last = true,
		floors = { 3, 4 },
		seed = 220,
		style = BACK,
		walls = PASTELS,
	})
	-- South of the back street.
	CityRows.mirrored(map, {
		x0 = -EDGE_X,
		x1 = 0,
		z0 = -HALF_Z,
		z1 = BACK_STREET[1],
		fronts = { "N" },
		shopFaces = { "N" },
		first = true,
		last = false,
		floors = { 3, 4 },
		seed = 230,
		style = BACK,
		walls = PASTELS,
	})
end

-- The courtyard house: four wings round a patio, passages through the
-- north and south wings, the north wing one storey with a stair onto it.
local function courtyard(map: Instance)
	local h = HOUSE
	local p = PATIO
	CityRows.mirrored(map, {
		x0 = h.x0,
		x1 = h.x1,
		z0 = h.z0,
		z1 = p.z0,
		fronts = { "S", "N" },
		shopFaces = { "S" },
		first = false,
		last = false,
		floors = { 2, 3 },
		seed = 250,
		style = HAVANA,
		walls = PASTELS,
	}, { ZAGUAN })
	CityRows.mirrored(map, {
		x0 = h.x0,
		x1 = h.x1,
		z0 = p.z1,
		z1 = h.z1,
		fronts = { "S", "N" },
		shopFaces = { "N" },
		first = false,
		last = false,
		floors = { 1, 1 },
		widths = { 12, 16 },
		seed = 260,
		style = HAVANA,
		walls = PASTELS,
	}, { ZAGUAN })
	local wings: { { x0: number, x1: number, front: CityKit.Face } } = {
		{ x0 = h.x0, x1 = p.x0, front = "E" },
		{ x0 = p.x1, x1 = h.x1, front = "W" },
	}
	for _, wing in wings do
		CityRows.mirrored(map, {
			x0 = wing.x0,
			x1 = wing.x1,
			z0 = p.z0,
			z1 = p.z1,
			axis = "Z",
			fronts = { wing.front },
			floors = { 2, 3 },
			seed = 270 + wing.x0,
			style = HAVANA,
			walls = PASTELS,
		})
	end
	local roof = HAVANA.floorHeight + 1.4
	local run = roof * MapKit.STEP_RUN
	local rand = CityKit.random(281)
	for _, sx in { -1, 1 } do
		local function X(x: number): number
			return -sx * x
		end
		-- The stair up the patio's west side onto the north wing's roof.
		MapKit.stairs(
			map,
			"PatioStairs",
			Vector3.new(X(p.x0 + 4), 0.06, p.z1 - run),
			Vector3.new(X(p.x0 + 4), roof, p.z1),
			6,
			CREAM
		)
		-- A fountain, potted palms, rocking chairs and laundry.
		local centre = Vector3.new(X((p.x0 + p.x1) / 2 + 4), 0.06, (p.z0 + p.z1) / 2 - 6)
		local basin = CityKit.column(map, "FountainBasin", centre, 1.6, 9, STONE, Enum.Material.Limestone)
		basin.CanCollide = true
		CityKit.column(
			map,
			"FountainBowl",
			centre + Vector3.new(0, 1.6, 0),
			3.4,
			2.4,
			STONE,
			Enum.Material.Limestone
		)
		local water = CityKit.column(
			map,
			"FountainWater",
			centre + Vector3.new(0, 1.2, 0),
			0.5,
			8.2,
			Color3.fromRGB(80, 160, 190),
			Enum.Material.Glass
		)
		water.Transparency = 0.3
		for _, offset in { Vector3.new(-8, 0, -12), Vector3.new(8, 0, 12), Vector3.new(8, 0, -14) } do
			MapKit.box(
				map,
				"Planter",
				centre + offset + Vector3.new(-1.4, 0, -1.4),
				centre + offset + Vector3.new(1.4, 2.4, 1.4),
				Color3.fromRGB(170, 90, 60),
				Enum.Material.Brick
			)
			CityProps.palm(map, centre + offset + Vector3.new(0, 2.4, 0), 9, rand)
		end
		for i = 1, 3 do
			local z = p.z0 + 6 + i * 7
			CityProps.laundry(map, Vector3.new(X(p.x0), 14, z), Vector3.new(X(p.x1), 14, z + 2), rand)
		end
		MapKit.lamp(map, Vector3.new(X(p.x1 - 3), 0.06, p.z0 + 4), Color3.fromRGB(255, 214, 160), 8, 22)
	end
end

-- Porticoes along the arcade street: columns, a beam and a roof deck with an
-- iron rail (decor), over the pavement on both sides.
local function porticoes(map: Instance)
	local height = HAVANA.floorHeight
	for _, sx in { -1, 1 } do
		for _, side in
			{ { z = ARCADE[2] - PORTICO, back = ARCADE[2] }, { z = ARCADE[1] + PORTICO, back = ARCADE[1] } }
		do
			local x0, x1 = -EDGE_X + 2, -PLAZA_X - 1
			if side.back == ARCADE[2] then
				x1 = -FORT.x + 3
			end
			local cuts = if side.back == ARCADE[2] then { CALLEJON } else {}
			for _, piece in CityRows.without(x0, x1, cuts) do
				local bays = math.max(1, math.floor((piece[2] - piece[1]) / 7 + 0.5))
				local bay = (piece[2] - piece[1]) / bays
				local function M(x: number): number
					return if sx < 0 then x else -x
				end
				for i = 0, bays do
					CityKit.column(
						map,
						"PorticoColumn",
						Vector3.new(M(piece[1] + i * bay), 0, side.z),
						height - 1,
						1.6,
						CREAM,
						Enum.Material.Limestone
					).CanCollide =
						true
				end
				local a, b = math.min(M(piece[1]), M(piece[2])), math.max(M(piece[1]), M(piece[2]))
				MapKit.box(
					map,
					"PorticoBeam",
					Vector3.new(a, height - 1, math.min(side.z, side.back)),
					Vector3.new(b, height, math.max(side.z, side.back)),
					CREAM,
					Enum.Material.Limestone
				)
				local rail = CityKit.detail(
					map,
					"PorticoRail",
					Vector3.new(b - a, 2.6, 0.15),
					CFrame.new((a + b) / 2, height + 1.3, side.z),
					Color3.fromRGB(30, 32, 34),
					Enum.Material.Metal
				)
				rail.Transparency = 0.3
			end
		end
	end
end

-- The square ----------------------------------------------------------------------

local function church(map: Instance)
	local c = CHURCH
	local stone = Color3.fromRGB(196, 184, 160)
	MapKit.box(
		map,
		"Church",
		Vector3.new(-c.x, 0, c.z0),
		Vector3.new(c.x, 26, c.z1),
		stone,
		Enum.Material.Limestone
	)
	-- Twin bell towers and a curved gable over the door (never entered).
	for _, sx in { -1, 1 } do
		local tx = sx * (c.x - 4) -- each tower's centre line
		MapKit.box(
			map,
			"BellTower",
			Vector3.new(sx * c.x, 26, c.z1 - 8),
			Vector3.new(sx * (c.x - 8), 40, c.z1),
			stone,
			Enum.Material.Limestone
		)
		MapKit.box(
			map,
			"BellTower",
			Vector3.new(tx - 2.6, 40, c.z1 - 6.6),
			Vector3.new(tx + 2.6, 48, c.z1 - 1.4),
			stone,
			Enum.Material.Limestone
		)
		CityKit.ball(
			map,
			"TowerDome",
			Vector3.new(tx, 49.5, c.z1 - 4),
			5.4,
			Color3.fromRGB(180, 168, 146),
			Enum.Material.Limestone
		)
		CityKit.detail(
			map,
			"BellOpening",
			Vector3.new(3, 5, 0.2),
			CFrame.new(tx, 44, c.z1 - 1.3),
			Color3.fromRGB(40, 36, 32),
			Enum.Material.SmoothPlastic
		)
	end
	MapKit.box(
		map,
		"Gable",
		Vector3.new(-7, 26, c.z1 - 2),
		Vector3.new(7, 32, c.z1),
		stone,
		Enum.Material.Limestone
	)
	CityKit.ball(map, "GableTop", Vector3.new(0, 32, c.z1 - 1), 3, stone, Enum.Material.Limestone)
	CityKit.detail(
		map,
		"ChurchDoor",
		Vector3.new(6, 11, 0.3),
		CFrame.new(0, 5.5, c.z1 + 0.1),
		Color3.fromRGB(80, 50, 36),
		Enum.Material.Wood
	)
	CityKit.detail(
		map,
		"RoseWindow",
		Vector3.new(0.3, 5, 5),
		CFrame.new(0, 18, c.z1 + 0.1) * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(120, 160, 200),
		Enum.Material.Glass
	).Shape =
		Enum.PartType.Cylinder
	for _, x in { -9, 9 } do
		CityKit.column(
			map,
			"ChurchPilaster",
			Vector3.new(x, 0, c.z1 + 0.4),
			24,
			1.6,
			CREAM,
			Enum.Material.Limestone
		)
	end
end

local function plaza(map: Instance)
	local rand = CityKit.random(301)
	-- The kiosk stands where the arcade street crosses the square.
	MapKit.box(
		map,
		"Kiosk",
		Vector3.new(-5, 0, ARCADE[1]),
		Vector3.new(5, 9, ARCADE[2]),
		Color3.fromRGB(60, 120, 110),
		Enum.Material.WoodPlanks
	)
	MapKit.box(
		map,
		"KioskRoof",
		Vector3.new(-6, 9, ARCADE[1] - 1),
		Vector3.new(6, 10, ARCADE[2] + 1),
		Color3.fromRGB(200, 60, 50),
		Enum.Material.Metal
	)
	for _, z in { ARCADE[1] - 0.15, ARCADE[2] + 0.15 } do
		CityKit.sign(
			map,
			CFrame.lookAt(Vector3.new(0, 7.4, z), Vector3.new(0, 7.4, z + (if z < 31 then -10 else 10))),
			Vector2.new(9, 1.6),
			{ text = "GUARAPO", sub = "SUGAR-CANE JUICE" },
			SIGN_COLORS[2],
			Enum.Font.Garamond,
			true
		)
	end
	-- A great ceiba tree, benches and lamps in the square.
	CityProps.tree(map, Vector3.new(0, 0.06, -6), 16, 16, rand, Color3.fromRGB(70, 120, 60))
	MapKit.box(
		map,
		"TreeRing",
		Vector3.new(-3.5, 0, -9.5),
		Vector3.new(3.5, 1.4, -2.5),
		STONE,
		Enum.Material.Limestone
	)
	for _, spot in
		{ Vector3.new(-18, 0, -14), Vector3.new(18, 0, -14), Vector3.new(-18, 0, 10), Vector3.new(18, 0, 10) }
	do
		MapKit.part(
			map,
			"Bench",
			Vector3.new(6, 1.2, 1.8),
			CFrame.new(spot + Vector3.new(0, 0.66, 0)),
			Color3.fromRGB(40, 90, 70),
			Enum.Material.Metal
		)
		MapKit.lamp(map, spot + Vector3.new(0, 0, 3), Color3.fromRGB(255, 214, 160), 10, 26)
	end
	for _, sx in { -1, 1 } do
		CityProps.palm(map, Vector3.new(sx * 20, 0.06, -22), 14, rand)
		CityProps.palm(map, Vector3.new(sx * 22, 0.06, 18), 12, rand)
	end
end

-- The fort at the end of the promenade, its terrace reached by a stair from
-- the lane between the seafront rows.
local function fort(map: Instance)
	local f = FORT
	MapKit.box(
		map,
		"Fort",
		Vector3.new(-f.x, 0, f.z0),
		Vector3.new(f.x, f.top, 98),
		STONE,
		Enum.Material.Limestone
	)
	local run = f.top * MapKit.STEP_RUN
	MapKit.stairs(map, "FortStairs", Vector3.new(0, 0, f.z0 - run), Vector3.new(0, f.top, f.z0), 6, STONE)
	-- Merlons on the sea side and the flanks, a sentry box at each corner.
	for x = -f.x + 1, f.x - 1, 4 do
		MapKit.box(
			map,
			"Merlon",
			Vector3.new(x - 1, f.top, 96),
			Vector3.new(x + 1, f.top + 2.6, 98),
			STONE,
			Enum.Material.Limestone
		)
	end
	for _, sx in { -1, 1 } do
		for z = f.z0 + 4, 94, 5 do
			MapKit.box(
				map,
				"Merlon",
				Vector3.new(sx * f.x - (if sx < 0 then 0 else 2), f.top, z - 1),
				Vector3.new(sx * f.x + (if sx < 0 then 2 else 0), f.top + 2.6, z + 1),
				STONE,
				Enum.Material.Limestone
			)
		end
		local corner = Vector3.new(sx * (f.x - 2.5), f.top, 95.5)
		CityKit.column(map, "Garita", corner, 6, 3.6, STONE, Enum.Material.Limestone).CanCollide = true
		CityKit.ball(map, "GaritaDome", corner + Vector3.new(0, 6.6, 0), 4, STONE, Enum.Material.Limestone)
	end
	CityKit.column(
		map,
		"Flagpole",
		Vector3.new(0, f.top, 90),
		14,
		0.4,
		Color3.fromRGB(220, 220, 220),
		Enum.Material.Metal
	)
	CityKit.detail(
		map,
		"Flag",
		Vector3.new(0.1, 3, 5),
		CFrame.new(0, f.top + 12.4, 87.4),
		Color3.fromRGB(30, 90, 140),
		Enum.Material.Leather
	)
end

-- A 1950s car built from parts: long body, cabin, fins and chrome. The paint is
-- mid-toned: anything brighter blooms white when the low dusk sun is on it.
local function classicCar(map: Instance, base: Vector3, yaw: number, color: Color3)
	local frame = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw), 0)
	local chrome = Color3.fromRGB(220, 222, 226)
	MapKit.part(
		map,
		"ClassicCar",
		Vector3.new(6.6, 3, 17),
		frame * CFrame.new(0, 2.3, 0),
		color,
		Enum.Material.SmoothPlastic
	)
	MapKit.part(
		map,
		"ClassicCabin",
		Vector3.new(6, 2.4, 7),
		frame * CFrame.new(0, 5, 0.5),
		Color3.fromRGB(172, 170, 162),
		Enum.Material.SmoothPlastic
	)
	CityKit.detail(
		map,
		"Windscreen",
		Vector3.new(5.6, 2, 0.2),
		frame * CFrame.new(0, 5, -3.1) * CFrame.Angles(math.rad(-25), 0, 0),
		Color3.fromRGB(60, 80, 96),
		Enum.Material.Glass
	)
	for _, sx in { -1, 1 } do
		CityKit.detail(
			map,
			"Fin",
			Vector3.new(0.4, 1.2, 4),
			frame * CFrame.new(sx * 3, 4.2, 6.4),
			color,
			Enum.Material.SmoothPlastic
		)
		CityKit.detail(
			map,
			"Stripe",
			Vector3.new(0.1, 0.4, 15),
			frame * CFrame.new(sx * 3.32, 2.6, 0),
			chrome,
			Enum.Material.Metal
		)
		for _, dz in { -5.4, 5.4 } do
			local wheel = CityKit.detail(
				map,
				"Wheel",
				Vector3.new(1.2, 2.6, 2.6),
				frame * CFrame.new(sx * 2.8, 1.3, dz),
				Color3.fromRGB(26, 26, 28),
				Enum.Material.SmoothPlastic
			)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	for _, dz in { -8.6, 8.6 } do
		CityKit.detail(
			map,
			"Bumper",
			Vector3.new(7, 0.8, 0.6),
			frame * CFrame.new(0, 1.4, dz),
			chrome,
			Enum.Material.Metal
		)
	end
end

local function streets(map: Instance)
	local colors = {
		Color3.fromRGB(176, 84, 114),
		Color3.fromRGB(46, 142, 150),
		Color3.fromRGB(168, 40, 40),
		Color3.fromRGB(180, 142, 40),
		Color3.fromRGB(74, 124, 176),
		Color3.fromRGB(88, 148, 90),
	}
	for i, sx in { -1, 1 } do
		-- Classic cars along the Malecón and the arcade street.
		classicCar(map, Vector3.new(sx * 96, 0.05, 81), 90, colors[i])
		classicCar(map, Vector3.new(sx * 48, 0.05, 87), -90, colors[i + 2])
		classicCar(map, Vector3.new(sx * 70, 0.05, (ARCADE[1] + ARCADE[2]) / 2), 90 * sx, colors[i + 4])
		classicCar(map, Vector3.new(sx * 36, 0.05, BACK_STREET[1] + 3.6), 90, colors[i + 1])
		-- Street life on the back street.
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 104, 0.05, BACK_STREET[2] - 1.6))
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 84, 0.05, BACK_STREET[2] - 2),
			Vector3.new(3, 3, 3),
			Color3.fromRGB(150, 110, 70),
			15
		)
		MapKit.prop(map, "Pallet", Vector3.new(sx * 60, 0.05, BACK_STREET[1] + 6), 0)
		CityRows.wires(
			map,
			if sx < 0 then -EDGE_X else CHURCH.x,
			if sx < 0 then -CHURCH.x else EDGE_X,
			BACK_STREET[1],
			BACK_STREET[2],
			0,
			if sx < 0 then 71 else 72
		)
		for _, x in { 100, 60 } do
			MapKit.lamp(
				map,
				Vector3.new(sx * x, 0.05, BACK_STREET[2] - 0.8),
				Color3.fromRGB(255, 214, 160),
				9,
				24
			)
			MapKit.lamp(
				map,
				Vector3.new(sx * x, 0.05, ARCADE[2] - PORTICO - 0.6),
				Color3.fromRGB(255, 214, 160),
				9,
				24
			)
		end
		-- Palms along the Malecón walk.
		local rand = CityKit.random(320 + i)
		for _, x in { 108, 80, 36 } do
			CityProps.palm(map, Vector3.new(sx * x, 0.05, 94), 13, rand)
		end
	end
end

-- The city beyond: more pastel blocks to the south, east and west.
local function skyline(map: Instance)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 2907, {
		Color3.fromRGB(120, 200, 210),
		Color3.fromRGB(240, 190, 120),
		Color3.fromRGB(236, 150, 160),
		Color3.fromRGB(240, 236, 226),
	}, Enum.Material.Plaster, NumberRange.new(26, 44), { "N" })
end

function PaseoAzul.build(map: Model)
	ground(map)
	rows(map)
	Houses.tunnel(map, { Vector2.new(-20, 57), Vector2.new(20, 57) })
	courtyard(map)
	porticoes(map)
	church(map)
	plaza(map)
	fort(map)
	streets(map)
	skyline(map)
	CityRows.spawns(map, SPAWN_X, 0, { -80, -56, -20, 31, 60, 86 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), Color3.fromRGB(196, 186, 168), Enum.Material.Pavement)
	MapKit.menuShot(map, 1, Vector3.new(-62, 12, 76), Vector3.new(20, 14, 96))
	MapKit.menuShot(map, 2, Vector3.new(-24, 6, 12), Vector3.new(0, 22, -26))
	MapKit.menuShot(map, 3, Vector3.new(13, 23, 29), Vector3.new(-22, 24, -5))
end

return PaseoAzul
