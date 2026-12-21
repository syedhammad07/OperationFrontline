--!strict
-- Old Clock Square (docs/CITY_MAPS_DESIGN.md, map 5): an old town square
-- in Prague, Czechia, at dusk. Pastel baroque and gothic houses under steep
-- tiled roofs, arcades along the square, cobbled lanes, a tram street. The
-- west and east halves mirror each other. Lanes:
--   * the square (medium): a clock tower with a gallery under its spire, a
--     monument and a few market huts; arcades on its north and south sides;
--   * the lanes (close): two from each yard, kinking a full width, entering
--     the square only where the tower or the monument stands in the way;
--   * the tram street along the south edge (long), a stopped tram and two
--     kiosks in its middle;
--   * the north street from each yard to a passage into the square.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local CityRows = require(script.Parent.CityRows)
local MapKit = require(script.Parent.MapKit)

local OldClockSquare = {}

OldClockSquare.id = "OldClockSquare"
OldClockSquare.displayName = "Old Clock Square"
OldClockSquare.city = "Prague, Czechia"
-- Dusk: the sun just gone, a violet sky, warm windows and gas lamps.
OldClockSquare.lighting = {
	clockTime = 18.5,
	brightness = 1.4,
	outdoorAmbient = Color3.fromRGB(120, 110, 140),
	colorShiftTop = Color3.fromRGB(255, 190, 150),
	atmosphereDensity = 0.34,
	atmosphereHaze = 1.6,
	atmosphereColor = Color3.fromRGB(200, 170, 190),
	atmosphereDecay = Color3.fromRGB(120, 100, 150),
	grade = { brightness = 0.03, contrast = 0.12, saturation = 0.12, tint = Color3.fromRGB(255, 236, 226) },
	bloom = { intensity = 0.8, size = 28, threshold = 1.4 },
	sunRays = { intensity = 0.06, spread = 0.5 },
	ambient = Color3.fromRGB(100, 92, 116),
	exposure = 0.25,
	clouds = { cover = 0.45, density = 0.5, color = Color3.fromRGB(240, 200, 210) },
} :: MapKit.Lighting

type Span = { x0: number, x1: number, s: number, n: number }

local HALF_X, HALF_Z = 140, 100
local EDGE_X = 116
local SPAWN_X = 130
local TRAM_Z1 = -80 -- the tram street runs from the south edge to here
local SQUARE_X = 44 -- the square: |x| < SQUARE_X, SQUARE_Z0..SQUARE_Z1
local SQUARE_Z0, SQUARE_Z1 = -30, 40
local ARCADE = 6 -- depth of the arcades along the square
local ARCADE_Y = 10
local NORTH_STREET = { 62, 72 }
local PALACE_X = 20 -- the palace closes the north street: |x| < PALACE_X
local PASSAGE = { -28, -20 } -- north street to square (west; mirrored east)
-- The two lanes of the west half, west to east; the east half mirrors them.
local LANE_A: { Span } = {
	{ x0 = -EDGE_X, x1 = -76, s = -34, n = -26 },
	{ x0 = -76, x1 = -64, s = -34, n = -14 },
	{ x0 = -64, x1 = -SQUARE_X, s = -22, n = -14 },
}
local LANE_B: { Span } = {
	{ x0 = -EDGE_X, x1 = -84, s = 20, n = 28 },
	{ x0 = -84, x1 = -72, s = 4, n = 28 },
	{ x0 = -72, x1 = -SQUARE_X, s = 4, n = 12 },
}
local TOWER = { x0 = -10, z0 = 2, sizeX = 20, sizeZ = 18, floors = 3 } -- room for the stairs to turn

