--!strict
-- Rue des Escaliers (docs/CITY_MAPS_DESIGN.md, map 10): Montreal's Plateau
-- on a snowy winter dusk. Rows of brick triplexes with iron outdoor stairs up
-- to their second-floor galleries, back lanes (ruelles) behind fenced yards
-- and sheds, and a grey stone church with a silver spire closing the wide
-- street (seen, never entered). The west and east halves mirror each other.
-- Lanes:
--   * the wide street (long), ending at the church;
--   * the galleries along both rows (height), up straight iron stairs;
--   * the two ruelles (close), squeezed between garages in the middle, with
--     yards to duck into; passages through the rows join them to the street.
-- Each half of the street has an outdoor ice rink with market huts beside it,
-- a snowed-in bus, and lit firs; the ruelles have painted garage walls.

local CityKit = require(script.Parent.CityKit)
local CityLandmarks = require(script.Parent.CityLandmarks)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local Houses = require(script.Parent.Houses)
local MapKit = require(script.Parent.MapKit)

local RueDesEscaliers = {}

RueDesEscaliers.id = "RueDesEscaliers"
RueDesEscaliers.displayName = "Rue des Escaliers"
RueDesEscaliers.city = "Montreal, Canada"
-- Winter dusk: the sun just down, a pink-grey sky, snow falling.
RueDesEscaliers.lighting = {
	clockTime = 17.6,
	brightness = 1.4,
	outdoorAmbient = Color3.fromRGB(140, 130, 150),
	colorShiftTop = Color3.fromRGB(255, 170, 150),
	atmosphereDensity = 0.42,
	atmosphereHaze = 2,
	atmosphereColor = Color3.fromRGB(200, 186, 200),
	atmosphereDecay = Color3.fromRGB(120, 110, 140),
	grade = { brightness = 0.04, contrast = 0.1, saturation = 0.02, tint = Color3.fromRGB(246, 236, 246) },
	bloom = { intensity = 0.6, size = 24, threshold = 1.3 },
	ambient = Color3.fromRGB(96, 90, 104),
	exposure = 0.25,
	clouds = { cover = 0.75, density = 0.6, color = Color3.fromRGB(200, 190, 200) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local STREET = 24 -- the wide street: |z| < STREET (galleries over its edges)
local CHURCH_X = 16 -- the church closes it: |x| < CHURCH_X
local ROW_DEPTH = 18 -- the triplexes on each side of the street
local YARD = 6 -- fenced yards behind them
local RUELLE = 10 -- the back lane's width
local GALLERY = { y = 10, depth = 5 }
local PASSAGE = { 60, 68 } -- |x| of the passages through the rows
local STAIRS_X = { 96, 40 } -- |x| where each row's iron stairs start
local GARAGE_X = 10 -- the garages in the ruelles' middle: |x| < GARAGE_X

local SIGNS: { CityKit.SignText } = {
	{ text = "DÉPANNEUR", sub = "CORNER STORE" },
	{ text = "BOULANGERIE", sub = "BAKERY" },
	{ text = "CAFÉ", sub = "COFFEE" },
	{ text = "FRIPERIE", sub = "THRIFT" },
	{ text = "LIBRAIRIE", sub = "BOOKS" },
	{ text = "BAGELS", sub = "WOOD-FIRED" },
	{ text = "QUINCAILLERIE", sub = "HARDWARE" },
	{ text = "FROMAGERIE", sub = "CHEESE" },
	{ text = "PHARMACIE", sub = "PHARMACY" },
	{ text = "CASSE-CROÛTE", sub = "SNACK BAR" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(30, 40, 60), fg = Color3.fromRGB(250, 240, 220) },
	{ bg = Color3.fromRGB(150, 40, 40), fg = Color3.fromRGB(255, 244, 230) },
	{ bg = Color3.fromRGB(240, 232, 214), fg = Color3.fromRGB(40, 60, 90) },
	{ bg = Color3.fromRGB(40, 90, 70), fg = Color3.fromRGB(250, 240, 220) },
}
local PLATEAU: CityKit.Style = {
	floorHeight = 10,
	windowWidth = 3.2,
	windowHeight = 5.6,
	windowSpacing = 7,
	frame = Color3.fromRGB(236, 232, 222),
	sill = Color3.fromRGB(180, 170, 156),
	band = Color3.fromRGB(150, 140, 126),
	bandFloors = 1,
	shopColors = { Color3.fromRGB(50, 52, 56), Color3.fromRGB(90, 60, 44) },
	openShopChance = 0.8,
	shopLightChance = 0.06,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(150, 40, 40), Color3.fromRGB(30, 60, 50), Color3.fromRGB(40, 50, 80) },
	awningChance = 0, -- the galleries hang where awnings would
	signHeight = 7.9, -- under them
	awningDepth = 2.2,
	parapet = Color3.fromRGB(120, 112, 104),
	litChance = 0.6,
	font = Enum.Font.Garamond,
}
local BACK: CityKit.Style = table.clone(PLATEAU)
BACK.windowSpacing = 9
BACK.sill = nil

local BRICK: { CityRows.Wall } = {
	{ color = Color3.fromRGB(150, 74, 56), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(120, 60, 48), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(170, 110, 80), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(110, 96, 86), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(196, 186, 170), material = Enum.Material.Limestone },
	-- The Plateau's painted fronts.
	{ color = Color3.fromRGB(74, 112, 136), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(196, 152, 72), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(92, 124, 96), material = Enum.Material.Brick },
	{ color = Color3.fromRGB(176, 108, 112), material = Enum.Material.Brick },
}
local TRIMS = {
	Color3.fromRGB(36, 74, 92),
	Color3.fromRGB(140, 44, 48),
	Color3.fromRGB(44, 86, 66),
	Color3.fromRGB(206, 164, 80),
	Color3.fromRGB(88, 60, 104),
}

local IRON = Color3.fromRGB(34, 36, 40)
local SNOW = Color3.fromRGB(206, 214, 226) -- any paler and it glares by day
local STONE = Color3.fromRGB(150, 150, 146)
local FIR = Color3.fromRGB(44, 82, 62)
local STM_BLUE = Color3.fromRGB(30, 110, 180)
local WOOD = Color3.fromRGB(120, 100, 80)

local function span(a: number, b: number): (number, number)
	return math.min(a, b), math.max(a, b)
end

local function face(position: Vector3, normal: Vector3): CFrame
	return CFrame.lookAt(position, position + normal)
end

-- The z bands of one side of the street: sz = 1 north, -1 south.
local function bands(sz: number)
	local rowFar = STREET + ROW_DEPTH
	local yardFar = rowFar + YARD
	local ruelleFar = yardFar + RUELLE
	local function band(a: number, b: number): { number }
		local lo, hi = span(sz * a, sz * b)
		return { lo, hi }
	end
	return {
		row = band(STREET, rowFar),
		yard = band(rowFar, yardFar),
		ruelle = band(yardFar, ruelleFar),
		backYard = band(ruelleFar, ruelleFar + YARD),
		back = band(ruelleFar + YARD, HALF_Z),
	}
end

-- Ground -----------------------------------------------------------------------------

local function ground(map: Instance)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		SNOW,
		Enum.Material.Snow
	)
	-- The ploughed street, grey with slush, and the snow banks along it.
	CityRows.ground(
		map,
		"Street",
		-EDGE_X,
		-STREET + GALLERY.depth,
		EDGE_X,
		STREET - GALLERY.depth,
		0.1,
		Color3.fromRGB(110, 110, 116),
		Enum.Material.Asphalt
	)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			CityLandmarks.snowBank(map, Vector3.new(sx * 105, 0.1, sz * 16.5), 9, 4, 2.6)
			CityLandmarks.snowBank(map, Vector3.new(sx * 50, 0.1, sz * 16.8), 8, 3.6, 2.4)
		end
	end
