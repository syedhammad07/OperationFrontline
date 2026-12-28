--!strict
-- Kill House (map 13): an indoor close-quarters training hall under one steel
-- roof, with no way out and no sky. The west and east halves mirror each
-- other. Routes, from one ready room to the other:
--   * the drill hall in the middle (open, tall), with a catwalk across it
--     between two decks that can be climbed from the hall and from the maze;
--   * the cells under the decks (tight, low), four to a side;
--   * the vehicle bay along the north wall, broken up by screens (long);
--   * the maze along the south wall: small rooms with doors out of line.
-- `u` below is the distance from the middle line; `side` says which half.

local CityKit = require(script.Parent.CityKit)
local Kit = require(script.Parent.KillHouseKit)
local MapKit = require(script.Parent.MapKit)

local KillHouse = {}

KillHouse.id = "KillHouse"
KillHouse.displayName = "Kill House"
KillHouse.city = "Training facility"
KillHouse.enclosed = true
-- No daylight gets in, so it looks the same at any hour (`indoors`).
KillHouse.lighting = {
	indoors = true,
	clockTime = 13,
	brightness = 1.2,
	outdoorAmbient = Color3.fromRGB(100, 102, 108),
	colorShiftTop = Color3.fromRGB(255, 246, 232),
	atmosphereDensity = 0.12,
	atmosphereHaze = 0.4,
	atmosphereColor = Color3.fromRGB(150, 156, 166),
	atmosphereDecay = Color3.fromRGB(80, 84, 92),
	grade = { brightness = 0.01, contrast = 0.06, saturation = 0.03, tint = Color3.fromRGB(255, 250, 242) },
	bloom = { intensity = 0.3, size = 18, threshold = 1.6 },
	ambient = Color3.fromRGB(96, 98, 104),
	exposure = 0.1,
} :: MapKit.Lighting

local HALF_X, HALF_Z = 92, 60
local ROOF = 28 -- underside
local SHELL = 2
local DECK = 12 -- top of the upper floor
local HALL_X, HALL_Z = 24, 24 -- the drill hall's walls
local DECK_X = 48 -- the decks lie between HALL_X and here
local READY_X, BASE_X = 56, 72
local NORTH, SOUTH = 40, -42 -- walls of the bay and of the back row of the maze
local BAFFLE = 31 -- screens in front of the ready rooms' side doors
local RAIL = 3.2

local BLUE = Color3.fromRGB(58, 100, 150)
local ORANGE = Color3.fromRGB(196, 112, 44)
local YELLOW = Color3.fromRGB(214, 172, 52)
local FLOOR = Color3.fromRGB(116, 118, 120)
local SHEET = Color3.fromRGB(92, 104, 112)
local GIRDER = Color3.fromRGB(70, 76, 82)
local PAINT = Enum.Material.SmoothPlastic

type Gap = Kit.Gap

local function door(at: number, width: number?, hung: boolean?): Gap
	return { at = at, width = width or 5, kind = "Door", hung = hung }
end

local function window(at: number, width: number?): Gap
	return { at = at, width = width or 4, kind = "Window" }
end

local function open(at: number, width: number): Gap
	return { at = at, width = width, kind = "Open" }
end

-- A wall along z in one half, `u` from the middle.
local function across(
	map: Instance,
	side: number,
	u: number,
	z0: number,
	z1: number,
	finish: Kit.Finish,
	gaps: { Gap }?,
	base: number?,
	height: number?
)
	Kit.wall(map, false, side * u, z0, z1, finish, gaps, base, height)
end

-- A wall along x in one half; gaps are given by their `u` too.
local function along(
	map: Instance,
	side: number,
	z: number,
	u0: number,
	u1: number,
	finish: Kit.Finish,
	gaps: { Gap }?,
	base: number?,
	height: number?
)
	local placed: { Gap } = {}
	for _, gap in gaps or {} do
		table.insert(placed, { at = side * gap.at, width = gap.width, kind = gap.kind, hung = gap.hung })
	end
	Kit.wall(
		map,
		true,
		z,
		math.min(side * u0, side * u1),
		math.max(side * u0, side * u1),
		finish,
		placed,
		base,
		height
	)