local WALLS: { CityRows.Wall } = {
	{ color = Color3.fromRGB(232, 200, 140), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(226, 172, 160), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(200, 220, 200), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(240, 232, 214), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(200, 214, 228), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(214, 190, 150), material = Enum.Material.Plaster },
	{ color = Color3.fromRGB(236, 214, 120), material = Enum.Material.Plaster },
}
local ROOFS = {
	Color3.fromRGB(150, 70, 50),
	Color3.fromRGB(132, 60, 46),
	Color3.fromRGB(166, 84, 58),
	Color3.fromRGB(96, 92, 96),
}
-- Czech with English beneath: what is sold, never a brand.
local SIGNS: { CityKit.SignText } = {
	{ text = "KAVÁRNA", sub = "CAFÉ" },
	{ text = "PEKÁRNA", sub = "BAKERY" },
	{ text = "HOSPODA", sub = "PUB" },
	{ text = "KNIHY", sub = "BOOKS" },
	{ text = "SKLO", sub = "GLASS" },
	{ text = "LOUTKY", sub = "PUPPETS" },
	{ text = "HODINÁŘ", sub = "WATCHMAKER" },
	{ text = "SUVENÝRY", sub = "SOUVENIRS" },
	{ text = "ANTIKVARIÁT", sub = "ANTIQUES" },
	{ text = "CUKRÁRNA", sub = "PASTRIES" },
}
local SIGN_COLORS: { CityKit.SignColors } = {
	{ bg = Color3.fromRGB(40, 50, 40), fg = Color3.fromRGB(230, 200, 120) },
	{ bg = Color3.fromRGB(90, 30, 30), fg = Color3.fromRGB(240, 220, 180) },
	{ bg = Color3.fromRGB(30, 40, 70), fg = Color3.fromRGB(230, 210, 150) },
	{ bg = Color3.fromRGB(236, 228, 206), fg = Color3.fromRGB(60, 40, 30) },
}
local PRAGUE: CityKit.Style = {
	floorHeight = 11,
	windowWidth = 3,
	windowHeight = 5.4,
	windowSpacing = 7.5,
	frame = Color3.fromRGB(244, 240, 230),
	balcony = "Rail",
	balconyColor = Color3.fromRGB(40, 40, 44),
	balconyChance = 0.07,
	band = Color3.fromRGB(244, 238, 222),
	bandFloors = 1,
	shopColors = {
		Color3.fromRGB(60, 50, 40),
		Color3.fromRGB(40, 70, 50),
		Color3.fromRGB(90, 40, 36),
		Color3.fromRGB(40, 50, 70),
	},
	openShopChance = 0.75,
	shopLightChance = 0.14,
	signs = SIGNS,
	signColors = SIGN_COLORS,
	awningColors = { Color3.fromRGB(120, 30, 34), Color3.fromRGB(40, 70, 50), Color3.fromRGB(200, 190, 160) },
	awningChance = 0.3,
	awningDepth = 2.2,
	acChance = 0,
	tankChance = 0,
	litChance = 0.55,
	font = Enum.Font.Garamond,
}
local BACK: CityKit.Style = table.clone(PRAGUE)
BACK.windowSpacing = 10
BACK.balconyChance = 0.03

-- A steep tiled roof over a building, its ridge along the longer side,
-- with a chimney and sometimes a dormer.
local function roof(map: Instance, min: Vector2, max: Vector2, top: number, seed: number)
	local rand = CityKit.random(seed)
	local w, d = max.X - min.X, max.Y - min.Y
	local cx, cz = (min.X + max.X) / 2, (min.Y + max.Y) / 2
	local color = CityKit.pick(rand, ROOFS)
	local material = if color == ROOFS[4] then Enum.Material.Slate else Enum.Material.ClayRoofTiles
	local alongX = w >= d
	local span = if alongX then d else w
	local rise = math.clamp(span * 0.45, 5, 12)
	local halves = if alongX
		then {
			{ CFrame.new(cx, top + rise / 2, min.Y + d / 4), Vector3.new(w, rise, d / 2) },
			{
				CFrame.new(cx, top + rise / 2, max.Y - d / 4) * CFrame.Angles(0, math.pi, 0),
				Vector3.new(w, rise, d / 2),
			},
		}
		else {
			{
				CFrame.new(min.X + w / 4, top + rise / 2, cz) * CFrame.Angles(0, math.pi / 2, 0),
				Vector3.new(d, rise, w / 2),
			},
			{
				CFrame.new(max.X - w / 4, top + rise / 2, cz) * CFrame.Angles(0, -math.pi / 2, 0),
				Vector3.new(d, rise, w / 2),
			},
		}
	for _, half in halves do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Roof"
		wedge.Anchored = true
		wedge.Size = half[2]
		wedge.CFrame = half[1]
		wedge.Color = color
		wedge.Material = material
		wedge.TopSurface = Enum.SurfaceType.Smooth
		wedge.Parent = map
	end
	CityKit.detail(
		map,
		"Chimney",
		Vector3.new(1.6, rise * 0.7 + 3, 1.6),
		CFrame.new(cx + (rand() - 0.5) * w * 0.5, top + (rise * 0.7 + 3) / 2, cz + (rand() - 0.5) * d * 0.3),
		Color3.fromRGB(170, 120, 100),
		Enum.Material.Brick
	)
	if alongX and rand() < 0.5 then
		-- A dormer on the south slope.
		local z = min.Y + d * 0.22
		local y = top + rise * 0.44
		CityKit.detail(
			map,
			"Dormer",
			Vector3.new(3, 3.6, 3),
			CFrame.new(cx, y + 1.2, z),
			Color3.fromRGB(230, 220, 200),
			Enum.Material.Plaster
		)
		local glass = CityKit.detail(
			map,
			"DormerWindow",
			Vector3.new(1.8, 2.2, 0.2),
			CFrame.new(cx, y + 1.2, z - 1.55),
			CityKit.WINDOW_DAY,
			Enum.Material.Glass
		)
		CityKit.glow(glass, rand)
	end