end

-- The rows ---------------------------------------------------------------------------

-- Upstairs the open houses let out onto the gallery.
local GALLERY_DOORS: { Houses.FloorKind } = { "Door", "Door" }

-- Snow, a painted cornice and sometimes a mansard or a turret on each house.
-- `out` is the way its front looks along z; plain backs get the snow only.
local function tops(map: Instance, out: number, plain: boolean): (Vector2, Vector2, number, number) -> ()
	return function(min, max, top, seed)
		local rand = CityKit.random(seed)
		local kind = if plain then 0 else rand(0, 2)
		CityLandmarks.houseTop(map, min, max, top, out, CityKit.pick(rand, TRIMS), kind)
	end
end

local function rows(map: Instance)
	for index, sz in { -1, 1 } do
		local b = bands(sz)
		local front: CityKit.Face, back: CityKit.Face =
			if sz > 0 then "S" else "N", if sz > 0 then "N" else "S"
		-- The triplexes, cut by the passage through to the ruelle.
		CityRows.mirrored(map, {
			x0 = -EDGE_X,
			x1 = 0,
			z0 = b.row[1],
			z1 = b.row[2],
			fronts = { front, back },
			shopFaces = { front },
			first = true,
			last = false,
			floors = { 3, 3 },
			widths = { 8, 11 },
			seed = 800 + index * 10,
			style = PLATEAU,
			walls = BRICK,
			onBlock = tops(map, -sz, false),
			houses = {
				{ from = -48, to = -22, front = GALLERY_DOORS, plan = if sz > 0 then "Store" else "Cafe" },
			},
			turned = sz < 0,
		}, { { -PASSAGE[2], -PASSAGE[1] } })
		-- The next street's backs across the ruelle.
		CityRows.mirrored(map, {
			x0 = -EDGE_X,
			x1 = 0,
			z0 = b.back[1],
			z1 = b.back[2],
			fronts = { front },
			first = true,
			last = false,
			floors = { 2, 3 },
			seed = 820 + index * 10,
			style = BACK,
			walls = BRICK,
			onBlock = tops(map, -sz, true),
			houses = {
				{ from = -44, to = -18, cellar = "Side", plan = if sz > 0 then "Hall" else "Shop" },
			},
		})
		for _, sx in { -1, 1 } do
			local x0, x1 = span(sx * 22, sx * 48)
			local roof = 2 * PLATEAU.floorHeight + 1.4
			CityLandmarks.houseTop(
				map,
				Vector2.new(x0, b.row[1]),
				Vector2.new(x1, b.row[2]),
				roof,
				-sz,
				TRIMS[if sz > 0 then 1 else 2],
				1
			)
		end
		local cellarZ = (b.back[1] + b.back[2]) / 2
		Houses.tunnel(map, { Vector2.new(-18, cellarZ), Vector2.new(18, cellarZ) })
	end