end

local function paint(map: Instance, a: Vector3, b: Vector3, color: Color3)
	CityKit.decor(MapKit.box(map, "FloorPaint", a, b + Vector3.new(0, 0.03, 0), color, PAINT))
end

-- The steel hall around everything: floor, walls, girders and one thick roof
-- laid over the tops of the walls, so there is no seam to see out by.
local function shell(map: Instance)
	local x, z = HALF_X, HALF_Z
	MapKit.box(
		map,
		"HallFloor",
		Vector3.new(-x - SHELL, -1, -z - SHELL),
		Vector3.new(x + SHELL, 0, z + SHELL),
		FLOOR,
		Enum.Material.Concrete
	)
	MapKit.box(
		map,
		"ShellRoof",
		Vector3.new(-x - SHELL, ROOF, -z - SHELL),
		Vector3.new(x + SHELL, ROOF + 2, z + SHELL),
		GIRDER,
		Enum.Material.Metal
	)
	for _, s in { -1, 1 } do
		MapKit.box(
			map,
			"ShellWall",
			Vector3.new(-x - SHELL, 0, s * z),
			Vector3.new(x + SHELL, ROOF, s * (z + SHELL)),
			SHEET,
			Enum.Material.Metal
		)
		MapKit.box(
			map,
			"ShellWall",
			Vector3.new(s * x, 0, -z),
			Vector3.new(s * (x + SHELL), ROOF, z),
			SHEET,
			Enum.Material.Metal
		)
	end
	for column = -3, 3 do
		local at = column * 28
		CityKit.decor(
			MapKit.box(
				map,
				"GirderBeam",
				Vector3.new(at - 0.5, ROOF - 1.8, -z),
				Vector3.new(at + 0.5, ROOF, z),
				GIRDER,
				Enum.Material.Metal
			)
		)
		for _, s in { -1, 1 } do
			CityKit.decor(
				MapKit.box(
					map,
					"GirderPost",
					Vector3.new(at - 0.5, 0, s * (z - 0.7)),
					Vector3.new(at + 0.5, ROOF, s * z),
					GIRDER,
					Enum.Material.Metal
				)
			)
		end
	end
	MapKit.boundary(map, Vector2.new(-x, -z), Vector2.new(x, z), ROOF)
end

-- The room a team starts in, the screens that keep its doors from being
-- watched, and the ready room in front of it.
local function base(map: Instance, side: number, color: Color3)
	across(map, side, BASE_X, -HALL_Z, HALL_Z, Kit.BLOCK, { door(-19), door(19) })
	across(map, side, READY_X, -HALL_Z, HALL_Z, Kit.BLOCK, { door(0, 6, true) })
	for _, s in { -1, 1 } do
		along(map, side, s * HALL_Z, BASE_X, HALF_X, Kit.BLOCK, { door(77, 6) })
		along(map, side, s * HALL_Z, READY_X, BASE_X, Kit.BLOCK)
		along(map, side, s * BAFFLE, BASE_X - 2, 86, Kit.BLOCK)
	end
	MapKit.box(
		map,
		"HouseFloor",
		Vector3.new(side * (DECK_X + 0.4), DECK - 1, -BAFFLE),
		Vector3.new(side * HALF_X, DECK, BAFFLE),
		GIRDER,
		Enum.Material.Metal
	)
	paint(
		map,
		Vector3.new(side * (HALF_X - 9), 0, -22),
		Vector3.new(side * HALF_X, 0, 22),
		color:Lerp(FLOOR, 0.35)
	)
	for index = -2, 2 do
		Kit.lockers(
			map,
			Vector3.new(side * (HALF_X - 0.8), 0, index * 8.6),
			Vector3.new(-side, 0, 0),
			3,
			color:Lerp(GIRDER, 0.45)
		)
	end
	for _, z in { -20, -12, -4, 4, 12, 20 } do
		MapKit.spawn(
			map,
			Vector3.new(side * 86, 0, z),
			if side < 0 then "Alpha" else "Bravo",
			Vector3.new(0, 0, z)
		)
	end
	Kit.bench(map, Vector3.new(side * 64, 0, 12), 7, 90)
	Kit.bench(map, Vector3.new(side * 64, 0, -12), 7, 90)
	Kit.shelf(map, Vector3.new(side * 64, 0, HALL_Z - 1.5), Vector3.new(0, 0, -1), 8)
	Kit.shelf(map, Vector3.new(side * 64, 0, -HALL_Z + 1.5), Vector3.new(0, 0, 1), 8)
	for _, z in { -14, 0, 14 } do
		Kit.strip(map, Vector3.new(side * 82, DECK - 1.2, z), false, 26, 0.75)
		Kit.strip(map, Vector3.new(side * 64, DECK - 1.2, z), false, 22, 0.7)
	end
	for _, s in { -1, 1 } do
		Kit.strip(map, Vector3.new(side * 80, DECK - 1.2, s * 27.5), true, 20, 0.7)
	end
