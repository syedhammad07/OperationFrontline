--!strict
-- Grey-box building blocks for maps: plain anchored parts, walls with door
-- and window openings, solid step stairs (1-stud rise, so characters walk
-- them), floor slabs with stair holes, multi-floor buildings and spawn
-- points. No meshes, textures or outside assets; M4 replaces the look.

local MapKit = {}

export type Opening = {
	at: number, -- centre, in studs from the wall's start
	width: number,
	bottom: number, -- above the wall's base
	top: number,
}

export type Side = "N" | "S" | "E" | "W"

export type BuildingSpec = {
	name: string,
	min: Vector3, -- ground-level corner with the smallest x and z
	sizeX: number,
	sizeZ: number,
	floors: number,
	doors: { { side: Side, at: number, width: number? } },
	windows: { { side: Side, at: number } }?,
	terrace: boolean?, -- parapet and stairs onto the roof
	color: Color3?,
}

-- Time of day and air for a map (GDD, Visual direction: each map its own
-- mood). MapService applies it to Lighting when the map loads.
export type Lighting = {
	clockTime: number,
	brightness: number,
	outdoorAmbient: Color3,
	colorShiftTop: Color3,
	atmosphereDensity: number, -- 0..1: thicker air hides far detail
	atmosphereHaze: number, -- 0..10
	atmosphereColor: Color3,
	atmosphereDecay: Color3,
}

MapKit.FLOOR_HEIGHT = 12
MapKit.WALL = 1
MapKit.STEP_RISE = 1
MapKit.STEP_RUN = 1.25
MapKit.STAIR_WIDTH = 4

MapKit.CONCRETE = Color3.fromRGB(150, 148, 142)
MapKit.PAVING = Color3.fromRGB(120, 116, 110)
MapKit.PLASTER = Color3.fromRGB(196, 184, 160)
MapKit.BRICK = Color3.fromRGB(140, 92, 72)
MapKit.METAL = Color3.fromRGB(96, 102, 108)
MapKit.RUST = Color3.fromRGB(130, 82, 56)
MapKit.WOOD = Color3.fromRGB(110, 84, 60)
MapKit.WATER = Color3.fromRGB(40, 78, 96)
MapKit.GRASS = Color3.fromRGB(86, 110, 70)
MapKit.SAND = Color3.fromRGB(194, 178, 140)

local DOOR_HEIGHT = 8
local WINDOW_BOTTOM, WINDOW_TOP, WINDOW_WIDTH = 4, 8, 4
local PARAPET = 3.5

function MapKit.part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color or MapKit.CONCRETE
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- An axis-aligned block between two corners.
function MapKit.box(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	color: Color3?,
	material: Enum.Material?
): Part
	local low = a:Min(b)
	local high = a:Max(b)
	return MapKit.part(parent, name, high - low, CFrame.new((low + high) / 2), color, material)
end

-- A wall from `from` to `to` (both at its base height), with openings cut out.
function MapKit.wall(
	parent: Instance,
	name: string,
	from: Vector3,
	to: Vector3,
	height: number,
	openings: { Opening }?,
	color: Color3?
)
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local length = flat.Magnitude
	local direction = flat.Unit
	local frame = CFrame.lookAt(from, from + direction)
	local function piece(a: number, b: number, y0: number, y1: number)
		if b - a > 0.05 and y1 - y0 > 0.05 then
			local centre = frame * CFrame.new(0, (y0 + y1) / 2, -(a + b) / 2)
			MapKit.part(parent, name, Vector3.new(MapKit.WALL, y1 - y0, b - a), centre, color)
		end
	end
	local sorted: { Opening } = table.clone(openings or {})
	table.sort(sorted, function(x: Opening, y: Opening)
		return x.at < y.at
	end)
	local cursor = 0
	for _, opening in sorted do
		local left = math.max(cursor, opening.at - opening.width / 2)
		local right = math.min(length, opening.at + opening.width / 2)
		piece(cursor, left, 0, height)
		piece(left, right, 0, opening.bottom)
		piece(left, right, opening.top, height)
		cursor = right
	end
	piece(cursor, length, 0, height)
end

