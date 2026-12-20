--!strict
-- Heliostat (grey box, experimental): a solar power station in a high desert
-- (GDD, Maps). A receiver tower stands exactly between the two car parks
-- where the teams spawn (Alpha west, Bravo east). Lanes, north to south:
--   * long: the mirror field. Rows of mirrors run north-south across the
--     route between the spawns; every 90 seconds one half of the rows tilts
--     flat (opening sightlines of 150-240 studs) while the other half stands
--     up (closing them), so the open lines move around the field;
--   * close: the tower base, a two-floor control room every lane passes;
--   * medium: the service road and its maintenance sheds.
-- The tilt can be switched off with the Workspace attribute OF_MirrorTilt =
-- false: the GDD's fallback if play tests find it confusing or unfair.
-- The lift and the sun glare are not built yet. Sizes are placeholders.

local MapKit = require(script.Parent.MapKit)

local Heliostat = {}

Heliostat.id = "Heliostat"
Heliostat.displayName = "Heliostat"
-- High desert at sunset: low warm sun, long shadows (GDD, Visual direction).
Heliostat.lighting = {
	clockTime = 17.8,
	brightness = 2.2,
	outdoorAmbient = Color3.fromRGB(140, 110, 96),
	colorShiftTop = Color3.fromRGB(255, 190, 130),
	atmosphereDensity = 0.3,
	atmosphereHaze = 1.6,
	atmosphereColor = Color3.fromRGB(240, 196, 150),
	atmosphereDecay = Color3.fromRGB(190, 120, 90),
	-- M6: rich sunset grade, strong sun shafts past the tower and mirrors.
	grade = { brightness = 0.02, contrast = 0.15, saturation = 0.12, tint = Color3.fromRGB(255, 232, 210) },
	bloom = { intensity = 0.8, size = 28, threshold = 1.4 },
	sunRays = { intensity = 0.12, spread = 0.8 },
	ambient = Color3.fromRGB(100, 80, 70),
} :: MapKit.Lighting

local HALF_X, HALF_Z = 150, 110
local CAR_PARK_X = 120 -- car parks run from here to the map edge on each side

-- Mirror rows: x positions, panels along z, all pivoting about the z axis.
local ROW_XS = { -100, -80, -60, -40, -20, 0, 20, 40, 60, 80, 100 }
local PANEL_ZS = { 42, 54, 66, 78, 90 }
local PANEL_SIZE = Vector3.new(0.6, 8, 8.5) -- 12-stud spacing leaves 3.5-stud gaps to walk through
local PIVOT_HEIGHT = 8 -- flat panels clear a walking head; out of jump reach, so nobody climbs on
local TILT_DEGREES = 80

Heliostat.CYCLE_SECONDS = 90
Heliostat.TILT_SECONDS = 6
Heliostat.TILT_DEGREES = TILT_DEGREES
Heliostat.PANEL_SIZE = PANEL_SIZE

local DESERT = Color3.fromRGB(196, 170, 128)
local MIRROR = Color3.fromRGB(150, 178, 196)

local function ground(map: Model)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -2, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		DESERT,
		Enum.Material.Sand
	)
end

local function carPark(map: Model, side: number)
	local x0, x1 = side * CAR_PARK_X, side * HALF_X
	MapKit.box(
		map,
		"CarPark",
		Vector3.new(math.min(x0, x1), -0.05, -60),
		Vector3.new(math.max(x0, x1), 0.05, 60),
		MapKit.PAVING
	)
	-- A wall along the car park's inner edge with gaps at z -40, 0 and 40,
	-- so no spawn looks straight down the field into the other.
	local wallX = side * (CAR_PARK_X - 2)
	local edges = { -60, -44, -36, -4, 4, 36, 44, 60 }
	for index = 1, #edges, 2 do
		MapKit.box(
			map,
			"CarParkWall",
			Vector3.new(wallX - 0.5, 0, edges[index]),
			Vector3.new(wallX + 0.5, 8, edges[index + 1]),
			MapKit.CONCRETE
		)
	end
	-- Parked cars as cover, clear of the spawn line.
	for _, z in { -40, -20, 20, 40 } do
		MapKit.cover(map, "Car", Vector3.new(side * 127, 0, z), Vector3.new(6, 4.5, 12), MapKit.METAL)
	end
end