end

-- Four low cells and the passage behind them, with the deck on top.
local function cells(map: Instance, side: number)
	across(map, side, HALL_X, -HALL_Z, HALL_Z, Kit.BLOCK, { door(-14), door(8), window(-5, 5), window(14.5) })
	across(map, side, 36, -HALL_Z, HALL_Z, Kit.PLY, { door(18), door(-19), window(7), window(-8) })
	across(map, side, DECK_X, -HALL_Z, HALL_Z, Kit.BLOCK, { door(6, 5, true), door(-10, 5, true) })
	along(map, side, 0, HALL_X, DECK_X, Kit.PLY, { door(30), window(42) })
	along(map, side, HALL_Z, HALL_X, DECK_X, Kit.BLOCK, { door(30) })
	along(map, side, -HALL_Z, HALL_X, DECK_X, Kit.BLOCK)
	MapKit.box(
		map,
		"HouseFloor",
		Vector3.new(side * HALL_X, DECK - 1, -HALL_Z),
		Vector3.new(side * (DECK_X + 0.4), DECK, HALL_Z),
		GIRDER,
		Enum.Material.Metal
	)
	for _, u in { 30, 42 } do
		for _, z in { -12, 12 } do
			Kit.strip(map, Vector3.new(side * u, DECK - 1.2, z), false, 18, 0.7)
			Kit.room(map, Vector3.new(side * u, 0, z))
		end
	end
	Kit.strip(map, Vector3.new(side * 52, DECK - 1.2, 12), false, 20, 0.7)
	Kit.strip(map, Vector3.new(side * 52, DECK - 1.2, -12), false, 20, 0.7)
	Kit.target(map, Vector3.new(side * 45.5, 0, 21), side * 45, true)
	Kit.target(map, Vector3.new(side * 26.5, 0, -21.5), side * -140, false)
	Kit.target(map, Vector3.new(side * 45.5, 0, -3), side * 90, true)
	MapKit.box(
		map,
		"Partition",
		Vector3.new(side * 40, 0, 16),
		Vector3.new(side * 47.6, 4.2, 16.6),
		Kit.PLY.color,
		Kit.PLY.material
	)
	Kit.crate(map, Vector3.new(side * 33, 0, -5), 3, 10)
end

-- The deck over the cells: rails to duck behind, a closed back wall, and two
-- ways up.
local function deck(map: Instance, side: number)
	local steel = Kit.PLATE
	across(map, side, HALL_X + 0.4, -HALL_Z, -3.4, steel, nil, DECK, RAIL)
	across(map, side, HALL_X + 0.4, 3.4, 18.6, steel, nil, DECK, RAIL)
	along(map, side, HALL_Z - 0.4, HALL_X, DECK_X, steel, nil, DECK, RAIL)
	along(map, side, -HALL_Z + 0.4, HALL_X, 42, steel, nil, DECK, RAIL)
	across(map, side, DECK_X, -HALL_Z, HALL_Z, Kit.PLATE, nil, DECK, ROOF - DECK)
	for _, s in { -1, 1 } do
		along(map, side, s * HALL_Z, DECK_X, HALF_X, Kit.PLATE, nil, DECK, ROOF - DECK)
	end
	MapKit.stairs(
		map,
		"Stairs",
		Vector3.new(side * 8, 0, 21.4),
		Vector3.new(side * HALL_X, DECK, 21.4),
		5,
		GIRDER
	)
	MapKit.stairs(map, "Stairs", Vector3.new(side * 26, 0, -27), Vector3.new(side * 42, DECK, -27), 5, GIRDER)
	MapKit.box(
		map,
		"Landing",
		Vector3.new(side * 42, 0, -29.5),
		Vector3.new(side * DECK_X, DECK, -HALL_Z),
		GIRDER,
		Enum.Material.Metal
	)
	along(map, side, -29.7, 36, DECK_X, steel, nil, DECK, RAIL)
	Kit.crate(map, Vector3.new(side * 40, DECK, 13), 4, 8)
	Kit.crate(map, Vector3.new(side * 36, DECK, -10), 4, -12)
	MapKit.prop(map, "OilBarrel", Vector3.new(side * 45.6, DECK, 20), 0)
	Kit.room(map, Vector3.new(side * 33, DECK, 5))
