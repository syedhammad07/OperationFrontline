--!strict
-- Lantern Row (M6): a night market in an old town. Teams spawn at the south
-- and north gates. Lanes, west to east:
--   * the west back alley: crates and carts, close range;
--   * the west shop row (two floors; doors onto the street and the alley,
--     windows over the street): fights through the buildings;
--   * Lantern Street down the middle: market stalls under coloured awnings,
--     lamps and neon signs, the fountain square at its centre where three
--     cross alleys meet: medium range;
--   * the east shop row and east back alley, mirrored.
-- Night, but lit: warm lamps along the street and neon on the shop fronts,
-- and the red enemy outline keeps players readable. No terrain.

local MapKit = require(script.Parent.MapKit)

local LanternRow = {}

LanternRow.id = "LanternRow"
LanternRow.displayName = "Lantern Row"
-- Clear night: moonlit blue ambient, warm lamps and neon doing the rest.
LanternRow.lighting = {
	clockTime = 21.5,
	brightness = 0.6,
	outdoorAmbient = Color3.fromRGB(80, 80, 110),
	colorShiftTop = Color3.fromRGB(120, 130, 190),
	atmosphereDensity = 0.3,
	atmosphereHaze = 1.4,
	atmosphereColor = Color3.fromRGB(70, 60, 100),
	atmosphereDecay = Color3.fromRGB(40, 30, 60),
	grade = { brightness = 0.05, contrast = 0.15, saturation = 0.2, tint = Color3.fromRGB(255, 240, 248) },
	bloom = { intensity = 0.7, size = 24, threshold = 1.1 },
	ambient = Color3.fromRGB(70, 64, 84),
	exposure = 0.5,
} :: MapKit.Lighting

local HALF_X, HALF_Z = 100, 120
local STREET = 14 -- Lantern Street runs between -STREET and STREET
local ROW_X1 = 50 -- shop rows run from STREET to ROW_X1 on each side
local STONE = Color3.fromRGB(110, 104, 98)
local AWNINGS = {
	Color3.fromRGB(200, 50, 50),
	Color3.fromRGB(230, 160, 40),
	Color3.fromRGB(40, 140, 120),
	Color3.fromRGB(120, 60, 160),
}
local NEON = { Color3.fromRGB(255, 70, 160), Color3.fromRGB(60, 220, 255), Color3.fromRGB(255, 200, 60) }
-- The shop blocks along each row (z ranges), with gaps for the cross alleys.
local BLOCKS = { { -96, -64 }, { -52, -8 }, { 8, 52 }, { 64, 96 } }

local function ground(map: Model)
	MapKit.box(
		map,
		"Ground",
		Vector3.new(-HALF_X, -4, -HALF_Z),
		Vector3.new(HALF_X, 0, HALF_Z),
		STONE,
		Enum.Material.Cobblestone
	)
	-- Darker paving down the street.
	MapKit.box(
		map,
		"Street",
		Vector3.new(-STREET, 0, -HALF_Z),
		Vector3.new(STREET, 0.05, HALF_Z),
		Color3.fromRGB(70, 66, 64),
		Enum.Material.Slate
	)
end

