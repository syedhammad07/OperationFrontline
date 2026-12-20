--!strict
-- Dunemark (M6): a walled desert outpost at dusk, dust blowing through.
-- Teams spawn at the west and east camps. Lanes, north to south:
--   * the north dunes and a watch tower: long sightlines over soft rises;
--   * the walled compound in the middle, gates on all four sides, the
--     command post (two floors, roof terrace) inside: close range;
--   * rock outcrops and wrecked trucks out in the open: medium range;
--   * the south dunes and a second watch tower.
-- Sandstone, sand and canvas, a low orange sun. No terrain.

local MapKit = require(script.Parent.MapKit)

local Dunemark = {}

Dunemark.id = "Dunemark"
Dunemark.displayName = "Dunemark"
-- Dusk: a low orange sun, long shadows, dust in the air.
Dunemark.lighting = {
	clockTime = 17.3,
	brightness = 2.8,
	outdoorAmbient = Color3.fromRGB(150, 120, 95),
	colorShiftTop = Color3.fromRGB(255, 200, 140),
	atmosphereDensity = 0.35,
	atmosphereHaze = 3,
	atmosphereColor = Color3.fromRGB(235, 200, 150),
	atmosphereDecay = Color3.fromRGB(200, 140, 90),
	grade = { brightness = 0.02, contrast = 0.12, saturation = 0.1, tint = Color3.fromRGB(255, 236, 215) },
	bloom = { intensity = 0.6, size = 26, threshold = 1.6 },
	sunRays = { intensity = 0.1, spread = 0.7 },
	ambient = Color3.fromRGB(110, 90, 70),
} :: MapKit.Lighting

local HALF_X, HALF_Z = 140, 100
local WALL_X, WALL_Z = 40, 35 -- the compound wall runs around ±WALL_X, ±WALL_Z
local WALL_HEIGHT = 10
local SANDSTONE = Color3.fromRGB(204, 172, 124)
local CANVAS = { Color3.fromRGB(190, 160, 110), Color3.fromRGB(150, 70, 50), Color3.fromRGB(80, 110, 120) }

local function sandstone(model: Instance)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Material = Enum.Material.Sandstone
		end
	end
end

local function ground(map: Model)
	MapKit.box(map, "Ground", Vector3.new(-HALF_X, -4, -HALF_Z), Vector3.new(HALF_X, 0, HALF_Z), MapKit.SAND)
	-- Low dunes along the north and south edges: gentle slopes to walk up.
	for _, spot in { { -80, 1 }, { 0, 1 }, { 80, 1 }, { -40, -1 }, { 40, -1 }, { 110, -1 }, { -110, -1 } } do
		local x, side = spot[1], spot[2]
		MapKit.part(
			map,
			"Dune",
			Vector3.new(50, 4, 26),
			CFrame.new(x, -1.6, side * 82) * CFrame.Angles(math.rad(side * -6), math.rad(x % 20 - 10), 0),
			MapKit.SAND
		)
	end
end

local function compound(map: Model)
	local model = Instance.new("Model")
	model.Name = "Compound"
	model.Parent = map
	local gate = { { at = WALL_Z, width = 10, bottom = 0, top = 8 } }
	local sideGate = { { at = WALL_X, width = 10, bottom = 0, top = 8 } }
	MapKit.wall(
		model,
		"CompoundWall",
		Vector3.new(-WALL_X, 0, -WALL_Z),
		Vector3.new(-WALL_X, 0, WALL_Z),
		WALL_HEIGHT,
		gate,
		SANDSTONE
	)
	MapKit.wall(
		model,
		"CompoundWall",
		Vector3.new(WALL_X, 0, -WALL_Z),
		Vector3.new(WALL_X, 0, WALL_Z),
		WALL_HEIGHT,
		gate,
		SANDSTONE
	)
	MapKit.wall(
		model,
		"CompoundWall",
		Vector3.new(-WALL_X, 0, -WALL_Z),
		Vector3.new(WALL_X, 0, -WALL_Z),
		WALL_HEIGHT,
		sideGate,
		SANDSTONE
	)
	MapKit.wall(
		model,
		"CompoundWall",
		Vector3.new(-WALL_X, 0, WALL_Z),
		Vector3.new(WALL_X, 0, WALL_Z),
		WALL_HEIGHT,
		sideGate,
		SANDSTONE
	)
	local post = MapKit.building(model, {
		name = "CommandPost",
		min = Vector3.new(-14, 0, -10),
		sizeX = 28,
		sizeZ = 20,
		floors = 2,
		doors = {
			{ side = "W", at = 10 },
			{ side = "E", at = 10 },
			{ side = "N", at = 20 },
			{ side = "S", at = 8 },
		},
		windows = {
			{ side = "N", at = 8 },
			{ side = "S", at = 20 },
			{ side = "E", at = 4 },
			{ side = "W", at = 16 },
		},
		terrace = true,
		color = SANDSTONE,
	})
	sandstone(model)
	-- Courtyard cover: sandbags and supply crates.
	for _, spot in { { -28, -22, 0 }, { 26, 22, 0 }, { -26, 20, 90 }, { 28, -20, 90 } } do
		MapKit.cover(
			map,
			"Sandbags",
			Vector3.new(spot[1], 0, spot[2]),
			Vector3.new(8, 3, 2),
			Color3.fromRGB(176, 150, 104),
			spot[3]
		).Material =
			Enum.Material.Fabric
	end
	for _, spot in { { -22, 0 }, { 22, 0 }, { 0, 24 }, { 0, -24 } } do
		MapKit.cover(map, "Crates", Vector3.new(spot[1], 0, spot[2]), Vector3.new(4, 4, 4), MapKit.WOOD, 15)
	end
	return post