end

local function hall(map: Instance)
	Kit.wall(map, true, HALL_Z, -HALL_X, HALL_X, Kit.BLOCK, { door(0, 6) })
	Kit.wall(map, true, -HALL_Z, -HALL_X, HALL_X, Kit.BLOCK, { door(-12), door(12) })
	MapKit.box(
		map,
		"Catwalk",
		Vector3.new(-HALL_X, DECK - 0.6, -3),
		Vector3.new(HALL_X, DECK, 3),
		GIRDER,
		Enum.Material.DiamondPlate
	)
	for _, s in { -1, 1 } do
		Kit.wall(map, true, s * 3.2, -HALL_X, HALL_X, Kit.PLATE, nil, DECK - 0.6, 3)
		CityKit.decor(
			MapKit.box(
				map,
				"CatwalkEdge",
				Vector3.new(-HALL_X, DECK - 1, s * 3.65),
				Vector3.new(HALL_X, DECK - 0.4, s * 3.75),
				YELLOW,
				PAINT
			)
		)
		MapKit.propCover(map, "ConcreteBarrier", Vector3.new(s * 13, 0, 9), 90, 1, Vector3.new(2.2, 3.3, 10))
		Kit.crate(map, Vector3.new(s * 9, 0, -8), 4, s * 14)
		Kit.crate(map, Vector3.new(s * 18, 0, -9), 4, s * -8)
		MapKit.prop(map, "TireStack", Vector3.new(s * 5, 0, -19), 20)
		for _, z in { -14, 14 } do
			Kit.strip(map, Vector3.new(s * 13, ROOF - 3, z), true, 44, 1, ROOF)
		end
	end
	MapKit.propCover(map, "SandbagBarrier", Vector3.new(0, 0, 13), 0, 0.85, Vector3.new(16.5, 4, 2.9))
	Kit.strip(map, Vector3.new(0, DECK - 1.2, 0), true, 24, 0.8)
	paint(map, Vector3.new(-6, 0, -6), Vector3.new(6, 0, -5.6), YELLOW)
	paint(map, Vector3.new(-6, 0, 5.6), Vector3.new(6, 0, 6), YELLOW)
	paint(map, Vector3.new(-6, 0, -5.6), Vector3.new(-5.6, 0, 5.6), YELLOW)
	paint(map, Vector3.new(5.6, 0, -5.6), Vector3.new(6, 0, 5.6), YELLOW)
end

