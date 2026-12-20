--!strict
-- Frostline Yard (M6): a snowed-in rail yard under a grey sky, with snow
-- falling. Teams spawn behind container stacks at the west and east ends.
-- Lanes, north to south:
--   * the engine shed along the north edge (indoor, doors at both ends and
--     onto the tracks): close range;
--   * two tracks of parked wagons: medium range, broken lines of sight with
--     gaps between wagons to cross through;
--   * the signal box in the middle (two floors and a roof terrace over the
--     whole yard): the high ground;
--   * two more tracks, then the fuel depot's tanks and snow banks along the
--     south edge: the long lane.
-- Built only from parts and Roblox materials; no terrain.

local MapKit = require(script.Parent.MapKit)

local FrostlineYard = {}

FrostlineYard.id = "FrostlineYard"
FrostlineYard.displayName = "Frostline Yard"
-- Cold overcast noon: flat white light, thick air, a blue-grey grade.
FrostlineYard.lighting = {
	clockTime = 13,
	brightness = 1.2,
	outdoorAmbient = Color3.fromRGB(140, 150, 165),
	colorShiftTop = Color3.fromRGB(200, 215, 235),
	atmosphereDensity = 0.5,
	atmosphereHaze = 4,
	atmosphereColor = Color3.fromRGB(210, 220, 235),
	atmosphereDecay = Color3.fromRGB(150, 165, 185),
	grade = { brightness = 0.03, contrast = 0.1, saturation = -0.15, tint = Color3.fromRGB(230, 240, 255) },
	bloom = { intensity = 0.5, size = 24, threshold = 1.8 },
	ambient = Color3.fromRGB(90, 96, 110),
	clouds = { cover = 0.95, density = 0.75, color = Color3.fromRGB(190, 196, 206) },
} :: MapKit.Lighting

local HALF_X, HALF_Z = 130, 90
local SNOW = Color3.fromRGB(236, 240, 248)
local GRAVEL = Color3.fromRGB(92, 92, 96)
local WAGON_COLORS =
	{ Color3.fromRGB(130, 52, 44), Color3.fromRGB(52, 80, 110), Color3.fromRGB(70, 92, 64), MapKit.RUST }
local TRACK_ZS = { -52, -26, 26, 52 }
local TRACK_X = 104 -- tracks run from -TRACK_X to TRACK_X, short of the spawns

local function ground(map: Model)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		SNOW,
		Enum.Material.Snow
	)
	for _, z in TRACK_ZS do
		MapKit.box(
			map,
			"Ballast",
			Vector3.new(-TRACK_X, 0, z - 3),
			Vector3.new(TRACK_X, 0.1, z + 3),
			GRAVEL,
			Enum.Material.Slate
		)
		for _, offset in { -1.6, 1.6 } do
			MapKit.box(
				map,
				"Rail",
				Vector3.new(-TRACK_X, 0.1, z + offset - 0.2),
				Vector3.new(TRACK_X, 0.4, z + offset + 0.2),
				MapKit.METAL
			)
		end
	end
end