end

local function watchTower(map: Model, x: number, z: number)
	local tower = MapKit.building(map, {
		name = "WatchTower",
		min = Vector3.new(x, 0, z),
		sizeX = 18,
		sizeZ = 10,
		floors = 1,
		doors = { { side = "S", at = 14 }, { side = "N", at = 14 } },
		windows = { { side = "E", at = 5 }, { side = "W", at = 5 } },
		terrace = true,
		color = SANDSTONE,
	})
	sandstone(tower)
end

-- Rock outcrops and wrecked trucks in the open ground.
local function openGround(map: Model)
	for _, spot in
		{
			{ -78, -50, 10, 8 },
			{ -70, 30, 14, 6 },
			{ -90, 2, 8, 5 },
			{ 78, 50, 10, 8 },
			{ 70, -30, 14, 6 },
			{ 90, -2, 8, 5 },
			{ 0, 62, 12, 5 },
			{ 0, -62, 12, 5 },
		}
	do
		local rock = MapKit.part(
			map,
			"Rock",
			Vector3.new(spot[3], spot[4], spot[3] * 0.7),
			CFrame.new(spot[1], spot[4] / 2 - 0.5, spot[2])
				* CFrame.Angles(0, math.rad(spot[1] + spot[2]), math.rad(6)),
			Color3.fromRGB(150, 110, 80),
			Enum.Material.Rock
		)
		rock.Name = "Rock"
	end
	for _, spot in { { -100, -32, 30 }, { -104, 40, -20 }, { 100, 32, 30 }, { 104, -40, -20 } } do
		MapKit.cover(
			map,
			"TruckWreck",
			Vector3.new(spot[1], 0, spot[2]),
			Vector3.new(7, 6, 16),
			MapKit.RUST,
			spot[3]
		)
	end
	-- Canvas tents by each camp.
	for _, side in { -1, 1 } do
		for index, z in { -50, 50 } do
			local tentX = side * 112
			local canopy = MapKit.part(
				map,
				"Tent",
				Vector3.new(12, 0.4, 10),
				CFrame.new(tentX, 7, z),
				CANVAS[index % #CANVAS + 1],
				Enum.Material.Fabric
			)
			canopy.CanCollide = false
			for _, corner in { { -5.5, -4.5 }, { -5.5, 4.5 }, { 5.5, -4.5 }, { 5.5, 4.5 } } do
				MapKit.part(
					map,
					"TentPole",
					Vector3.new(0.4, 7, 0.4),
					CFrame.new(tentX + corner[1], 3.5, z + corner[2]),
					MapKit.WOOD
				)
			end
		end
	end
	for _, spot in { { -WALL_X - 3, 7 }, { -WALL_X - 3, -7 }, { WALL_X + 3, 7 }, { WALL_X + 3, -7 } } do
		MapKit.lamp(map, Vector3.new(spot[1], 0, spot[2]), Color3.fromRGB(255, 170, 90), 9, 22)
	end
end

local function spawns(map: Model)
	local centre = Vector3.new(0, 0, 0)
	for _, z in { -40, -24, -8, 8, 24, 40 } do
		MapKit.spawn(map, Vector3.new(-130, 0.5, z), "Alpha", centre)
		MapKit.spawn(map, Vector3.new(130, 0.5, z), "Bravo", centre)
	end
end

function Dunemark.build(map: Model)
	ground(map)
	compound(map)
	watchTower(map, -78, 50)
	watchTower(map, 60, -60)
	openGround(map)
	spawns(map)
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 80)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), MapKit.SAND, Enum.Material.Sand)
	MapKit.weather(map, "Dust", Vector3.new(0, 2, 0), Vector2.new(2 * HALF_X, 2 * HALF_Z))
	MapKit.menuShot(map, 1, Vector3.new(-134, 26, -90), Vector3.new(0, 6, 0))
	MapKit.menuShot(map, 2, Vector3.new(0, 50, 96), Vector3.new(0, 0, -10))
	MapKit.menuShot(map, 3, Vector3.new(60, 12, 20), Vector3.new(-20, 8, -6))
end

return Dunemark