end

-- A row mirrored into both halves (given in west-half coordinates); rows
-- that straddle the centre are built once.
local function row(map: Instance, args: { [string]: any }, both: boolean?)
	local function build(sx: number)
		local x0, x1 = args.x0, args.x1
		local first, last = args.first, args.last
		local fronts = args.fronts
		local shopFaces = args.shopFaces
		local cuts = args.cuts or {}
		if sx < 0 then
			x0, x1 = -args.x1, -args.x0
			first, last = args.last, args.first
			local swap = { W = "E", E = "W", N = "N", S = "S" }
			local function turn(list: { CityKit.Face }?): { CityKit.Face }?
				if not list then
					return nil
				end
				local out: { CityKit.Face } = {}
				for _, f in list do
					table.insert(out, swap[f])
				end
				return out
			end
			fronts = turn(fronts)
			shopFaces = turn(shopFaces)
			if args.axis ~= "Z" then
				local turned = {}
				for _, cut in cuts do
					table.insert(turned, { -cut[2], -cut[1] })
				end
				cuts = turned
			end
		end
		CityRows.cutRow(map, {
			x0 = x0,
			x1 = x1,
			z0 = args.z0,
			z1 = args.z1,
			base = args.base,
			axis = args.axis,
			fronts = fronts,
			shopFaces = shopFaces,
			first = first,
			last = last,
			floors = args.floors,
			widths = args.widths,
			seed = args.seed + (if sx < 0 then 7000 else 0),
			style = args.style or PRAGUE,
			walls = WALLS,
			onBlock = if args.noRoof
				then nil
				else function(min: Vector2, max: Vector2, top: number, seed: number)
					roof(map, min, max, top, seed)
				end,
		}, cuts)
	end
	build(1)
	if both ~= false then
		build(-1)
	end
end

-- Ground ------------------------------------------------------------------------

local COBBLES = Color3.fromRGB(120, 112, 106)

local function ground(map: Instance)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		COBBLES,
		Enum.Material.Cobblestone
	)
	CityRows.ground(
		map,
		"TramStreet",
		-HALF_X,
		-94,
		HALF_X,
		-86,
		0.05,
		Color3.fromRGB(70, 68, 66),
		Enum.Material.Asphalt
	)
	for _, z in { { -HALF_Z, -94 }, { -86, TRAM_Z1 } } do
		CityRows.ground(
			map,
			"Pavement",
			-HALF_X,
			z[1],
			HALF_X,
			z[2],
			0.3,
			Color3.fromRGB(170, 164, 156),
			Enum.Material.Pavement
		)
	end
	for _, dz in { -1.2, 1.2 } do
		CityKit.detail(
			map,
			"TramRail",
			Vector3.new(2 * HALF_X, 0.1, 0.3),
			CFrame.new(0, 0.1, -90 + dz),
			Color3.fromRGB(150, 146, 140),
			Enum.Material.Metal
		)
	end
	CityKit.detail(
		map,
		"TramWire",
		Vector3.new(2 * HALF_X, 0.12, 0.12),
		CFrame.new(0, 17, -90),
		CityKit.WIRE,
		Enum.Material.Metal
	)
	CityRows.ground(
		map,
		"Square",
		-SQUARE_X,
		SQUARE_Z0,
		SQUARE_X,
		SQUARE_Z1,
		0.05,
		Color3.fromRGB(150, 140, 128),
		Enum.Material.Cobblestone
	)
	-- A ring of pale setts round the monument.
	CityRows.ground(
		map,
		"Setts",
		-12,
		-30,
		12,
		-6,
		0.08,
		Color3.fromRGB(190, 184, 172),
		Enum.Material.Cobblestone
	)
end

-- Houses ------------------------------------------------------------------------