end

-- The galleries and their iron stairs ---------------------------------------------

local function galleries(map: Instance)
	local run = GALLERY.y * MapKit.STEP_RUN
	for _, sz in { -1, 1 } do
		local z0, z1 = span(sz * STREET, sz * (STREET - GALLERY.depth))
		local outer = sz * (STREET - GALLERY.depth)
		for _, sx in { -1, 1 } do
			local x0, x1 = span(sx * EDGE_X, sx * CHURCH_X)
			MapKit.slab(map, "Gallery", Vector2.new(x0, z0), Vector2.new(x1, z1), GALLERY.y, nil, WOOD)
			CityKit.detail(
				map,
				"GallerySnow",
				Vector3.new(x1 - x0, 0.2, GALLERY.depth),
				CFrame.new((x0 + x1) / 2, GALLERY.y + 0.1, (z0 + z1) / 2),
				SNOW,
				Enum.Material.Snow
			)
			-- An iron railing along the edge (see-through), posts down to the street.
			local rail = CityKit.detail(
				map,
				"GalleryRail",
				Vector3.new(x1 - x0, 3, 0.2),
				CFrame.new((x0 + x1) / 2, GALLERY.y + 1.5, outer),
				IRON,
				Enum.Material.Metal
			)
			rail.Transparency = 0.45
			CityKit.detail(
				map,
				"GalleryHandrail",
				Vector3.new(x1 - x0, 0.25, 0.4),
				CFrame.new((x0 + x1) / 2, GALLERY.y + 3, outer),
				IRON,
				Enum.Material.Metal
			)
			for x = CHURCH_X + 6, EDGE_X - 2, 10 do
				local px = sx * x
				local pz = outer + sz * 0.35 -- inside the gallery's edge, clear of the stairs
				MapKit.box(
					map,
					"GalleryPost",
					Vector3.new(px - 0.3, 0.1, pz - 0.3),
					Vector3.new(px + 0.3, GALLERY.y - 1, pz + 0.3),
					IRON,
					Enum.Material.Metal
				)
			end
			-- Straight iron stairs up from the pavement, rising toward the church.
			for _, x in STAIRS_X do
				local z = outer - sz * 3
				MapKit.stairs(
					map,
					"IronStairs",
					Vector3.new(sx * x, 0.1, z),
					Vector3.new(sx * (x - run), GALLERY.y, z),
					6,
					IRON
				)
			end
		end
	end