local function mirrorPanel(folder: Instance, x: number, z: number, group: number)
	local pivot = Vector3.new(x, PIVOT_HEIGHT, z)
	MapKit.part(
		folder,
		"MirrorPost",
		Vector3.new(0.6, PIVOT_HEIGHT, 0.6),
		CFrame.new(x, PIVOT_HEIGHT / 2, z),
		MapKit.METAL
	)
	local panel = MapKit.part(folder, "Mirror", PANEL_SIZE, CFrame.new(pivot), MIRROR, Enum.Material.Glass)
	panel:SetAttribute("Group", group)
	panel:SetAttribute("PivotX", pivot.X)
	panel:SetAttribute("PivotY", pivot.Y)
	panel:SetAttribute("PivotZ", pivot.Z)
end

local function mirrorField(map: Model)
	local folder = Instance.new("Folder")
	folder.Name = "Mirrors"
	folder.Parent = map
	for index, x in ROW_XS do
		for _, z in PANEL_ZS do
			mirrorPanel(folder, x, z, index % 2)
		end
	end
	-- A few cable drums between the rows as low cover.
	for _, spot in
		{ Vector3.new(-90, 0, 60), Vector3.new(-30, 0, 84), Vector3.new(30, 0, 48), Vector3.new(90, 0, 72) }
	do
		MapKit.cover(map, "CableDrum", spot, Vector3.new(4, 3.5, 4), MapKit.WOOD)
	end
end

local function tower(map: Model)
	MapKit.building(map, {
		name = "TowerBase",
		min = Vector3.new(-14, 0, -14),
		sizeX = 28,
		sizeZ = 28,
		floors = 2,
		doors = {
			{ side = "W", at = 14 },
			{ side = "E", at = 14 },
			{ side = "N", at = 9 },
			{ side = "S", at = 19 },
		},
		windows = {
			{ side = "N", at = 20 },
			{ side = "S", at = 8 },
			{ side = "W", at = 6 },
			{ side = "E", at = 22 },
		},
		color = MapKit.CONCRETE,
	})
	-- The receiver column on the roof: a landmark seen from every lane.
	MapKit.box(
		map,
		"ReceiverTower",
		Vector3.new(-5, 2 * MapKit.FLOOR_HEIGHT, -5),
		Vector3.new(5, 90, 5),
		MapKit.CONCRETE
	)
	MapKit.box(map, "Receiver", Vector3.new(-8, 90, -8), Vector3.new(8, 100, 8), MapKit.METAL)
end

local function shed(
	map: Model,
	name: string,
	min: Vector3,
	sizeX: number,
	sizeZ: number,
	door: MapKit.Side,
	at: number
)
	local window: MapKit.Side = if door == "N"
		then "S"
		elseif door == "S" then "N"
		elseif door == "E" then "W"
		else "E"
	local windowAt = if window == "N" or window == "S" then sizeX / 2 else sizeZ / 2
	MapKit.building(map, {
		name = name,
		min = min,
		sizeX = sizeX,
		sizeZ = sizeZ,
		floors = 1,
		doors = { { side = door, at = at } },
		windows = { { side = window, at = windowAt } },
		color = MapKit.METAL,
	})
end

local function serviceRoad(map: Model)
	MapKit.box(
		map,
		"ServiceRoad",
		Vector3.new(-CAR_PARK_X, -0.05, -75),
		Vector3.new(CAR_PARK_X, 0.05, -60),
		MapKit.PAVING
	)
	-- Maintenance sheds on both sides of the road.
	shed(map, "Shed", Vector3.new(-80, 0, -100), 18, 14, "N", 9)
	shed(map, "Shed", Vector3.new(-20, 0, -102), 16, 14, "N", 8)
	shed(map, "Shed", Vector3.new(44, 0, -100), 18, 14, "N", 9)
	shed(map, "Shed", Vector3.new(-52, 0, -56), 14, 12, "S", 7)
	shed(map, "Shed", Vector3.new(30, 0, -56), 14, 12, "S", 7)
	for _, spot in { Vector3.new(-100, 0, -66), Vector3.new(-6, 0, -70), Vector3.new(80, 0, -68) } do
		MapKit.cover(map, "CableDrum", spot, Vector3.new(4, 3.5, 4), MapKit.WOOD)
	end
end