local function spanAt(spans: { Span }, x: number): Span
	for _, span in spans do
		if x >= span.x0 and x < span.x1 then
			return span
		end
	end
	return spans[#spans]
end

local function westRows(map: Instance)
	local breaks = { -EDGE_X, -84, -76, -72, -64, -SQUARE_X }
	for i = 1, #breaks - 1 do
		local x0, x1 = breaks[i], breaks[i + 1]
		local mid = (x0 + x1) / 2
		local a, b = spanAt(LANE_A, mid), spanAt(LANE_B, mid)
		local ends = { first = true, last = true }
		row(map, {
			x0 = x0,
			x1 = x1,
			z0 = TRAM_Z1,
			z1 = a.s,
			fronts = { "S", "N" },
			shopFaces = { "S" },
			floors = { 3, 4 },
			seed = 100 + i,
			first = ends.first,
			last = ends.last,
		})
		row(map, {
			x0 = x0,
			x1 = x1,
			z0 = a.n,
			z1 = b.s,
			fronts = { "S", "N" },
			shopFaces = if x1 == -SQUARE_X then { "E" } else nil,
			floors = { 3, 4 },
			seed = 120 + i,
			first = ends.first,
			last = ends.last,
		})
		row(map, {
			x0 = x0,
			x1 = x1,
			z0 = b.n,
			z1 = NORTH_STREET[1],
			fronts = { "S", "N" },
			floors = { 3, 4 },
			seed = 140 + i,
			first = ends.first,
			last = ends.last,
		})
	end
	row(map, {
		x0 = -EDGE_X,
		x1 = -PALACE_X,
		z0 = NORTH_STREET[2],
		z1 = HALF_Z,
		fronts = { "S" },
		shopFaces = { "S" },
		floors = { 3, 4 },
		seed = 160,
		first = true,
		style = BACK,
	})
	-- The square's north side behind its arcade, with the passage cut.
	row(map, {
		x0 = -SQUARE_X,
		x1 = 0,
		z0 = SQUARE_Z1 + ARCADE,
		z1 = NORTH_STREET[1],
		fronts = { "S", "N" },
		shopFaces = { "S" },
		floors = { 3, 4 },
		seed = 170,
		cuts = { PASSAGE },
		first = true,
	})
	row(map, {
		x0 = -SQUARE_X,
		x1 = 0,
		z0 = SQUARE_Z1,
		z1 = SQUARE_Z1 + ARCADE,
		base = ARCADE_Y,
		fronts = { "S" },
		floors = { 2, 3 },
		seed = 180,
		cuts = { PASSAGE },
		noRoof = true,
		first = true,
	})
	-- The square's south side: shops on the tram street, the arcade facing
	-- the square, a passage through the middle.
	row(map, {
		x0 = -SQUARE_X,
		x1 = -4,
		z0 = TRAM_Z1,
		z1 = -56,
		fronts = { "S" },
		shopFaces = { "S" },
		floors = { 3, 4 },
		seed = 190,
		last = true,
	})
	row(map, {
		x0 = -SQUARE_X,
		x1 = -4,
		z0 = -56,
		z1 = SQUARE_Z0 - ARCADE,
		fronts = { "N" },
		shopFaces = { "N" },
		floors = { 3, 4 },
		seed = 200,
		last = true,
	})
	row(map, {
		x0 = -SQUARE_X,
		x1 = -4,
		z0 = SQUARE_Z0 - ARCADE,
		z1 = SQUARE_Z0,
		base = ARCADE_Y,
		fronts = { "N" },
		floors = { 2, 3 },
		seed = 210,
		noRoof = true,
		last = true,
	})
end

-- The arcade piers and arches along a side of the square.
local function arcade(map: Instance, z: number, x0: number, x1: number, cuts: { CityRows.Range })
	local stone = Color3.fromRGB(226, 216, 196)
	for _, piece in CityRows.without(x0, x1, cuts) do
		local length = piece[2] - piece[1]
		local bays = math.max(1, math.floor(length / 6 + 0.5))
		local bay = length / bays
		for i = 0, bays - 1 do
			CityProps.archway(
				map,
				Vector3.new(piece[1] + (i + 0.5) * bay, 0, z),
				0,
				bay - 1.4,
				6.5,
				2.2,
				bay,
				ARCADE_Y,
				1,
				stone,
				Enum.Material.Limestone
			)
		end
	end
end

-- The square ----------------------------------------------------------------------

local function clockTower(map: Instance)
	local stone = Color3.fromRGB(150, 140, 126)
	local t = TOWER
	MapKit.building(map, {
		name = "ClockTower",
		min = Vector3.new(t.x0, 0, t.z0),
		sizeX = t.sizeX,
		sizeZ = t.sizeZ,
		floors = t.floors,
		doors = { { side = "S", at = t.sizeX / 2, width = 5 }, { side = "N", at = t.sizeX / 2, width = 5 } },
		windows = {
			{ side = "E", at = 7 },
			{ side = "W", at = 7 },
			{ side = "N", at = 14 },
		},
		terrace = true,
		color = stone,
	})
	local top = t.floors * MapKit.FLOOR_HEIGHT
	local cx, cz = t.x0 + t.sizeX / 2, t.z0 + t.sizeZ / 2
	-- The clock on the south face: a dial, a ring of hours and two hands.
	local face = CFrame.new(cx, 22, t.z0 - 0.6) * CFrame.Angles(0, 0, 0)
	local dial = CityKit.detail(
		map,
		"ClockDial",
		Vector3.new(0.4, 9, 9),
		face * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(30, 60, 110),
		Enum.Material.SmoothPlastic
	)
	dial.Shape = Enum.PartType.Cylinder
	local ring = CityKit.detail(
		map,
		"ClockRing",
		Vector3.new(0.3, 10, 10),
		face * CFrame.new(0, 0, 0.12) * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(210, 170, 70),
		Enum.Material.Metal
	)
	ring.Shape = Enum.PartType.Cylinder
	CityKit.detail(
		map,
		"ClockHand",
		Vector3.new(0.4, 3.6, 0.2),
		face * CFrame.new(0, 1.6, -0.3) * CFrame.Angles(0, 0, math.rad(-30)),
		Color3.fromRGB(230, 200, 100),
		Enum.Material.Metal
	)
	CityKit.detail(
		map,
		"ClockHand",
		Vector3.new(0.4, 2.6, 0.2),
		face * CFrame.new(0.9, -0.6, -0.3) * CFrame.Angles(0, 0, math.rad(115)),
		Color3.fromRGB(230, 200, 100),
		Enum.Material.Metal
	)
	local glow = CityKit.detail(
		map,
		"ClockGlow",
		Vector3.new(0.2, 7, 7),
		face * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, math.pi / 2, 0),
		Color3.fromRGB(255, 230, 170),
		Enum.Material.Neon
	)
	glow.Shape = Enum.PartType.Cylinder
	glow.Transparency = 0.85
	glow:SetAttribute("LampGlow", true)
	-- The gallery: corner piers holding up a steep roof and a spire.
	local roofY = top + 10
	for _, corner in
		{
			{ t.x0, t.z0 },
			{ t.x0 + t.sizeX, t.z0 },
			{ t.x0, t.z0 + t.sizeZ },
			{ t.x0 + t.sizeX, t.z0 + t.sizeZ },
		}
	do
		MapKit.box(
			map,
			"GalleryPier",
			Vector3.new(corner[1] - 0.6, top, corner[2] - 0.6),
			Vector3.new(corner[1] + 0.6, roofY, corner[2] + 0.6),
			stone,
			Enum.Material.Limestone
		)
		CityKit.column(
			map,
			"Pinnacle",
			Vector3.new(corner[1], roofY, corner[2]),
			7,
			1.2,
			stone,
			Enum.Material.Limestone
		)
	end
	MapKit.box(
		map,
		"GalleryEaves",
		Vector3.new(t.x0 - 0.8, roofY - 0.6, t.z0 - 0.8),
		Vector3.new(t.x0 + t.sizeX + 0.8, roofY, t.z0 + t.sizeZ + 0.8),
		stone,
		Enum.Material.Limestone
	)
	roof(map, Vector2.new(t.x0, t.z0), Vector2.new(t.x0 + t.sizeX, t.z0 + t.sizeZ), roofY, 77)
	CityKit.column(
		map,
		"Spire",
		Vector3.new(cx, roofY + 6, cz),
		18,
		1.4,
		Color3.fromRGB(60, 70, 66),
		Enum.Material.Slate
	)
	CityKit.ball(
		map,
		"SpireBall",
		Vector3.new(cx, roofY + 24.5, cz),
		1.6,
		Color3.fromRGB(220, 180, 80),
		Enum.Material.Metal
	)
	local lantern = MapKit.lamp(map, Vector3.new(cx, top + 6, cz), Color3.fromRGB(255, 210, 150), 0.01, 30)
	lantern.Size = Vector3.new(1.6, 2, 1.6)