-- A goods wagon standing on a track: a closed box with a snowy roof.
local function wagon(map: Model, x: number, z: number, length: number, colorIndex: number, open: boolean?)
	local color = WAGON_COLORS[(colorIndex - 1) % #WAGON_COLORS + 1]
	MapKit.box(
		map,
		"WagonChassis",
		Vector3.new(x - length / 2, 0.4, z - 3.6),
		Vector3.new(x + length / 2, 1.6, z + 3.6),
		MapKit.METAL,
		Enum.Material.DiamondPlate
	)
	if open then
		-- A flat wagon: waist-high sides to shoot over.
		MapKit.box(
			map,
			"FlatSide",
			Vector3.new(x - length / 2, 1.6, z - 3.6),
			Vector3.new(x + length / 2, 4, z - 3.2),
			color,
			Enum.Material.Metal
		)
		MapKit.box(
			map,
			"FlatSide",
			Vector3.new(x - length / 2, 1.6, z + 3.2),
			Vector3.new(x + length / 2, 4, z + 3.6),
			color,
			Enum.Material.Metal
		)
		return
	end
	MapKit.box(
		map,
		"Wagon",
		Vector3.new(x - length / 2, 1.6, z - 3.6),
		Vector3.new(x + length / 2, 10, z + 3.6),
		color,
		Enum.Material.Metal
	)
	MapKit.box(
		map,
		"WagonSnow",
		Vector3.new(x - length / 2, 10, z - 3.6),
		Vector3.new(x + length / 2, 10.6, z + 3.6),
		SNOW,
		Enum.Material.Snow
	)
end

local function wagons(map: Model)
	wagon(map, -70, -52, 28, 1)
	wagon(map, -30, -52, 22, 2, true)
	wagon(map, 30, -52, 28, 3)
	wagon(map, 72, -52, 24, 4)
	wagon(map, -50, -26, 30, 2)
	wagon(map, 8, -26, 26, 4)
	wagon(map, 62, -26, 20, 1, true)
	wagon(map, -62, 26, 20, 3, true)
	wagon(map, -8, 26, 26, 1)
	wagon(map, 50, 26, 30, 2)
	wagon(map, -72, 52, 24, 4)
	wagon(map, -30, 52, 28, 3)
	wagon(map, 30, 52, 22, 2, true)
	wagon(map, 70, 52, 28, 1)
end

local function signalBox(map: Model)
	MapKit.building(map, {
		name = "SignalBox",
		min = Vector3.new(-14, 0, -11),
		sizeX = 28,
		sizeZ = 22,
		floors = 2,
		doors = {
			{ side = "W", at = 11 },
			{ side = "E", at = 11 },
			{ side = "N", at = 20 },
			{ side = "S", at = 8 },
		},
		windows = {
			{ side = "N", at = 8 },
			{ side = "S", at = 20 },
			{ side = "E", at = 5 },
			{ side = "E", at = 17 },
			{ side = "W", at = 5 },
			{ side = "W", at = 17 },
		},
		terrace = true,
		color = MapKit.BRICK,
	})
end

local function engineShed(map: Model)
	MapKit.building(map, {
		name = "EngineShed",
		min = Vector3.new(-60, 0, 64),
		sizeX = 120,
		sizeZ = 22,
		floors = 1,
		doors = {
			{ side = "W", at = 11, width = 8 },
			{ side = "E", at = 11, width = 8 },
			{ side = "S", at = 20, width = 6 },
			{ side = "S", at = 60, width = 8 },
			{ side = "S", at = 100, width = 6 },
		},
		windows = {
			{ side = "S", at = 40 },
			{ side = "S", at = 80 },
			{ side = "N", at = 30 },
			{ side = "N", at = 90 },
		},
		color = MapKit.CONCRETE,
	})
	-- Workbenches and a locomotive inside for cover.
	MapKit.cover(
		map,
		"Locomotive",
		Vector3.new(-10, 0, 75),
		Vector3.new(34, 9, 7),
		Color3.fromRGB(40, 60, 46),
		0
	)
	for _, x in { -45, 30, 48 } do
		MapKit.cover(map, "Workbench", Vector3.new(x, 0, 70), Vector3.new(6, 3, 2.5), MapKit.WOOD)
	end
end

-- Standing fuel tanks and snow banks along the south edge.
local function fuelDepot(map: Model)
	for _, x in { -60, -20, 20, 60 } do
		local tank = MapKit.part(
			map,
			"FuelTank",
			Vector3.new(12, 14, 14),
			CFrame.new(x, 6, -76) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(200, 204, 210),
			Enum.Material.Metal
		)
		tank.Shape = Enum.PartType.Cylinder
	end
	for _, spot in { { -88, -68, 8 }, { -40, -66, -6 }, { 0, -70, 4 }, { 40, -66, 10 }, { 88, -70, -8 } } do
		local bank = MapKit.cover(
			map,
			"SnowBank",
			Vector3.new(spot[1], -0.5, spot[2]),
			Vector3.new(10, 4, 4),
			SNOW,
			spot[3]
		)
		bank.Material = Enum.Material.Snow
	end
end

-- Container stacks shield each spawn; lamps light the yard.
local function edges(map: Model)
	for _, side in { -1, 1 } do
		for index, z in { -66, -39, 0, 39, 66 } do
			MapKit.cover(
				map,
				"Container",
				Vector3.new(side * 96, 0, z),
				Vector3.new(6, 8, 14),
				WAGON_COLORS[index % #WAGON_COLORS + 1],
				nil
			).Material =
				Enum.Material.Metal
		end
		MapKit.cover(map, "Container", Vector3.new(side * 96, 8, 0), Vector3.new(6, 8, 14), WAGON_COLORS[2]).Material =
			Enum.Material.Metal
	end
	for _, spot in { { -80, -39 }, { 0, -39 }, { 80, -39 }, { -80, 39 }, { 0, 39 }, { 80, 39 } } do
		MapKit.lamp(map, Vector3.new(spot[1], 0, spot[2]), Color3.fromRGB(220, 235, 255), 12, 26)
	end
end

local function spawns(map: Model)
	local centre = Vector3.new(0, 0, 0)
	for _, z in { -40, -24, -8, 8, 24, 40 } do
		MapKit.spawn(map, Vector3.new(-120, 0.5, z), "Alpha", centre)
		MapKit.spawn(map, Vector3.new(120, 0.5, z), "Bravo", centre)
	end
end

function FrostlineYard.build(map: Model)
	ground(map)
	wagons(map)
	signalBox(map)
	engineShed(map)
	fuelDepot(map)
	edges(map)
	spawns(map)
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 80)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), SNOW, Enum.Material.Snow)
	MapKit.weather(map, "Snow", Vector3.new(0, 70, 0), Vector2.new(2 * HALF_X, 2 * HALF_Z))
	MapKit.menuShot(map, 1, Vector3.new(-124, 18, -80), Vector3.new(0, 6, 0))
	MapKit.menuShot(map, 2, Vector3.new(0, 40, -88), Vector3.new(0, 8, 30))
	MapKit.menuShot(map, 3, Vector3.new(118, 24, 84), Vector3.new(-20, 4, -10))
end

return FrostlineYard