local function eastAndWest(map: Model)
	-- East sheds (Domination C) and their western mirror, between the tower
	-- and the car parks; barriers break the open ground around the tower.
	shed(map, "EastShed", Vector3.new(72, 0, -24), 16, 14, "W", 7)
	shed(map, "EastShed", Vector3.new(76, 0, 8), 14, 12, "W", 6)
	shed(map, "WestShed", Vector3.new(-88, 0, -24), 16, 14, "E", 7)
	shed(map, "WestShed", Vector3.new(-90, 0, 8), 14, 12, "E", 6)
	for _, spot: { any } in
		{
			{ Vector3.new(-40, 0, 24), 0 },
			{ Vector3.new(40, 0, -24), 0 },
			{ Vector3.new(-45, 0, -30), 90 },
			{ Vector3.new(45, 0, 30), 90 },
			{ Vector3.new(0, 0, 28), 0 },
			{ Vector3.new(0, 0, -30), 0 },
		}
	do
		MapKit.cover(map, "Barrier", spot[1], Vector3.new(10, 3.5, 2), MapKit.CONCRETE, spot[2])
	end
	for _, spot in { Vector3.new(-60, 0, 0), Vector3.new(60, 0, 0) } do
		MapKit.cover(map, "Transformer", spot, Vector3.new(6, 6, 8), MapKit.METAL)
	end
end

local function spawns(map: Model)
	local centre = Vector3.new(0, 0.5, 0)
	for _, z in { -50, -30, -10, 10, 30, 50 } do
		MapKit.spawn(map, Vector3.new(-138, 0.5, z), "Alpha", centre)
		MapKit.spawn(map, Vector3.new(138, 0.5, z), "Bravo", centre)
	end
end

function Heliostat.build(map: Model)
	ground(map)
	carPark(map, -1)
	carPark(map, 1)
	mirrorField(map)
	tower(map)
	serviceRoad(map)
	eastAndWest(map)
	spawns(map)
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 80)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), MapKit.SAND, Enum.Material.Sand)
	MapKit.weather(map, "Dust", Vector3.new(0, 2, 0), Vector2.new(2 * HALF_X, 2 * HALF_Z))
	MapKit.menuShot(map, 1, Vector3.new(-140, 22, 104), Vector3.new(0, 30, 0))
	MapKit.menuShot(map, 2, Vector3.new(140, 60, -104), Vector3.new(0, 10, 20))
	MapKit.menuShot(map, 3, Vector3.new(-60, 18, 30), Vector3.new(60, 6, 70))
end

export type Mirror = { panel: BasePart, pivot: Vector3, group: number }

-- Every mirror panel in the map, with its pivot and group (0 or 1).
function Heliostat.mirrors(map: Model): { Mirror }
	local list: { Mirror } = {}
	local folder = map:FindFirstChild("Mirrors")
	if not folder then
		return list
	end
	for _, item in folder:GetChildren() do
		if item:IsA("BasePart") and item.Name == "Mirror" then
			local pivot = Vector3.new(
				item:GetAttribute("PivotX") :: number,
				item:GetAttribute("PivotY") :: number,
				item:GetAttribute("PivotZ") :: number
			)
			table.insert(list, { panel = item, pivot = pivot, group = item:GetAttribute("Group") :: number })
		end
	end
	return list
end

-- Poses the field: `tilt` 0..1 is how far group 1 lies flat; group 0 does
-- the opposite, so half the rows always stand.
function Heliostat.setPose(map: Model, tilt: number, cached: { Mirror }?)
	for _, mirror in cached or Heliostat.mirrors(map) do
		local amount = if mirror.group == 1 then tilt else 1 - tilt
		mirror.panel.CFrame = CFrame.new(mirror.pivot) * CFrame.Angles(0, 0, math.rad(TILT_DEGREES * amount))
	end
end

-- Runs for as long as the map is loaded: waits a cycle, then swings the rows
-- over TILT_SECONDS. Skipped while Workspace.OF_MirrorTilt is false.
function Heliostat.run(map: Model)
	local Workspace = game:GetService("Workspace")
	local tilt = 0
	local field = Heliostat.mirrors(map)
	Heliostat.setPose(map, tilt, field)
	while map.Parent do
		task.wait(Heliostat.CYCLE_SECONDS)
		if not map.Parent then
			return
		end
		if Workspace:GetAttribute("OF_MirrorTilt") ~= false then
			local from, to = tilt, 1 - tilt
			local started = os.clock()
			while map.Parent do
				local progress = math.min(1, (os.clock() - started) / Heliostat.TILT_SECONDS)
				local eased = progress * progress * (3 - 2 * progress)
				Heliostat.setPose(map, from + (to - from) * eased, field)
				if progress >= 1 then
					break
				end
				task.wait(1 / 15)
			end
			tilt = to
		end
	end
end

return Heliostat