end

local function monument(map: Instance)
	local stone = Color3.fromRGB(110, 104, 98)
	local bronze = Color3.fromRGB(60, 80, 66)
	MapKit.box(
		map,
		"MonumentBase",
		Vector3.new(-6, 0, -24),
		Vector3.new(6, 1.2, -12),
		stone,
		Enum.Material.Granite
	)
	MapKit.box(
		map,
		"Monument",
		Vector3.new(-5, 1.2, -23),
		Vector3.new(5, 6.4, -13),
		stone,
		Enum.Material.Granite
	)
	MapKit.part(map, "Statue", Vector3.new(2.4, 7, 2), CFrame.new(0, 9.9, -18), bronze, Enum.Material.Metal)
	CityKit.ball(map, "StatueHead", Vector3.new(0, 14.2, -18), 1.6, bronze, Enum.Material.Metal)
	for _, offset in
		{ Vector3.new(-3.4, 0, -2), Vector3.new(3.4, 0, -2), Vector3.new(-3, 0, 2.6), Vector3.new(3, 0, 2.6) }
	do
		MapKit.part(
			map,
			"StatueFigure",
			Vector3.new(1.6, 4.2, 1.4),
			CFrame.new(Vector3.new(0, 8.5, -18) + offset),
			bronze,
			Enum.Material.Metal
		)
	end