-- North: a row of offices, then the long vehicle bay.
local function north(map: Instance, side: number)
	along(map, side, NORTH, 0, BASE_X - 2, Kit.BRICKS, { door(9), window(25, 5), door(44), window(62, 5) })
	across(map, side, 14, HALL_Z, NORTH, Kit.PLY, { door(32, 5, true) })
	across(map, side, 36, HALL_Z, NORTH, Kit.PLY, { door(28) })
	across(map, side, READY_X, HALL_Z, NORTH, Kit.BLOCK, { door(36) })
	across(map, side, BASE_X - 2, HALL_Z, NORTH, Kit.BLOCK, { door(36.4, 5, true) })
	across(map, side, 22, NORTH, 51, Kit.PLATE, nil, 0, 14)
	across(map, side, 46, 49, HALF_Z, Kit.PLATE, nil, 0, 14)
	Kit.bench(map, Vector3.new(side * 25, 0, 31), 8)
	Kit.bottles(map, Vector3.new(side * 25 - 2, 3.15, 31), Vector3.new(1, 0, 0), 5)
	Kit.shelf(map, Vector3.new(side * 63, 0, 26), Vector3.new(0, 0, 1), 10)
	Kit.lockers(map, Vector3.new(side * 43, 0, 25.4), Vector3.new(0, 0, 1), 3, GIRDER)
	Kit.crate(map, Vector3.new(side * 34, 0, 54), 4, 6)
	Kit.crate(map, Vector3.new(side * 30, 0, 57), 4, -4)
	MapKit.propCover(map, "ConcreteBarrier", Vector3.new(side * 56, 0, 47), 90, 1, Vector3.new(2.2, 3.3, 10))
	Kit.crate(map, Vector3.new(side * 74, 0, 47), 4, 12)
	Kit.crate(map, Vector3.new(side * 84, 0, 39), 4, -9)
	MapKit.prop(map, "Pallet", Vector3.new(side * 64, 0, 56), 90)
	MapKit.prop(map, "OilBarrel", Vector3.new(side * 48.5, 0, 57.6), 0)
	MapKit.prop(map, "OilBarrel", Vector3.new(side * 50.8, 0, 57.8), 40)
	MapKit.prop(map, "TireStack", Vector3.new(side * 88.8, 0, 56.8), 0)
	MapKit.prop(map, "Cone", Vector3.new(side * 25, 0, 45), 0)
	paint(map, Vector3.new(side * 2, 0, 49.8), Vector3.new(side * 88, 0, 50.2), YELLOW)
	for _, u in { 12, 36, 60, 82 } do
		Kit.strip(map, Vector3.new(side * u, ROOF - 3, 50), true, 40, 0.95, ROOF)
	end
	for _, u in { 25, 46, 63 } do
		Kit.strip(map, Vector3.new(side * u, 14, 32), true, 24, 0.75, ROOF)
	end
	Kit.room(map, Vector3.new(side * 25, 0, 36))
	Kit.room(map, Vector3.new(side * 46, 0, 33))
	Kit.room(map, Vector3.new(side * 62, 0, 34))
end

-- South: the maze, two rows of rooms whose doors never line up.
local function south(map: Instance, side: number)
	along(map, side, SOUTH, 0, BASE_X - 2, Kit.PLY, { door(13), door(34, 5, true), door(60) })
	across(map, side, 20, SOUTH, -HALL_Z, Kit.BRICKS, { door(-38) })
	across(map, side, DECK_X, SOUTH, -HALL_Z, Kit.PLY, { door(-36) })
	across(map, side, BASE_X - 2, SOUTH, -HALL_Z, Kit.BLOCK, { door(-37.4, 5, true) })
	across(map, side, 20, -HALF_Z, SOUTH, Kit.PLY, { door(-56) })
	across(map, side, DECK_X, -HALF_Z, SOUTH, Kit.BRICKS, { door(-47) })
	across(map, side, BASE_X - 2, -HALF_Z, SOUTH, Kit.BLOCK, { open(-53, 7) })
	MapKit.box(
		map,
		"Partition",
		Vector3.new(side * 27, 0, -52),
		Vector3.new(side * 39, 5, -51.4),
		Kit.PLY.color,
		Kit.PLY.material
	)
	MapKit.box(
		map,
		"Partition",
		Vector3.new(side * 57.4, 0, -58),
		Vector3.new(side * 58, 5, -49),
		Kit.PLY.color,
		Kit.PLY.material
	)
	Kit.crate(map, Vector3.new(side * 66, 0, -45), 3.4, 0)
	Kit.crate(map, Vector3.new(side * 64, 0, -31), 4, 9)
	Kit.crate(map, Vector3.new(side * 80, 0, -44), 4, -12)
	MapKit.propCover(map, "ConcreteBarrier", Vector3.new(side * 81, 0, -53), 20, 1, Vector3.new(10, 3.3, 2.2))
	MapKit.prop(map, "OilBarrel", Vector3.new(side * 23, 0, -57.6), 0)
	MapKit.prop(map, "TireStack", Vector3.new(side * 44.8, 0, -56.6), 0)
	MapKit.prop(map, "Pallet", Vector3.new(side * 88, 0, -36), 0)
	Kit.shelf(map, Vector3.new(side * 33, 0, -40.4), Vector3.new(0, 0, 1), 6)
	Kit.target(map, Vector3.new(side * 45, 0, -45), side * 60, true)
	Kit.target(map, Vector3.new(side * 53, 0, -57), side * -140, false)
	Kit.target(map, Vector3.new(side * 22.4, 0, -45), side * -60, true)
	for _, u in { 10, 34, 59, 81 } do
		Kit.strip(map, Vector3.new(side * u, 15, -51), true, 26, 0.8, ROOF)
	end
	for _, u in { 10, 34, 59 } do
		Kit.strip(map, Vector3.new(side * u, 17, -35), true, 26, 0.75, ROOF)
	end
	Kit.room(map, Vector3.new(side * 34, 0, -34))
	Kit.room(map, Vector3.new(side * 56, 0, -34))
	Kit.room(map, Vector3.new(side * 34, 0, -47))
	Kit.room(map, Vector3.new(side * 53, 0, -51))