end

local MURALS: { { Color3 } } = {
	{
		Color3.fromRGB(28, 58, 92),
		Color3.fromRGB(250, 196, 80),
		Color3.fromRGB(226, 88, 72),
		Color3.fromRGB(84, 168, 164),
		Color3.fromRGB(240, 226, 200),
	},
	{
		Color3.fromRGB(240, 150, 110),
		Color3.fromRGB(250, 236, 190),
		Color3.fromRGB(110, 74, 130),
		Color3.fromRGB(60, 120, 150),
		Color3.fromRGB(44, 62, 88),
	},
}

-- The ruelles: fences, gates, sheds, and garages either side of the middle.
local function ruelles(map: Instance)
	local rand = CityKit.random(840)
	local fence = Color3.fromRGB(140, 110, 80)
	for _, sz in { -1, 1 } do
		local b = bands(sz)
		local edge = if sz > 0 then b.yard[2] else b.yard[1] -- the yard's side on the ruelle
		-- Garages on both sides of the ruelle's middle; the lane runs on between them.
		for _, band in { b.yard, b.backYard } do
			MapKit.box(
				map,
				"Garage",
				Vector3.new(-GARAGE_X, 0, band[1]),
				Vector3.new(GARAGE_X, 9, band[2]),
				Color3.fromRGB(170, 160, 150),
				Enum.Material.Concrete
			)
			CityKit.detail(
				map,
				"GarageSnow",
				Vector3.new(2 * GARAGE_X + 0.4, 0.4, band[2] - band[1] + 0.4),
				CFrame.new(0, 9.2, (band[1] + band[2]) / 2),
				SNOW,
				Enum.Material.Snow
			)
		end
		-- Each garage wall that looks down a yard or lane is painted.
		for index, band in { b.yard, b.backYard } do
			for _, sx in { -1, 1 } do
				local wall = Vector3.new(sx * GARAGE_X, 4.6, (band[1] + band[2]) / 2)
				CityLandmarks.mural(
					map,
					face(wall, Vector3.new(sx, 0, 0)),
					Vector2.new(5.6, 7.6),
					MURALS[index],
					CityKit.random(880 + index)
				)
			end
		end
		-- Firewood stacked against one garage: cover in the middle of the lane.
		local woodZ = edge + sz * 1.6
		MapKit.cover(
			map,
			"Firewood",
			Vector3.new(0, 0.05, woodZ),
			Vector3.new(6, 3, 3),
			Color3.fromRGB(120, 86, 56),
			0
		).Material =
			Enum.Material.WoodPlanks
		for _, sx in { -1, 1 } do
			for x = GARAGE_X + 12, EDGE_X - 4, 12 do
				local px = sx * x
				-- Fences between the yards, and along the ruelle with a gap for a gate.
				MapKit.box(
					map,
					"Fence",
					Vector3.new(px - 0.2, 0, b.yard[1]),
					Vector3.new(px + 0.2, 4, b.yard[2]),
					fence,
					Enum.Material.WoodPlanks
				)
				local gx0, gx1 = span(px - sx * 12, px - sx * 8)
				MapKit.box(
					map,
					"Fence",
					Vector3.new(gx0, 0, edge - 0.2),
					Vector3.new(gx1, 4, edge + 0.2),
					fence,
					Enum.Material.WoodPlanks
				)
				MapKit.box(
					map,
					"Fence",
					Vector3.new(px - 0.2, 0, b.backYard[1]),
					Vector3.new(px + 0.2, 4, b.backYard[2]),
					fence,
					Enum.Material.WoodPlanks
				)
				local passage = x > PASSAGE[1] and x - 12 < PASSAGE[2]
				if not passage and rand() < 0.45 then
					-- A shed in the corner of the yard.
					local cx = px - sx * 3.4
					local cz = (b.yard[1] + b.yard[2]) / 2
					MapKit.box(
						map,
						"Shed",
						Vector3.new(cx - 2.6, 0, cz - 2.4),
						Vector3.new(cx + 2.6, 6, cz + 2.4),
						CityKit.pick(rand, {
							Color3.fromRGB(110, 60, 50),
							Color3.fromRGB(70, 90, 110),
							Color3.fromRGB(200, 196, 186),
						}),
						Enum.Material.WoodPlanks
					)
					CityKit.detail(
						map,
						"ShedSnow",
						Vector3.new(5.6, 0.4, 5.2),
						CFrame.new(cx, 6.2, cz),
						SNOW,
						Enum.Material.Snow
					)
				end
			end
			-- Wires and a lamp over the ruelle.
			local rx0, rx1 = span(sx * GARAGE_X, sx * EDGE_X)
			CityRows.wires(map, rx0, rx1, b.ruelle[1], b.ruelle[2], 0, 850 + sx + sz * 3)
			MapKit.lamp(map, Vector3.new(sx * 50, 0, b.ruelle[1] + 0.8), Color3.fromRGB(255, 200, 140), 9, 24)
			-- Washing out over the yards, whatever the weather.
			for _, x in { 34, 82, 100 } do
				CityProps.laundry(
					map,
					Vector3.new(sx * x, 13, b.yard[if sz > 0 then 1 else 2]),
					Vector3.new(sx * x, 12, b.backYard[if sz > 0 then 1 else 2]),
					CityKit.random(890 + x)
				)
			end
			MapKit.prop(
				map,
				"OilBarrel",
				Vector3.new(sx * 26, 0.05, (b.ruelle[1] + b.ruelle[2]) / 2 - sz * 3)
			)
		end
	end