end

local function squareLife(map: Instance)
	local rand = CityKit.random(91)
	-- Wooden market huts and benches.
	local wood = Color3.fromRGB(110, 76, 50)
	for _, spot in
		{ Vector3.new(-30, 0, -8), Vector3.new(30, 0, -8), Vector3.new(-26, 0, 28), Vector3.new(26, 0, 28) }
	do
		MapKit.box(
			map,
			"MarketHut",
			spot + Vector3.new(-4, 0, -2.5),
			spot + Vector3.new(4, 6.4, 2.5),
			wood,
			Enum.Material.WoodPlanks
		)
		local roofPart = Instance.new("WedgePart")
		roofPart.Name = "HutRoof"
		roofPart.Anchored = true
		roofPart.Size = Vector3.new(9, 2.2, 6)
		roofPart.CFrame = CFrame.new(spot + Vector3.new(0, 7.5, 0))
		roofPart.Color = Color3.fromRGB(120, 40, 36)
		roofPart.Material = Enum.Material.WoodPlanks
		roofPart.Parent = map
		CityKit.sign(
			map,
			CFrame.lookAt(spot + Vector3.new(0, 5.4, -2.65), spot + Vector3.new(0, 5.4, -10)),
			Vector2.new(6, 1.2),
			CityKit.pick(rand, SIGNS),
			CityKit.pick(rand, SIGN_COLORS),
			Enum.Font.Garamond,
			true
		)
	end
	for _, spot in
		{
			Vector3.new(-16, 0, -36 + 40),
			Vector3.new(16, 0, 4),
			Vector3.new(-36, 0, 12),
			Vector3.new(36, 0, 12),
		}
	do
		MapKit.part(
			map,
			"Bench",
			Vector3.new(5, 1.2, 1.6),
			CFrame.new(spot + Vector3.new(0, 0.65, 0)),
			wood,
			Enum.Material.WoodPlanks
		)
	end
	for _, spot in
		{ Vector3.new(-38, 0, -24), Vector3.new(38, 0, -24), Vector3.new(-38, 0, 34), Vector3.new(38, 0, 34) }
	do
		CityProps.tree(map, spot, 11, 8, rand, Color3.fromRGB(80, 110, 60))
	end
	-- Gas lamps round the square and strings of bulbs across it.
	for _, spot in
		{
			Vector3.new(-20, 0, -26),
			Vector3.new(20, 0, -26),
			Vector3.new(-40, 0, 6),
			Vector3.new(40, 0, 6),
			Vector3.new(-16, 0, 36),
			Vector3.new(16, 0, 36),
		}
	do
		MapKit.lamp(map, spot, Color3.fromRGB(255, 200, 130), 10, 30)
	end
	local bulbs = { Color3.fromRGB(255, 220, 160), Color3.fromRGB(255, 200, 120) }
	CityProps.lanterns(map, Vector3.new(-SQUARE_X, 12, -6), Vector3.new(-12, 14, 6), 10, 1.6, bulbs, rand)
	CityProps.lanterns(map, Vector3.new(12, 14, 6), Vector3.new(SQUARE_X, 12, -6), 10, 1.6, bulbs, rand)
	CityProps.lanterns(
		map,
		Vector3.new(-SQUARE_X, 12, 30),
		Vector3.new(SQUARE_X, 12, 30),
		22,
		2.2,
		bulbs,
		rand
	)
