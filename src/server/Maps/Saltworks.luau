--!strict
-- Saltworks (grey box): a coastal desalination plant (GDD, Maps). Teams
-- spawn at the jetty (south) and the main gate (north). Lanes, west to east:
--   * a sunken trench along the west edge that flanks the ponds;
--   * the evaporation ponds: wide open, sightlines up to ~240 studs broken by
--     pipe racks, pump sheds and a low cross rack to crouch behind;
--   * the control building (two floors; the upper windows overlook the
--     ponds) and the pump hall with a catwalk;
--   * a service tunnel under the east side joining both halves.
-- Containers and sandbags give cover at both spawns. Target split 30% close
-- / 40% medium / 30% long. Sizes are placeholders for play tests.

local MapKit = require(script.Parent.MapKit)

local Saltworks = {}

Saltworks.id = "Saltworks"
Saltworks.displayName = "Saltworks"
-- Harsh coastal noon: bright sun through salt haze.
Saltworks.lighting = {
	clockTime = 12.5,
	brightness = 2.6,
	outdoorAmbient = Color3.fromRGB(150, 142, 128),
	colorShiftTop = Color3.fromRGB(255, 240, 210),
	atmosphereDensity = 0.32,
	atmosphereHaze = 2.6,
	atmosphereColor = Color3.fromRGB(225, 212, 188),
	atmosphereDecay = Color3.fromRGB(170, 150, 120),
	-- M6: bleached, warm grade and sun shafts through the salt haze.
	grade = { brightness = 0.04, contrast = 0.1, saturation = -0.05, tint = Color3.fromRGB(255, 246, 228) },
	bloom = { intensity = 0.5, size = 20, threshold = 2 },
	sunRays = { intensity = 0.06, spread = 0.6 },
	ambient = Color3.fromRGB(96, 90, 80),
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local TRENCH_X = -128 -- the trench runs from the west edge to here
local TRENCH_FLOOR = -6
local TUNNEL_X0, TUNNEL_X1 = 94, 106
local TUNNEL_Z = 72 -- the tunnel runs from -TUNNEL_Z to TUNNEL_Z
local TUNNEL_FLOOR = -10
local TUNNEL_RAMP = 12.5

local function ground(map: Model)
	local slab = function(x0: number, z0: number, x1: number, z1: number)
		MapKit.box(
			map,
			"Ground",
			Vector3.new(x0, -2, z0),
			Vector3.new(x1, 0, z1),
			MapKit.SAND,
			Enum.Material.Sand
		)
	end
	slab(TRENCH_X, -HALF_Z, TUNNEL_X0 - 1, HALF_Z) -- main yard
	slab(TUNNEL_X1 + 1, -HALF_Z, HALF_X, HALF_Z) -- east strip
	slab(TUNNEL_X0 - 1, -HALF_Z, TUNNEL_X1 + 1, -TUNNEL_Z) -- over the tunnel's ends
	slab(TUNNEL_X0 - 1, TUNNEL_Z, TUNNEL_X1 + 1, HALF_Z)
	slab(-HALF_X, -HALF_Z, TRENCH_X, -80) -- beyond the trench's ends
	slab(-HALF_X, 80, TRENCH_X, HALF_Z)
end

local function trench(map: Model)
	MapKit.box(
		map,
		"TrenchFloor",
		Vector3.new(-HALF_X, TRENCH_FLOOR - 1, -80),
		Vector3.new(TRENCH_X, TRENCH_FLOOR, 80),
		MapKit.SAND
	)
	MapKit.box(
		map,
		"TrenchWall",
		Vector3.new(TRENCH_X - 1, TRENCH_FLOOR, -80),
		Vector3.new(TRENCH_X, 0, 80),
		MapKit.WOOD
	)
	MapKit.stairs(
		map,
		"TrenchSteps",
		Vector3.new(-134, TRENCH_FLOOR, -72.5),
		Vector3.new(-134, 0, -80),
		8,
		MapKit.SAND
	)
	MapKit.stairs(
		map,
		"TrenchSteps",
		Vector3.new(-134, TRENCH_FLOOR, 72.5),
		Vector3.new(-134, 0, 80),
		8,
		MapKit.SAND
	)
	for _, z in { -50, -10, 30, 60 } do
		MapKit.cover(map, "Sandbags", Vector3.new(TRENCH_X + 2, 0, z), Vector3.new(2, 2.5, 6), MapKit.SAND)
	end
end

local function tunnel(map: Model)
	MapKit.box(
		map,
		"TunnelFloor",
		Vector3.new(TUNNEL_X0, TUNNEL_FLOOR - 1, -TUNNEL_Z),
		Vector3.new(TUNNEL_X1, TUNNEL_FLOOR, TUNNEL_Z),
		MapKit.CONCRETE
	)
	for _, x in { TUNNEL_X0 - 1, TUNNEL_X1 } do
		MapKit.box(
			map,
			"TunnelWall",
			Vector3.new(x, TUNNEL_FLOOR, -TUNNEL_Z),
			Vector3.new(x + 1, 0, TUNNEL_Z),
			MapKit.CONCRETE
		)
	end
	local roofEnd = TUNNEL_Z - TUNNEL_RAMP
	MapKit.box(
		map,
		"TunnelRoof",
		Vector3.new(TUNNEL_X0 - 1, -1, -roofEnd),
		Vector3.new(TUNNEL_X1 + 1, 0, roofEnd),
		MapKit.SAND
	)
	local middle = (TUNNEL_X0 + TUNNEL_X1) / 2
	local width = TUNNEL_X1 - TUNNEL_X0
	MapKit.stairs(
		map,
		"TunnelSteps",
		Vector3.new(middle, TUNNEL_FLOOR, -roofEnd),
		Vector3.new(middle, 0, -TUNNEL_Z),
		width,
		MapKit.CONCRETE
	)
	MapKit.stairs(
		map,
		"TunnelSteps",
		Vector3.new(middle, TUNNEL_FLOOR, roofEnd),
		Vector3.new(middle, 0, TUNNEL_Z),
		width,
		MapKit.CONCRETE
	)
	MapKit.cover(map, "Crates", Vector3.new(middle - 2, TUNNEL_FLOOR, -15), Vector3.new(4, 3, 4), MapKit.WOOD)
	MapKit.cover(map, "Crates", Vector3.new(middle + 2, TUNNEL_FLOOR, 20), Vector3.new(4, 3, 4), MapKit.WOOD)
end

local function ponds(map: Model)
	for _, x0 in { -120, -75, -30 } do
		for _, z0 in { -45, 10 } do
			local x1, z1 = x0 + 40, z0 + 35
			MapKit.box(
				map,
				"Brine",
				Vector3.new(x0, 0, z0),
				Vector3.new(x1, 0.3, z1),
				MapKit.WATER,
				Enum.Material.Glass
			)
			MapKit.wall(
				map,
				"Curb",
				Vector3.new(x0, 0, z0),
				Vector3.new(x1, 0, z0),
				1.5,
				{ { at = 20, width = 6, bottom = 0, top = 0 } }
			)
			MapKit.wall(
				map,
				"Curb",
				Vector3.new(x0, 0, z1),
				Vector3.new(x1, 0, z1),
				1.5,
				{ { at = 20, width = 6, bottom = 0, top = 0 } }
			)
			MapKit.wall(map, "Curb", Vector3.new(x0, 0, z0), Vector3.new(x0, 0, z1), 1.5)
			MapKit.wall(map, "Curb", Vector3.new(x1, 0, z0), Vector3.new(x1, 0, z1), 1.5)
		end
	end
	-- The long rack along the centre walkway (head height) and a low cross rack.
	for x = -125, 15, 14 do
		MapKit.cover(map, "RackPost", Vector3.new(x, 0, 0), Vector3.new(1, 8, 1), MapKit.RUST)
	end
	MapKit.box(map, "Pipe", Vector3.new(-125, 5.5, -1.5), Vector3.new(15, 7, 0), MapKit.METAL)
	MapKit.box(map, "Pipe", Vector3.new(-125, 6.5, 0.5), Vector3.new(15, 8, 2), MapKit.METAL)
	MapKit.box(map, "LowPipe", Vector3.new(-78, 2, -60), Vector3.new(-76, 3.5, 60), MapKit.METAL)
	for _, spot in { { -78, -50 }, { -78, 50 }, { -33, 0 }, { 12, -48 }, { 12, 48 } } do
		MapKit.cover(map, "PumpShed", Vector3.new(spot[1], 0, spot[2]), Vector3.new(6, 6, 6), MapKit.METAL)
	end
end

local function plant(map: Model)
	MapKit.building(map, {
		name = "ControlBuilding",
		min = Vector3.new(45, 0, -22),
		sizeX = 30,
		sizeZ = 44,
		floors = 2,
		doors = { { side = "W", at = 30 }, { side = "E", at = 22 }, { side = "N", at = 15 } },
		windows = {
			{ side = "W", at = 8 },
			{ side = "W", at = 16 },
			{ side = "W", at = 38 },
			{ side = "S", at = 22 },
			{ side = "N", at = 25 },
		},
		color = MapKit.CONCRETE,
	})
	local hall = MapKit.building(map, {
		name = "PumpHall",
		min = Vector3.new(40, 0, 45),
		sizeX = 50,
		sizeZ = 35,
		floors = 1,
		doors = {
			{ side = "S", at = 10, width = 6 },
			{ side = "S", at = 40, width = 6 },
			{ side = "E", at = 17 },
		},
		windows = { { side = "N", at = 25 } },
		color = MapKit.METAL,
	})
	-- Catwalk along the west and north walls, 8 studs up, reached by stairs.
	MapKit.stairs(hall, "CatwalkStairs", Vector3.new(43, 0, 50), Vector3.new(43, 8, 60), 4, MapKit.METAL)
	MapKit.box(hall, "Catwalk", Vector3.new(41, 7, 60), Vector3.new(45, 8, 79), MapKit.METAL)
	MapKit.box(hall, "Catwalk", Vector3.new(45, 7, 75), Vector3.new(89, 8, 79), MapKit.METAL)
	MapKit.box(hall, "CatwalkRail", Vector3.new(45, 8, 74.5), Vector3.new(89, 11, 75), MapKit.METAL)
	for _, spot in { { 58, 60 }, { 72, 58 } } do
		MapKit.cover(hall, "Pump", Vector3.new(spot[1], 0, spot[2]), Vector3.new(7, 6, 7), MapKit.RUST)
	end
end

local function container(map: Model, x: number, z: number, yaw: number, level: number?)
	local base = 8.5 * (level or 0)
	MapKit.cover(map, "Container", Vector3.new(x, base, z), Vector3.new(8, 8.5, 20), MapKit.RUST, yaw)
end

local function yards(map: Model)
	-- Jetty (south).
	MapKit.box(map, "Jetty", Vector3.new(-60, -1, -HALF_Z), Vector3.new(60, 0.2, -86), MapKit.WOOD)
	container(map, -20, -72, 90)
	container(map, 15, -76, 0)
	container(map, 40, -80, 90)
	container(map, 40, -80, 90, 1)
	container(map, 70, -66, 0)
	container(map, 125, -40, 0)
	-- Main gate (north).
	MapKit.wall(
		map,
		"Fence",
		Vector3.new(-HALF_X, 0, 94),
		Vector3.new(HALF_X, 0, 94),
		6,
		{ { at = 140, width = 16, bottom = 0, top = 6 } },
		MapKit.METAL
	)
	MapKit.cover(map, "GuardHut", Vector3.new(-14, 0, 86), Vector3.new(6, 8, 6), MapKit.CONCRETE)
	container(map, -45, 78, 90)
	container(map, 5, 74, 0)
	container(map, 25, 84, 90)
	container(map, 25, 84, 90, 1)
	container(map, 125, 40, 0)
	for _, spot in { { -10, -40 }, { 25, 0 }, { -10, 40 }, { 120, 0 } } do
		MapKit.cover(map, "Sandbags", Vector3.new(spot[1], 0, spot[2]), Vector3.new(6, 2.5, 2), MapKit.SAND)
	end
end

local function spawns(map: Model)
	local centre = Vector3.new(0, 0, 0)
	for _, x in { -100, -60, -30, 0, 20, 60 } do
		MapKit.spawn(map, Vector3.new(x, 0.5, -92), "Alpha", centre)
		MapKit.spawn(map, Vector3.new(x, 0.5, 89), "Bravo", centre)
	end
end

function Saltworks.build(map: Model)
	ground(map)
	trench(map)
	tunnel(map)
	ponds(map)
	plant(map)
	yards(map)
	spawns(map)
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 80)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), MapKit.SAND, Enum.Material.Sand)
	MapKit.weather(map, "Dust", Vector3.new(0, 2, 0), Vector2.new(2 * HALF_X, 2 * HALF_Z))
	MapKit.menuShot(map, 1, Vector3.new(-130, 30, -96), Vector3.new(30, 0, 20))
	MapKit.menuShot(map, 2, Vector3.new(130, 46, 96), Vector3.new(0, 0, 0))
	MapKit.menuShot(map, 3, Vector3.new(-60, 26, 0), Vector3.new(80, 5, -30))
end

return Saltworks