end

-- What stands on the middle line: the briefing room, a wreck in the bay to
-- clear, the shooting gallery and the last room of the maze.
local function middle(map: Instance)
	Kit.bench(map, Vector3.new(0, 0, 34), 9)
	Kit.strip(map, Vector3.new(0, 14, 32), true, 24, 0.75, ROOF)
	MapKit.propCover(map, "WreckedCar", Vector3.new(0, 0, 50), 0, 1, Vector3.new(15.8, 7, 7.9))
	for index = -2, 2 do
		Kit.target(map, Vector3.new(index * 3.4, 0, -26), 180, index % 2 == 0)
	end
	Kit.bench(map, Vector3.new(0, 0, -39), 12)
	Kit.bottles(map, Vector3.new(-4.5, 3.15, -39), Vector3.new(1.5, 0, 0), 7)
	Kit.crate(map, Vector3.new(0, 0, -51), 4, 0)
	Kit.crate(map, Vector3.new(4.1, 0, -51.6), 4, 6)
	Kit.crate(map, Vector3.new(-4.2, 0, -50.5), 4, -5)
	Kit.room(map, Vector3.new(0, 0, 28.5))
	Kit.room(map, Vector3.new(0, 0, -33))
end

local function signs(map: Instance, side: number, color: Color3)
	local letter = if side < 0 then "W" else "E"
	local inward = Vector3.new(-side, 0, 0)
	for index, spot in
		{
			{ at = Vector3.new(side * (HALL_X - 0.55), 9.4, 8), face = inward },
			{ at = Vector3.new(side * (HALL_X - 0.55), 9.4, -14), face = inward },
			{ at = Vector3.new(side * 30, 9.4, HALL_Z + 0.55), face = Vector3.new(0, 0, 1) },
			{ at = Vector3.new(side * 44, 9.4, NORTH + 0.55), face = Vector3.new(0, 0, 1) },
			{ at = Vector3.new(side * 34, 9.4, SOUTH + 0.55), face = Vector3.new(0, 0, 1) },
		}
	do
		Kit.label(map, spot.at, spot.face, `{letter}{index}`, color)
	end
end

function KillHouse.build(map: Model)
	shell(map)
	hall(map)
	middle(map)
	for _, side in { -1, 1 } do
		local color = if side < 0 then BLUE else ORANGE
		base(map, side, color)
		cells(map, side)
		deck(map, side)
		north(map, side)
		south(map, side)
		signs(map, side, color)
	end
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") then
			item:SetAttribute("House", true)
		end
	end
	MapKit.menuShot(map, 1, Vector3.new(-14, 19, -18), Vector3.new(20, 8, 18))
	MapKit.menuShot(map, 2, Vector3.new(70, 17, 55), Vector3.new(0, 4, 44))
	MapKit.menuShot(map, 3, Vector3.new(-60, 21, -43), Vector3.new(20, 3, -38))
end

return KillHouse