end

-- Streets -----------------------------------------------------------------------

local function tram(map: Instance)
	local red = Color3.fromRGB(176, 30, 36)
	local cream = Color3.fromRGB(236, 226, 196)
	MapKit.box(
		map,
		"Tram",
		Vector3.new(-16, 0.9, -94.4),
		Vector3.new(16, 5.4, -85.6),
		red,
		Enum.Material.Metal
	)
	MapKit.box(
		map,
		"Tram",
		Vector3.new(-16, 5.4, -94.4),
		Vector3.new(16, 9.6, -85.6),
		cream,
		Enum.Material.Metal
	)
	MapKit.box(
		map,
		"TramRoof",
		Vector3.new(-15.4, 9.6, -94),
		Vector3.new(15.4, 10.4, -86),
		Color3.fromRGB(150, 146, 140),
		Enum.Material.Metal
	)
	for _, z in { -94.45, -85.55 } do
		CityKit.detail(
			map,
			"TramWindows",
			Vector3.new(28, 2.6, 0.1),
			CFrame.new(0, 7.2, z),
			Color3.fromRGB(50, 56, 60),
			Enum.Material.Glass
		)
	end
	CityKit.detail(
		map,
		"Pantograph",
		Vector3.new(0.3, 6.4, 3),
		CFrame.new(0, 13.6, -90) * CFrame.Angles(math.rad(20), 0, 0),
		Color3.fromRGB(40, 40, 42),
		Enum.Material.Metal
	)
	for _, sx in { -1, 1 } do
		-- A newspaper kiosk each side of the tram breaks the pavement's
		-- long view; walkers step round it into the road.
		MapKit.box(
			map,
			"Kiosk",
			Vector3.new(sx * 22 - 3, 0.3, -84.4),
			Vector3.new(sx * 22 + 3, 8, -81.4),
			Color3.fromRGB(40, 70, 50),
			Enum.Material.Metal
		)
		CityKit.sign(
			map,
			CFrame.lookAt(Vector3.new(sx * 22, 6.6, -84.5), Vector3.new(sx * 22, 6.6, -95)),
			Vector2.new(5.4, 1.2),
			{ text = "NOVINY", sub = "NEWSPAPERS" },
			SIGN_COLORS[1],
			Enum.Font.Garamond,
			true
		)
		MapKit.box(
			map,
			"FlowerStall",
			Vector3.new(sx * 30 - 3, 0.3, -99.6),
			Vector3.new(sx * 30 + 3, 6, -95.2),
			Color3.fromRGB(70, 50, 40),
			Enum.Material.WoodPlanks
		)
		-- Tram stop shelters.
		local stop = Vector3.new(sx * 60, 0.3, -82)
		for _, dx in { -4, 4 } do
			MapKit.part(
				map,
				"ShelterPost",
				Vector3.new(0.3, 8, 0.3),
				CFrame.new(stop + Vector3.new(dx, 4, 0.6)),
				Color3.fromRGB(40, 44, 46),
				Enum.Material.Metal
			)
		end
		CityKit.detail(
			map,
			"ShelterRoof",
			Vector3.new(10, 0.3, 3.4),
			CFrame.new(stop + Vector3.new(0, 8, 0)),
			Color3.fromRGB(110, 140, 150),
			Enum.Material.Glass
		)
		for _, x in { 40, 90 } do
			MapKit.lamp(map, Vector3.new(sx * x, 0.3, -81), Color3.fromRGB(255, 200, 130), 11, 30)
		end
	end
	MapKit.car(map, "BoxVan", Vector3.new(-100, 0.05, -90), 90)
	MapKit.car(map, "CarArti", Vector3.new(100, 0.05, -90), -90)
end

