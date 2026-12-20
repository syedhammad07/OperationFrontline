--!strict
-- Vessen Quay (grey box): a European canal district (GDD, Maps). A canal runs
-- west to east; teams spawn at each end. Lanes, north to south:
--   * North street with the tram and parked cars (long, broken sightlines);
--   * canal houses and the tram depot (indoor, two floors, one roof terrace);
--   * the promenade along the quay (the long lane, up to ~220 studs, broken
--     by planters);
--   * the canal itself: wade through waist-deep water, boats as cover, steps
--     up at both ends; two bridges cross it;
--   * houses and the café between the canal and Market Street, with doors on
--     both sides, so the street can be flanked from indoors;
--   * Market Street with stalls and parked cars.
-- Target split 60% close / 30% medium / 10% long. Sizes are placeholders for
-- play tests.

local MapKit = require(script.Parent.MapKit)

local VessenQuay = {}

VessenQuay.id = "VessenQuay"
VessenQuay.displayName = "Vessen Quay"
-- Overcast European afternoon: soft light, damp grey air.
VessenQuay.lighting = {
	clockTime = 15.5,
	brightness = 1.6,
	outdoorAmbient = Color3.fromRGB(120, 124, 132),
	colorShiftTop = Color3.fromRGB(190, 200, 215),
	atmosphereDensity = 0.38,
	atmosphereHaze = 2.2,
	atmosphereColor = Color3.fromRGB(170, 178, 188),
	atmosphereDecay = Color3.fromRGB(110, 118, 130),
	-- M6: cool, slightly muted grade under low cloud; warm lamps on the quay.
	grade = { brightness = 0.02, contrast = 0.12, saturation = -0.08, tint = Color3.fromRGB(235, 242, 255) },
	bloom = { intensity = 0.6, size = 24, threshold = 1.6 },
	ambient = Color3.fromRGB(80, 84, 92),
	clouds = { cover = 0.85, density = 0.55, color = Color3.fromRGB(200, 205, 215) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 130, 90
local CANAL_HALF = 12
local CANAL_FLOOR = -6

local function ground(map: Model)
	MapKit.box(
		map,
		"NorthBank",
		Vector3.new(-HALF_X, -8, CANAL_HALF),
		Vector3.new(HALF_X, 0, HALF_Z),
		MapKit.PAVING
	)
	MapKit.box(
		map,
		"SouthBank",
		Vector3.new(-HALF_X, -8, -HALF_Z),
		Vector3.new(HALF_X, 0, -CANAL_HALF),
		MapKit.PAVING
	)
	MapKit.box(
		map,
		"CanalFloor",
		Vector3.new(-HALF_X, CANAL_FLOOR - 3, -CANAL_HALF),
		Vector3.new(HALF_X, CANAL_FLOOR, CANAL_HALF),
		MapKit.CONCRETE
	)
	local water = MapKit.box(
		map,
		"Water",
		Vector3.new(-HALF_X, CANAL_FLOOR, -CANAL_HALF),
		Vector3.new(HALF_X, -2.5, CANAL_HALF),
		MapKit.WATER,
		Enum.Material.Glass
	)
	water.Transparency = 0.45
	water.CanCollide = false
	water.CanQuery = false -- bullets and line-of-sight checks pass through
	-- Steps out of the canal: two on each bank.
	for _, step in
		{
			{ x = -112, z = 10, dir = 1 },
			{ x = 52, z = 10, dir = 1 },
			{ x = -56, z = -10, dir = -1 },
			{ x = 104, z = -10, dir = -1 },
		}
	do
		MapKit.stairs(
			map,
			"CanalSteps",
			Vector3.new(step.x, CANAL_FLOOR, step.z),
			Vector3.new(step.x + 7.5 * step.dir, 0, step.z),
			4,
			MapKit.CONCRETE
		)
	end
end

local function bridges(map: Model)
	for _, x in { -45, 45 } do
		MapKit.box(
			map,
			"Bridge",
			Vector3.new(x - 5, -1, -CANAL_HALF - 2),
			Vector3.new(x + 5, 0, CANAL_HALF + 2),
			MapKit.BRICK
		)
		MapKit.box(
			map,
			"Railing",
			Vector3.new(x - 5, 0, -CANAL_HALF),
			Vector3.new(x - 4.5, 3, CANAL_HALF),
			MapKit.METAL
		)
		MapKit.box(
			map,
			"Railing",
			Vector3.new(x + 4.5, 0, -CANAL_HALF),
			Vector3.new(x + 5, 3, CANAL_HALF),
			MapKit.METAL
		)
	end
end

local function boat(map: Model, x: number, z: number)
	MapKit.box(
		map,
		"BoatHull",
		Vector3.new(x - 11, CANAL_FLOOR, z - 3.5),
		Vector3.new(x + 11, -1.5, z + 3.5),
		MapKit.WOOD
	)
	MapKit.box(
		map,
		"BoatCabin",
		Vector3.new(x - 5, -1.5, z - 2.5),
		Vector3.new(x + 3, 2, z + 2.5),
		MapKit.PLASTER
	)
end

local function promenade(map: Model)
	for _, x in { -100, -70, -20, 20, 70, 100 } do
		MapKit.cover(map, "Planter", Vector3.new(x, 0, 18), Vector3.new(6, 3, 3), MapKit.BRICK)
	end
	for _, x in { -85, -5, 85 } do
		MapKit.cover(map, "Bench", Vector3.new(x, 0, 21), Vector3.new(5, 1.5, 1.5), MapKit.WOOD)
	end
	for _, x in { -115, -60, -30, 30, 60, 115 } do
		MapKit.lamp(map, Vector3.new(x, 0, 14), Color3.fromRGB(255, 196, 120), 10, 22)
	end
end

local function northSide(map: Model)
	MapKit.building(map, {
		name = "CanalHouseA",
		min = Vector3.new(-95, 0, 30),
		sizeX = 24,
		sizeZ = 22,
		floors = 2,
		doors = { { side = "S", at = 20 }, { side = "N", at = 6 } },
		windows = { { side = "S", at = 8 }, { side = "N", at = 16 }, { side = "E", at = 11 } },
	})
	MapKit.building(map, {
		name = "CanalHouseTerrace",
		min = Vector3.new(-60, 0, 30),
		sizeX = 22,
		sizeZ = 22,
		floors = 2,
		terrace = true,
		doors = { { side = "S", at = 19 }, { side = "W", at = 11 } },
		windows = { { side = "S", at = 8 }, { side = "N", at = 11 }, { side = "E", at = 11 } },
		color = MapKit.BRICK,
	})
	MapKit.building(map, {
		name = "CanalHouseB",
		min = Vector3.new(-20, 0, 30),
		sizeX = 24,
		sizeZ = 22,
		floors = 2,
		doors = { { side = "S", at = 20 }, { side = "E", at = 11 } },
		windows = { { side = "S", at = 8 }, { side = "N", at = 12 }, { side = "W", at = 11 } },
	})
	MapKit.building(map, {
		name = "CanalHouseC",
		min = Vector3.new(25, 0, 30),
		sizeX = 22,
		sizeZ = 22,
		floors = 2,
		doors = { { side = "S", at = 19 }, { side = "N", at = 6 } },
		windows = { { side = "S", at = 8 }, { side = "W", at = 11 } },
		color = MapKit.BRICK,
	})
	MapKit.building(map, {
		name = "TramDepot",
		min = Vector3.new(60, 0, 30),
		sizeX = 40,
		sizeZ = 30,
		floors = 1,
		doors = {
			{ side = "S", at = 10, width = 8 },
			{ side = "S", at = 30, width = 8 },
			{ side = "N", at = 20, width = 8 },
			{ side = "W", at = 15 },
		},
		windows = { { side = "E", at = 15 } },
		color = MapKit.METAL,
	})
	-- North street: tram, rails and parked cars.
	MapKit.box(map, "Rail", Vector3.new(-HALF_X, 0, 70), Vector3.new(HALF_X, 0.3, 70.5), MapKit.METAL)
	MapKit.box(map, "Rail", Vector3.new(-HALF_X, 0, 74.5), Vector3.new(HALF_X, 0.3, 75), MapKit.METAL)
	MapKit.cover(map, "Tram", Vector3.new(-30, 0, 72.5), Vector3.new(28, 9, 6), MapKit.PLASTER)
	MapKit.cover(map, "Car", Vector3.new(30, 0, 82), Vector3.new(10, 4, 5), MapKit.METAL)
	MapKit.cover(map, "Car", Vector3.new(-90, 0, 80), Vector3.new(10, 4, 5), MapKit.RUST)
	MapKit.cover(map, "Kiosk", Vector3.new(85, 0, 80), Vector3.new(6, 7, 6), MapKit.WOOD)
end

local function southSide(map: Model)
	MapKit.building(map, {
		name = "QuayHouseA",
		min = Vector3.new(-100, 0, -40),
		sizeX = 22,
		sizeZ = 22,
		floors = 2,
		doors = { { side = "N", at = 18 }, { side = "S", at = 18 } },
		windows = { { side = "N", at = 8 }, { side = "E", at = 11 } },
	})
	MapKit.building(map, {
		name = "Cafe",
		min = Vector3.new(-50, 0, -40),
		sizeX = 30,
		sizeZ = 22,
		floors = 1,
		doors = {
			{ side = "N", at = 8, width = 6 },
			{ side = "N", at = 22, width = 6 },
			{ side = "S", at = 15 },
		},
		windows = { { side = "N", at = 15 }, { side = "W", at = 11 } },
		color = MapKit.PLASTER,
	})
	MapKit.building(map, {
		name = "QuayHouseTerrace",
		min = Vector3.new(0, 0, -40),
		sizeX = 22,
		sizeZ = 22,
		floors = 2,
		terrace = true,
		doors = { { side = "N", at = 18 }, { side = "S", at = 18 } },
		windows = { { side = "N", at = 8 }, { side = "W", at = 11 } },
		color = MapKit.BRICK,
	})
	MapKit.building(map, {
		name = "QuayHouseB",
		min = Vector3.new(40, 0, -40),
		sizeX = 24,
		sizeZ = 22,
		floors = 2,
		doors = { { side = "N", at = 19 }, { side = "S", at = 20 }, { side = "E", at = 11 } },
		windows = { { side = "N", at = 8 }, { side = "W", at = 11 } },
	})
	-- Market Street: stalls, parked cars and a closed row of shopfronts.
	for _, x in { -110, -75, -30, 10, 30, 75 } do
		MapKit.cover(map, "Stall", Vector3.new(x, 0, -55), Vector3.new(6, 4, 4), MapKit.WOOD)
	end
	for _, spot in { { -90, -65 }, { -10, -66 }, { 60, -64 } } do
		MapKit.cover(map, "Car", Vector3.new(spot[1], 0, spot[2]), Vector3.new(10, 4, 5), MapKit.METAL)
	end
	for index, x in { -105, -65, -25, 15, 55, 95 } do
		local height = if index % 2 == 0 then 14 else 18
		MapKit.box(
			map,
			"Shopfront",
			Vector3.new(x - 18, 0, -HALF_Z),
			Vector3.new(x + 18, height, -74),
			MapKit.PLASTER
		)
	end
end

local function spawns(map: Model)
	local centre = Vector3.new(0, 0, 0)
	for _, z in { 30, 45, 70, -30, -55, -66 } do
		MapKit.spawn(map, Vector3.new(-121, 0.5, z), "Alpha", centre)
		MapKit.spawn(map, Vector3.new(121, 0.5, z), "Bravo", centre)
	end
end

function VessenQuay.build(map: Model)
	ground(map)
	bridges(map)
	boat(map, -15, -4)
	boat(map, 80, 4)
	promenade(map)
	northSide(map)
	southSide(map)
	spawns(map)
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 80)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), MapKit.PAVING, Enum.Material.Pavement)
	MapKit.menuShot(map, 1, Vector3.new(-125, 22, 0), Vector3.new(40, 4, 0))
	MapKit.menuShot(map, 2, Vector3.new(60, 42, 86), Vector3.new(-20, 0, 10))
	MapKit.menuShot(map, 3, Vector3.new(110, 28, -86), Vector3.new(0, 4, -10))
end

return VessenQuay