local function shops(map: Model)
	for index, block in BLOCKS do
		local z0, z1 = block[1], block[2]
		local depth = z1 - z0
		for _, side in { -1, 1 } do
			local x0 = if side < 0 then -ROW_X1 else STREET
			local streetSide = if side < 0 then "E" else "W"
			local alleySide = if side < 0 then "W" else "E"
			MapKit.building(map, {
				name = "Shops",
				min = Vector3.new(x0, 0, z0),
				sizeX = ROW_X1 - STREET,
				sizeZ = depth,
				floors = 2,
				doors = {
					{ side = streetSide, at = depth * 0.3 },
					{ side = streetSide, at = depth * 0.75 },
					{ side = alleySide, at = depth / 2 },
					{ side = "N", at = (ROW_X1 - STREET) / 2 },
					{ side = "S", at = (ROW_X1 - STREET) / 2 },
				},
				windows = {
					{ side = streetSide, at = depth * 0.15 },
					{ side = streetSide, at = depth * 0.55 },
					{ side = streetSide, at = depth * 0.9 },
					{ side = alleySide, at = depth * 0.25 },
				},
				terrace = index == 2 or index == 3,
				color = if (index + side) % 2 == 0 then MapKit.PLASTER else MapKit.BRICK,
			})
			-- A neon sign over the street door.
			local signX = if side < 0 then -STREET + 0.8 else STREET - 0.8
			local sign = MapKit.part(
				map,
				"NeonSign",
				Vector3.new(0.3, 1.6, 9),
				CFrame.new(signX, 15, z0 + depth * 0.5),
				NEON[(index + (if side < 0 then 0 else 1)) % #NEON + 1],
				Enum.Material.Neon
			)
			sign.CanCollide = false
			sign.CastShadow = false
		end
	end
end

-- A market stall: a counter to crouch behind and an awning overhead.
local function stall(map: Model, x: number, z: number, colorIndex: number)
	MapKit.cover(map, "StallCounter", Vector3.new(x, 0, z), Vector3.new(3, 3.5, 6), MapKit.WOOD)
	local awning = MapKit.part(
		map,
		"Awning",
		Vector3.new(5, 0.3, 7),
		CFrame.new(x, 8, z) * CFrame.Angles(0, 0, math.rad(if x < 0 then -8 else 8)),
		AWNINGS[(colorIndex - 1) % #AWNINGS + 1],
		Enum.Material.Fabric
	)
	awning.CanCollide = false
	for _, dz in { -3.2, 3.2 } do
		MapKit.part(
			map,
			"StallPost",
			Vector3.new(0.3, 8, 0.3),
			CFrame.new(x + (if x < 0 then -1.8 else 1.8), 4, z + dz),
			MapKit.WOOD
		)
	end
end

local function street(map: Model)
	local index = 0
	for _, z in { -90, -72, -40, -22, 22, 40, 72, 90 } do
		index += 1
		stall(map, -9, z, index)
		stall(map, 9, z + 9, index + 1)
	end
	-- The fountain square.
	local basin = MapKit.part(
		map,
		"Fountain",
		Vector3.new(2.5, 12, 12),
		CFrame.new(0, 1.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(160, 156, 150),
		Enum.Material.Marble
	)
	basin.Shape = Enum.PartType.Cylinder
	local water = MapKit.part(
		map,
		"FountainWater",
		Vector3.new(0.2, 10.5, 10.5),
		CFrame.new(0, 2.55, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(60, 120, 160),
		Enum.Material.Glass
	)
	water.Shape = Enum.PartType.Cylinder
	water.Transparency = 0.3
	water.CanCollide = false
	MapKit.part(
		map,
		"FountainColumn",
		Vector3.new(1.6, 6, 1.6),
		CFrame.new(0, 5, 0),
		Color3.fromRGB(170, 166, 160),
		Enum.Material.Marble
	)
	for _, spot in { -100, -60, -30, 30, 60, 100 } do
		MapKit.lamp(map, Vector3.new(-12.5, 0, spot), Color3.fromRGB(255, 170, 90), 11, 26)
		MapKit.lamp(map, Vector3.new(12.5, 0, spot + 15), Color3.fromRGB(255, 120, 80), 11, 26)
	end
	-- Lanterns strung across the street (glow only; the lamps cast the light).
	for z = -105, 105, 15 do
		local lantern = MapKit.part(
			map,
			"Lantern",
			Vector3.new(1.2, 1.6, 1.2),
			CFrame.new(((z // 15) % 3 - 1) * 5, 13, z),
			AWNINGS[(z // 15) % #AWNINGS + 1],
			Enum.Material.Neon
		)
		lantern.CanCollide = false
		lantern.CastShadow = false
	end
end

-- Back alleys behind each shop row: crates and carts.
local function alleys(map: Model)
	for _, side in { -1, 1 } do
		for _, spot in
			{
				{ 70, -80, 0 },
				{ 62, -36, 30 },
				{ 80, -10, 0 },
				{ 66, 20, -20 },
				{ 76, 50, 15 },
				{ 64, 84, 0 },
			}
		do
			MapKit.cover(
				map,
				"Crates",
				Vector3.new(side * spot[1], 0, spot[2]),
				Vector3.new(4, 4, 4),
				MapKit.WOOD,
				spot[3]
			)
		end
		MapKit.cover(map, "Cart", Vector3.new(side * 74, 0, -56), Vector3.new(5, 3, 9), MapKit.WOOD, 10)
		MapKit.cover(map, "Cart", Vector3.new(side * 70, 0, 58), Vector3.new(5, 3, 9), MapKit.WOOD, -10)
		MapKit.lamp(map, Vector3.new(side * 88, 0, -30), Color3.fromRGB(255, 190, 120), 10, 24)
		MapKit.lamp(map, Vector3.new(side * 88, 0, 30), Color3.fromRGB(255, 190, 120), 10, 24)
	end
	-- Gate arches over the spawns.
	for _, z in { -104, 104 } do
		for _, x in { -STREET - 2, STREET + 2 } do
			MapKit.cover(map, "GatePillar", Vector3.new(x, 0, z), Vector3.new(3, 16, 3), MapKit.BRICK)
		end
		MapKit.box(
			map,
			"GateBeam",
			Vector3.new(-STREET - 3.5, 16, z - 1.5),
			Vector3.new(STREET + 3.5, 18, z + 1.5),
			MapKit.BRICK
		)
	end
end

local function spawns(map: Model)
	local centre = Vector3.new(0, 0, 0)
	for _, x in { -40, -24, -8, 8, 24, 40 } do
		MapKit.spawn(map, Vector3.new(x, 0.5, -112), "Alpha", centre)
		MapKit.spawn(map, Vector3.new(x, 0.5, 112), "Bravo", centre)
	end
end

function LanternRow.build(map: Model)
	ground(map)
	shops(map)
	street(map)
	alleys(map)
	spawns(map)
	MapKit.boundary(map, Vector2.new(-HALF_X, -HALF_Z), Vector2.new(HALF_X, HALF_Z), 80)
	MapKit.surround(map, Vector2.new(HALF_X, HALF_Z), STONE, Enum.Material.Cobblestone)
	MapKit.weather(map, "Embers", Vector3.new(0, 1, 0), Vector2.new(2 * STREET, 2 * HALF_Z))
	MapKit.menuShot(map, 1, Vector3.new(0, 10, -116), Vector3.new(0, 7, 0))
	MapKit.menuShot(map, 2, Vector3.new(-60, 40, 110), Vector3.new(0, 4, 0))
	MapKit.menuShot(map, 3, Vector3.new(3, 10, 30), Vector3.new(-4, 7, -40))
end

return LanternRow