end

-- The church -------------------------------------------------------------------------

local function church(map: Instance)
	local h = 34
	MapKit.box(
		map,
		"Church",
		Vector3.new(-CHURCH_X, 0, -STREET - 4),
		Vector3.new(CHURCH_X, h, STREET + 4),
		STONE,
		Enum.Material.Slate
	)
	-- A silver roof, a tall spire, and lit windows down each side.
	for _, sx in { -1, 1 } do
		CityKit.detail(
			map,
			"ChurchRoof",
			Vector3.new(19, 0.8, 2 * STREET + 10),
			CFrame.new(sx * 8, h + 5.4, 0) * CFrame.Angles(0, 0, math.rad(sx * -32)),
			Color3.fromRGB(200, 204, 210),
			Enum.Material.Metal
		)
		for _, z in { -20, -10, 10, 20 } do
			local window = CityKit.detail(
				map,
				"ChurchWindow",
				Vector3.new(3, 12, 0.2),
				face(Vector3.new(sx * (CHURCH_X + 0.1), 14, z), Vector3.new(sx, 0, 0)),
				Color3.fromRGB(90, 70, 110),
				Enum.Material.Glass
			)
			CityKit.glow(
				window,
				CityKit.random(860 + z + sx),
				{ Color3.fromRGB(240, 180, 90), Color3.fromRGB(200, 120, 160) }
			)
		end
		CityKit.detail(
			map,
			"ChurchDoor",
			Vector3.new(6, 9, 0.3),
			face(Vector3.new(sx * (CHURCH_X + 0.15), 4.5, 0), Vector3.new(sx, 0, 0)),
			Color3.fromRGB(80, 50, 40),
			Enum.Material.WoodPlanks
		)
		-- A round rose window over the door (a cylinder's axis runs along x).
		local rose = CityKit.detail(
			map,
			"ChurchRose",
			Vector3.new(0.3, 7, 7),
			CFrame.new(sx * (CHURCH_X + 0.1), 24, 0),
			Color3.fromRGB(150, 80, 120),
			Enum.Material.Glass
		)
		rose.Shape = Enum.PartType.Cylinder
		rose:SetAttribute("LampGlow", true)
		local ring = CityKit.detail(
			map,
			"ChurchRoseRing",
			Vector3.new(0.2, 8.4, 8.4),
			CFrame.new(sx * (CHURCH_X + 0.05), 24, 0),
			Color3.fromRGB(196, 190, 180),
			Enum.Material.Limestone
		)
		ring.Shape = Enum.PartType.Cylinder
	end
	MapKit.box(map, "Belfry", Vector3.new(-5, h, -5), Vector3.new(5, h + 18, 5), STONE, Enum.Material.Slate)
	for tier, size in { 8, 5, 2.4 } do
		CityKit.detail(
			map,
			"Spire",
			Vector3.new(size, 10, size),
			CFrame.new(0, h + 18 + tier * 10 - 5, 0),
			Color3.fromRGB(210, 214, 220),
			Enum.Material.Metal
		)
	end
	CityKit.detail(
		map,
		"Cross",
		Vector3.new(0.5, 4, 0.5),
		CFrame.new(0, h + 50, 0),
		Color3.fromRGB(220, 190, 110),
		Enum.Material.Metal
	)
	CityKit.detail(
		map,
		"Cross",
		Vector3.new(2.4, 0.5, 0.5),
		CFrame.new(0, h + 50.6, 0),
		Color3.fromRGB(220, 190, 110),
		Enum.Material.Metal
	)
end

-- The street -------------------------------------------------------------------------

local HUTS: { { text: CityKit.SignText, colors: CityKit.SignColors } } = {
	{ text = { text = "CHOCOLAT CHAUD" }, colors = SIGN_COLORS[2] },
	{ text = { text = "QUEUES DE CASTOR" }, colors = SIGN_COLORS[4] },
}

local function street(map: Instance)
	local kerb = STREET - GALLERY.depth
	for _, sx in { -1, 1 } do
		-- The rink, with a lane down each side of it.
		local x0, x1 = span(sx * 44, sx * 78)
		CityLandmarks.rink(map, Vector2.new(x0, -6.5), Vector2.new(x1, 6.5), 0.1, CityKit.random(871))
		-- A bus the snow has stopped, across the view from the end of the street.
		CityLandmarks.bus(map, Vector3.new(sx * 99, 0.1, 0), -sx, STM_BLUE, "55 PLATEAU")
		-- Market huts and firs in front of the church.
		for index, sz in { -1, 1 } do
			local hut = HUTS[index]
			CityLandmarks.hut(map, Vector3.new(sx * 36, 0.1, sz * 5), -sx, hut.text, hut.colors)
			CityLandmarks.fir(
				map,
				Vector3.new(sx * 21, 0.1, sz * 11),
				17,
				FIR,
				{ snow = true, lights = CityKit.random(872 + sz) }
			)
			CityLandmarks.fir(map, Vector3.new(sx * 113, 0.1, sz * 12), 13, FIR, { snow = true })
		end
		-- Snowed-in cars along the kerbs, gaps for the stairs.
		MapKit.car(map, if sx < 0 then "CarArti" else "CarGordw", Vector3.new(sx * 60, 0.1, -kerb + 3.4), 90)
		MapKit.car(map, if sx < 0 then "CarGordw" else "CarArti", Vector3.new(sx * 72, 0.1, kerb - 3.6), 90)
		for _, sz in { -1, 1 } do
			for _, x in { 112, 70, 24 } do
				MapKit.lamp(
					map,
					Vector3.new(sx * x, 0.1, sz * (kerb - 0.6)),
					Color3.fromRGB(255, 206, 150),
					11,
					30
				)
			end
		end
	end
	MapKit.weather(map, "Snow", Vector3.new(0, 70, 0), Vector2.new(2 * HALF_X, 2 * HALF_Z))
end

-- The cross streets at both ends, where the teams start: a metro kiosk, firs,
-- snow ploughed into banks and hoardings with posters to leave by.
local function ends(map: Instance)
	for _, sx in { -1, 1 } do
		local x = sx * 129
		-- The way down to the metro, shut for the storm.
		MapKit.box(
			map,
			"MetroKiosk",
			Vector3.new(x - 4, 0, -5),
			Vector3.new(x + 4, 8, 5),
			Color3.fromRGB(70, 92, 108),
			Enum.Material.Glass
		)
		CityKit.detail(
			map,
			"MetroRoof",
			Vector3.new(9.4, 0.9, 11.4),
			CFrame.new(x, 8.4, 0),
			Color3.fromRGB(44, 48, 54),
			Enum.Material.Metal
		)
		CityKit.detail(
			map,
			"MetroSnow",
			Vector3.new(9, 0.5, 11),
			CFrame.new(x, 9.1, 0),
			SNOW,
			Enum.Material.Snow
		)
		local front = Vector3.new(x - sx * 4.2, 6.6, 0)
		CityKit.sign(
			map,
			face(front, Vector3.new(-sx, 0, 0)),
			Vector2.new(8, 1.8),
			{ text = "MÉTRO" },
			{ bg = STM_BLUE, fg = Color3.fromRGB(255, 255, 255) },
			Enum.Font.GothamBold
		)
		for _, sz in { -1, 1 } do
			-- Hides the start from the upstairs windows far down the street.
			CityLandmarks.hoarding(map, Vector3.new(sx * 119.5, 0, sz * 19), 8, TRIMS)
			CityLandmarks.fir(map, Vector3.new(sx * 134, 0, sz * 12), 15, FIR, { snow = true })
			CityLandmarks.fir(map, Vector3.new(sx * 121, 0, sz * 41), 19, FIR, {
				snow = true,
				lights = CityKit.random(876 + sz),
			})
			CityLandmarks.fir(map, Vector3.new(sx * 135, 0, sz * 46), 13, FIR, { snow = true })
			CityLandmarks.snowBank(map, Vector3.new(sx * 128, 0, sz * 36), 12, 6, 4.4)
			CityLandmarks.snowBank(map, Vector3.new(sx * 136, 0, sz * 76), 14, 5, 3.4, true)
			CityLandmarks.snowBank(map, Vector3.new(sx * 120, 0, sz * 76), 8, 4, 2.6, true)
			MapKit.car(map, if sz < 0 then "CarArti" else "CarGordw", Vector3.new(sx * 134.5, 0, sz * 57), 0)
			MapKit.lamp(map, Vector3.new(sx * 118, 0, sz * 56), Color3.fromRGB(255, 206, 150), 11, 30)
		end
	end
end

local function skyline(map: Instance)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 3310, {
		Color3.fromRGB(150, 74, 56),
		Color3.fromRGB(120, 60, 48),
		Color3.fromRGB(110, 96, 86),
		Color3.fromRGB(170, 160, 150),
	}, Enum.Material.Brick, NumberRange.new(20, 34))
end

function RueDesEscaliers.build(map: Model)
	ground(map)
	rows(map)
	galleries(map)
	ruelles(map)
	church(map)
	street(map)
	ends(map)
	skyline(map)
	CityRows.spawns(map, SPAWN_X, 0, { -88, -64, -24, 24, 64, 88 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), SNOW, Enum.Material.Snow)
	MapKit.menuShot(map, 1, Vector3.new(-83, 9, 10), Vector3.new(-10, 15, -4))
	MapKit.menuShot(map, 2, Vector3.new(-82, 18, 9), Vector3.new(-32, 9, 2))
	MapKit.menuShot(map, 3, Vector3.new(-104, 6, 53), Vector3.new(-40, 6, 53))
end

return RueDesEscaliers