-- Solid steps climbing from `bottom` to `top` (corner-free: both are the
-- centre of the stair's bottom and top edges).
function MapKit.stairs(
	parent: Instance,
	name: string,
	bottom: Vector3,
	top: Vector3,
	width: number,
	color: Color3?
)
	local rise = top.Y - bottom.Y
	local steps = math.max(1, math.ceil(rise / MapKit.STEP_RISE))
	local flat = Vector3.new(top.X - bottom.X, 0, top.Z - bottom.Z)
	local run = flat.Magnitude / steps
	local frame = CFrame.lookAt(bottom, bottom + flat.Unit)
	for step = 1, steps do
		local height = rise * step / steps
		local centre = frame * CFrame.new(0, height / 2, -(step - 0.5) * run)
		MapKit.part(parent, name, Vector3.new(width, height, run), centre, color)
	end
end

-- A horizontal slab from `a` to `b` (x/z corners) with its top at `y`,
-- leaving a rectangular hole (for stairs) when one is given.
function MapKit.slab(
	parent: Instance,
	name: string,
	a: Vector2,
	b: Vector2,
	y: number,
	hole: { min: Vector2, max: Vector2 }?,
	color: Color3?
)
	local thickness = 1
	local function rect(x0: number, z0: number, x1: number, z1: number)
		if x1 - x0 > 0.05 and z1 - z0 > 0.05 then
			MapKit.box(parent, name, Vector3.new(x0, y - thickness, z0), Vector3.new(x1, y, z1), color)
		end
	end
	local x0, z0 = math.min(a.X, b.X), math.min(a.Y, b.Y)
	local x1, z1 = math.max(a.X, b.X), math.max(a.Y, b.Y)
	if not hole then
		rect(x0, z0, x1, z1)
		return
	end
	local hx0, hz0, hx1, hz1 = hole.min.X, hole.min.Y, hole.max.X, hole.max.Y
	rect(x0, z0, x1, hz0) -- south of the hole
	rect(x0, hz1, x1, z1) -- north of the hole
	rect(x0, hz0, hx0, hz1) -- west
	rect(hx1, hz0, x1, hz1) -- east
end

local function sideOpenings(spec: BuildingSpec, side: Side, floor: number): { Opening }
	local list: { Opening } = {}
	if floor == 1 then
		for _, door in spec.doors do
			if door.side == side then
				table.insert(list, { at = door.at, width = door.width or 4, bottom = 0, top = DOOR_HEIGHT })
			end
		end
	end
	for _, window in spec.windows or {} do
		if window.side == side then
			table.insert(
				list,
				{ at = window.at, width = WINDOW_WIDTH, bottom = WINDOW_BOTTOM, top = WINDOW_TOP }
			)
		end
	end
	return list
end

-- A hollow building: walls with doors (ground floor) and windows (every
-- floor), and an optional roof terrace with a parapet. Stairs climb east
-- along the south wall on odd levels and the north wall on even levels, so
-- one flight never sits over another; each slab's hole ends where its stairs
-- arrive.
function MapKit.building(parent: Instance, spec: BuildingSpec)
	local model = Instance.new("Model")
	model.Name = spec.name
	model.Parent = parent
	local color = spec.color or MapKit.PLASTER
	local x0, z0, y0 = spec.min.X, spec.min.Z, spec.min.Y
	local x1, z1 = x0 + spec.sizeX, z0 + spec.sizeZ
	local h = MapKit.FLOOR_HEIGHT
	local storeys = spec.floors + (if spec.terrace then 1 else 0)
	local stairRun = math.ceil(h / MapKit.STEP_RISE) * MapKit.STEP_RUN
	local stairX0 = x0 + MapKit.WALL + 1
	for floor = 1, spec.floors do
		local base = y0 + (floor - 1) * h
		MapKit.wall(
			model,
			"Wall",
			Vector3.new(x0, base, z0),
			Vector3.new(x1, base, z0),
			h,
			sideOpenings(spec, "S", floor),
			color
		)
		MapKit.wall(
			model,
			"Wall",
			Vector3.new(x0, base, z1),
			Vector3.new(x1, base, z1),
			h,
			sideOpenings(spec, "N", floor),
			color
		)
		MapKit.wall(
			model,
			"Wall",
			Vector3.new(x0, base, z0),
			Vector3.new(x0, base, z1),
			h,
			sideOpenings(spec, "W", floor),
			color
		)
		MapKit.wall(
			model,
			"Wall",
			Vector3.new(x1, base, z0),
			Vector3.new(x1, base, z1),
			h,
			sideOpenings(spec, "E", floor),
			color
		)
	end
	for level = 1, storeys - 1 do
		local base = y0 + (level - 1) * h
		local stairZ0 = if level % 2 == 1 then z0 + MapKit.WALL else z1 - MapKit.WALL - MapKit.STAIR_WIDTH
		local hole = {
			min = Vector2.new(stairX0, stairZ0),
			max = Vector2.new(stairX0 + stairRun, stairZ0 + MapKit.STAIR_WIDTH),
		}
		local zMid = stairZ0 + MapKit.STAIR_WIDTH / 2
		MapKit.stairs(
			model,
			"Stairs",
			Vector3.new(stairX0, base, zMid),
			Vector3.new(stairX0 + stairRun, base + h, zMid),
			MapKit.STAIR_WIDTH,
			MapKit.PAVING
		)
		MapKit.slab(model, "Floor", Vector2.new(x0, z0), Vector2.new(x1, z1), base + h, hole, MapKit.PAVING)
	end
	local roofY = y0 + spec.floors * h
	if not spec.terrace then
		MapKit.slab(model, "Roof", Vector2.new(x0, z0), Vector2.new(x1, z1), roofY, nil, MapKit.PAVING)
	else
		for _, edge in
			{
				{ Vector3.new(x0, roofY, z0), Vector3.new(x1, roofY, z0) },
				{ Vector3.new(x0, roofY, z1), Vector3.new(x1, roofY, z1) },
				{ Vector3.new(x0, roofY, z0), Vector3.new(x0, roofY, z1) },
				{ Vector3.new(x1, roofY, z0), Vector3.new(x1, roofY, z1) },
			}
		do
			MapKit.wall(model, "Parapet", edge[1], edge[2], PARAPET, nil, color)
		end
	end
	return model
end

-- A cover block standing on the ground at `centre` (its base).
function MapKit.cover(
	parent: Instance,
	name: string,
	centre: Vector3,
	size: Vector3,
	color: Color3?,
	yaw: number?
)
	return MapKit.part(
		parent,
		name,
		size,
		CFrame.new(centre + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, math.rad(yaw or 0), 0),
		color
	)
end

-- Invisible boundary walls around the playable area.
function MapKit.boundary(parent: Instance, minCorner: Vector2, maxCorner: Vector2, height: number)
	local folder = Instance.new("Folder")
	folder.Name = "Boundary"
	folder.Parent = parent
	local function wall(a: Vector3, b: Vector3)
		local part = MapKit.box(folder, "Boundary", a, b)
		part.Transparency = 1
		part.CanQuery = false -- bullets pass; only bodies are stopped
	end
	local x0, z0, x1, z1 = minCorner.X, minCorner.Y, maxCorner.X, maxCorner.Y
	wall(Vector3.new(x0 - 2, -20, z0), Vector3.new(x0, height, z1))
	wall(Vector3.new(x1, -20, z0), Vector3.new(x1 + 2, height, z1))
	wall(Vector3.new(x0, -20, z0 - 2), Vector3.new(x1, height, z0))
	wall(Vector3.new(x0, -20, z1), Vector3.new(x1, height, z1 + 2))
end

-- A spawn point at foot level, facing `lookAt` (the match service reads these).
function MapKit.spawn(parent: Instance, position: Vector3, team: string?, lookAt: Vector3)
	local folder = parent:FindFirstChild("Spawns")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Spawns"
		folder.Parent = parent
	end
	local flatTarget = Vector3.new(lookAt.X, position.Y, lookAt.Z)
	local part =
		MapKit.part(folder :: Instance, "Spawn", Vector3.new(4, 1, 4), CFrame.lookAt(position, flatTarget))
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part:SetAttribute("Team", team)
end

return MapKit