local function lanesLife(map: Instance)
	for _, sx in { -1, 1 } do
		for _, spans in { LANE_A, LANE_B } do
			local first = spans[1]
			MapKit.lamp(
				map,
				Vector3.new(sx * (first.x0 + 22), 0, first.n - 0.8),
				Color3.fromRGB(255, 200, 130),
				9,
				22
			)
		end
		MapKit.lamp(
			map,
			Vector3.new(sx * 80, 0, NORTH_STREET[2] - 0.8),
			Color3.fromRGB(255, 200, 130),
			10,
			26
		)
		MapKit.prop(map, "OilBarrel", Vector3.new(sx * 100, 0, LANE_A[1].s + 1.6))
		MapKit.cover(
			map,
			"Crates",
			Vector3.new(sx * 60, 0, NORTH_STREET[1] + 2.5),
			Vector3.new(3, 3, 3),
			Color3.fromRGB(110, 76, 50),
			10
		)
	end
end

-- The palace closing the north streets, and the spires beyond.
local function palace(map: Instance)
	local cream = Color3.fromRGB(236, 226, 200)
	CityKit.block(map, {
		name = "Palace",
		min = Vector2.new(-PALACE_X, NORTH_STREET[1]),
		max = Vector2.new(PALACE_X, HALF_Z),
		floors = 4,
		color = cream,
		material = Enum.Material.Plaster,
		fronts = { "W", "E" },
		style = BACK,
		seed = 333,
	})
	roof(
		map,
		Vector2.new(-PALACE_X, NORTH_STREET[1]),
		Vector2.new(PALACE_X, HALF_Z),
		4 * PRAGUE.floorHeight + 1.4,
		334
	)
	-- A twin-spired church beyond the north edge (never entered).
	local dark = Color3.fromRGB(70, 66, 64)
	for _, x in { -14, 14 } do
		MapKit.box(
			map,
			"ChurchTower",
			Vector3.new(x - 6, 0, 140),
			Vector3.new(x + 6, 70, 152),
			Color3.fromRGB(170, 160, 150),
			Enum.Material.Limestone
		)
		-- A gothic spire: four tapering tiers and a needle.
		for tier = 0, 3 do
			local w = 10 - tier * 2.3
			MapKit.part(
				map,
				"ChurchSpire",
				Vector3.new(w, 9, w),
				CFrame.new(x, 74.5 + tier * 9, 146),
				dark,
				Enum.Material.Slate
			)
		end
		CityKit.column(map, "ChurchNeedle", Vector3.new(x, 106, 146), 4, 0.8, dark, Enum.Material.Slate)
		for _, corner in { { -5, -5 }, { 5, -5 }, { -5, 5 }, { 5, 5 } } do
			CityKit.column(
				map,
				"ChurchPinnacle",
				Vector3.new(x + corner[1], 70, 146 + corner[2]),
				14,
				1.6,
				dark,
				Enum.Material.Slate
			)
		end
		CityKit.ball(
			map,
			"ChurchBall",
			Vector3.new(x, 111, 146),
			2.4,
			Color3.fromRGB(220, 180, 80),
			Enum.Material.Metal
		)
	end
	MapKit.box(
		map,
		"ChurchNave",
		Vector3.new(-8, 0, 152),
		Vector3.new(8, 40, 200),
		Color3.fromRGB(170, 160, 150),
		Enum.Material.Limestone
	)
	CityProps.skyline(map, Vector2.new(HALF_X, HALF_Z), 1348, {
		Color3.fromRGB(232, 200, 140),
		Color3.fromRGB(226, 172, 160),
		Color3.fromRGB(240, 232, 214),
		Color3.fromRGB(200, 214, 228),
	}, Enum.Material.Plaster, NumberRange.new(30, 48), nil, { face = "N", half = 24 })
end

function OldClockSquare.build(map: Model)
	ground(map)
	westRows(map)
	arcade(map, SQUARE_Z0 - 0.5, -SQUARE_X, SQUARE_X, { { -4, 4 } })
	arcade(map, SQUARE_Z1 + 0.5, -SQUARE_X, SQUARE_X, { PASSAGE, { -PASSAGE[2], -PASSAGE[1] } })
	clockTower(map)
	monument(map)
	squareLife(map)
	tram(map)
	lanesLife(map)
	palace(map)
	CityRows.spawns(map, SPAWN_X, 0, { -90, -60, -30, 0, 24, 66 })
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 100)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), COBBLES, Enum.Material.Cobblestone)
	MapKit.menuShot(map, 1, Vector3.new(-36, 7, -22), Vector3.new(0, 30, 10))
	MapKit.menuShot(map, 2, Vector3.new(0, 3 * MapKit.FLOOR_HEIGHT + 5, 4), Vector3.new(-40, 10, -40))
	MapKit.menuShot(map, 3, Vector3.new(-110, 6, -30), Vector3.new(-70, 8, -30))
end

return OldClockSquare
