--!strict
-- Grey-box building blocks for maps: plain anchored parts, walls with door
-- and window openings, solid step stairs (1-stud rise, so characters walk
-- them), floor slabs with stair holes, multi-floor buildings and spawn
-- points. M7 adds props: vetted free models (cars, street lights, barriers,
-- barrels; assets/Props.rbxm, credited in docs/PROPS.md) placed by name.

local MapKit = {}

-- Where props are cloned from: ServerStorage.Props in the game, the same
-- file loaded by the map tests. Without it, MapKit.prop places nothing.
local propSource: Instance? = nil
local warnedMissing: { [string]: boolean } = {}
-- Window frames, doors, shutters, mouldings and lanterns (scripts/MapShapes.luau
-- makes them): each a 4-stud cube of detail, stretched over the part it stands
-- in for. Without them MapKit.shaped places plain blocks.
local shapeSource: Instance? = nil

export type Shape =
	"WindowGrid"
	| "WindowTall"
	| "WindowWide"
	| "Door"
	| "RollShutter"
	| "Louvre"
	| "Cornice"
	| "Plinth"
	| "AirCon"
	| "Lantern"
	| "Stock"
	| "Produce"
	| "Railing"
	| "Grille"
	| "Foliage"
	| "Frond"
	| "WindowField"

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
	-- M6 (look): optional post effects; MapService removes any the next map lacks.
	grade: { brightness: number, contrast: number, saturation: number, tint: Color3 }?,
	bloom: { intensity: number, size: number, threshold: number }?,
	sunRays: { intensity: number, spread: number }?,
	ambient: Color3?, -- indoor light (Lighting.Ambient)
	exposure: number?, -- Lighting.ExposureCompensation
	glare: number?, -- exposure taken off at every time, for ground that throws light back (snow)
	clouds: { cover: number, density: number, color: Color3 }?, -- Terrain clouds; nil = light default
}

export type Weather = "Snow" | "Dust" | "Embers"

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

-- M6 (look): parts take a real material from their colour unless one is
-- given, so every map built from these colours gets textured surfaces.
local MATERIAL_FOR_COLOR: { { color: Color3, material: Enum.Material } } = {
	{ color = MapKit.CONCRETE, material = Enum.Material.Concrete },
	{ color = MapKit.PAVING, material = Enum.Material.Pavement },
	{ color = MapKit.PLASTER, material = Enum.Material.Plaster },
	{ color = MapKit.BRICK, material = Enum.Material.Brick },
	{ color = MapKit.METAL, material = Enum.Material.Metal },
	{ color = MapKit.RUST, material = Enum.Material.CorrodedMetal },
	{ color = MapKit.WOOD, material = Enum.Material.WoodPlanks },
	{ color = MapKit.GRASS, material = Enum.Material.Grass },
	{ color = MapKit.SAND, material = Enum.Material.Sand },
}

-- Colours of a map's own have no material above: what the part is decides.
-- Matched against the end of its name, first match wins.
local MATERIAL_FOR_NAME: { { ending: string, material: Enum.Material } } = {
	{ ending = "Stairs", material = Enum.Material.Concrete },
	{ ending = "Steps", material = Enum.Material.Concrete },
	{ ending = "Band", material = Enum.Material.Concrete },
	{ ending = "Course", material = Enum.Material.Concrete },
	{ ending = "Sill", material = Enum.Material.Concrete },
	{ ending = "Ledge", material = Enum.Material.Concrete },
	{ ending = "Slab", material = Enum.Material.Concrete },
	{ ending = "Deck", material = Enum.Material.Concrete },
	{ ending = "Gallery", material = Enum.Material.Concrete },
	{ ending = "Parapet", material = Enum.Material.Concrete },
	{ ending = "GarageRoof", material = Enum.Material.Concrete },
	{ ending = "DoorFrame", material = Enum.Material.Concrete },
	{ ending = "Wall", material = Enum.Material.Plaster },
	{ ending = "Roof", material = Enum.Material.Plaster },
	{ ending = "Frame", material = Enum.Material.Wood },
	{ ending = "Wire", material = Enum.Material.Metal },
}

local function materialFor(color: Color3, name: string): Enum.Material
	for _, entry in MATERIAL_FOR_COLOR do
		if entry.color == color then
			return entry.material
		end
	end
	for _, entry in MATERIAL_FOR_NAME do
		if string.sub(name, -#entry.ending) == entry.ending then
			return entry.material
		end
	end
	return Enum.Material.SmoothPlastic
end

local DOOR_HEIGHT = 8
local WINDOW_BOTTOM, WINDOW_TOP, WINDOW_WIDTH = 4, 8, 4
local PARAPET = 3.5
local LAMP_IRON = Color3.fromRGB(44, 48, 50)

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
	local chosen = color or MapKit.CONCRETE
	part.Color = chosen
	part.Material = material or materialFor(chosen, name)
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

function MapKit.setShapeSource(source: Instance?)
	shapeSource = source
end

-- A part with a shape from assets/MapShapes.rbxm: x is its width, y its height
-- and z its depth, and the front and back look alike.
function MapKit.shaped(
	parent: Instance,
	shape: Shape,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?
): BasePart
	local template = if shapeSource then shapeSource:FindFirstChild(shape) else nil
	if not template then
		return MapKit.part(parent, name, size, cframe, color, material)
	end
	local part = template:Clone() :: BasePart
	local chosen = color or MapKit.CONCRETE
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = chosen
	part.Material = material or materialFor(chosen, name)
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

function MapKit.setPropSource(source: Instance?)
	propSource = source
end

local function scaleProp(model: Instance, factor: number)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local cframe = item.CFrame
			item.Size *= factor
			item.CFrame = cframe - cframe.Position + cframe.Position * factor
		elseif item:IsA("SpecialMesh") then
			item.Scale *= factor
			item.Offset *= factor
		elseif item:IsA("Attachment") then
			-- pcall: outside Roblox (map tests) an attachment saved at its
			-- default position has no readable Position.
			pcall(function()
				item.Position *= factor
			end)
		elseif item:IsA("PointLight") or item:IsA("SpotLight") or item:IsA("SurfaceLight") then
			item.Range *= factor
		end
	end
end

-- Places a prop standing on `base`, turned `yaw` degrees about the vertical,
-- optionally scaled. Props are anchored; their lights are tagged PropLight
-- and the glowing parts of lit props LampGlow, so they switch with the time
-- of day. Returns nil if the prop is not loaded.
function MapKit.prop(parent: Instance, name: string, base: Vector3, yaw: number?, scale: number?): Model?
	local source = if propSource then propSource:FindFirstChild(name) else nil
	if not source then
		if not warnedMissing[name] then
			warnedMissing[name] = true
			warn(`[MapKit] prop {name} is not loaded; skipping it`)
		end
		return nil
	end
	local model = source:Clone() :: Model
	if scale and scale ~= 1 then
		scaleProp(model, scale)
	end
	local place = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	local lit = false
	for _, item in model:GetDescendants() do
		if item:IsA("Light") then
			lit = true
			item:SetAttribute("PropLight", true)
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CFrame = place * item.CFrame
			item.Anchored = true
			if lit and item.Material == Enum.Material.Neon then
				item:SetAttribute("LampGlow", true)
			end
		end
	end
	model:SetAttribute("Prop", name)
	model.Parent = parent
	return model
end

-- A prop that is also cover: if props are not loaded, a grey-box block of
-- about the same size stands in, so the cover is there either way.
function MapKit.propCover(
	parent: Instance,
	name: string,
	base: Vector3,
	yaw: number?,
	scale: number?,
	size: Vector3,
	color: Color3?
)
	if not MapKit.prop(parent, name, base, yaw, scale) then
		MapKit.cover(parent, name, base, size, color, yaw)
	end
end

local CAR_SIZE = Vector3.new(7.5, 5, 17) -- the grey-box stand-in
-- Muted, because anything brighter blooms white in low sun.
local CAR_PAINTS = table.freeze({
	Color3.fromRGB(112, 40, 36),
	Color3.fromRGB(48, 76, 104),
	Color3.fromRGB(140, 140, 134),
	Color3.fromRGB(54, 58, 62),
	Color3.fromRGB(62, 88, 70),
	Color3.fromRGB(150, 122, 74),
})
local CAR_GLASS = Color3.fromRGB(30, 38, 46)

-- Lamps and grille in the car's own space, front towards -Z. The mesh had them
-- only in its texture. A piece off the middle is there on both sides.
type CarTrim = { name: string, size: Vector3, at: Vector3, color: Color3 }
local CAR_TRIM: { CarTrim } = {
	{
		name = "Grille",
		size = Vector3.new(5.6, 0.7, 0.3),
		at = Vector3.new(0, 2.5, -8.27),
		color = Color3.fromRGB(30, 30, 32),
	},
	{
		name = "Headlamp",
		size = Vector3.new(1.3, 0.55, 0.3),
		at = Vector3.new(2, 2.5, -8.3),
		color = Color3.fromRGB(214, 216, 208),
	},
	{
		name = "Indicator",
		size = Vector3.new(0.4, 0.55, 0.3),
		at = Vector3.new(2.85, 2.5, -8.2),
		color = Color3.fromRGB(196, 112, 38),
	},
	{
		name = "TailLamp",
		size = Vector3.new(1.5, 0.55, 0.3),
		at = Vector3.new(2.4, 2.75, 8.42),
		color = Color3.fromRGB(140, 28, 26),
	},
}

-- Takes the photo texture off a mesh, so that its plain colour shows.
local function strip(part: BasePart)
	for _, child in part:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
end

-- The car mesh in smooth paint: its texture was blurry until fully loaded, and
-- stayed so on weak devices. The wheels keep theirs.
local function paintCar(car: Model, place: CFrame, paint: Color3)
	local parts: { BasePart } = {}
	for _, item in car:GetChildren() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	table.sort(parts, function(a: BasePart, b: BasePart): boolean
		return a.CFrame.Y < b.CFrame.Y
	end)
	local body, glass = parts[2], parts[3] -- wheels, body, windows
	if not body or not glass then
		return
	end
	strip(body)
	strip(glass)
	body.Material = Enum.Material.SmoothPlastic
	body.Color = paint
	body.Reflectance = 0.06
	body:SetAttribute("Surface", "Metal") -- what a bullet hitting it sounds like
	glass.Material = Enum.Material.Glass
	glass.Color = CAR_GLASS
	glass.Transparency = 0.15
	glass.Reflectance = 0.1
	for _, trim in CAR_TRIM do
		for _, side in if trim.at.X == 0 then { 1 } else { -1, 1 } do
			local at = CFrame.new(trim.at.X * side, trim.at.Y, trim.at.Z)
			local part =
				MapKit.part(car, trim.name, trim.size, place * at, trim.color, Enum.Material.SmoothPlastic)
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
end

-- A parked car, painted `paint` or a colour picked by where it stands. If props
-- are not loaded, a grey-box block of about the same size.
function MapKit.car(parent: Instance, base: Vector3, yaw: number?, paint: Color3?)
	local car = MapKit.prop(parent, "CarArti", base, yaw)
	if not car then
		MapKit.cover(parent, "Car", base, CAR_SIZE, MapKit.METAL, yaw)
		return
	end
	local pick = math.floor(math.abs(base.X * 7 + base.Z * 13)) % #CAR_PAINTS + 1
	paintCar(car, CFrame.new(base) * CFrame.Angles(0, math.rad(yaw or 0), 0), paint or CAR_PAINTS[pick])
end

-- A wreck, which keeps its own texture.
function MapKit.wreck(parent: Instance, base: Vector3, yaw: number?)
	MapKit.propCover(parent, "WreckedCar", base, yaw, nil, CAR_SIZE, MapKit.METAL)
end

local VAN_DOOR = Color3.fromRGB(176, 184, 184)
local VAN_SEAM = Color3.fromRGB(120, 128, 130)
local VAN_SEAMS = 4
local VAN_DOOR_THIN = 0.1 -- studs; nothing else on the van is this thin

-- A delivery van. Its texture is clean but for the roller door, a thin part of
-- its own, which gets plain paint and a few seams instead of its blurry picture.
function MapKit.van(parent: Instance, base: Vector3, yaw: number?)
	local van = MapKit.prop(parent, "BoxVan", base, yaw)
	if not van then
		MapKit.cover(parent, "Van", base, CAR_SIZE, MapKit.METAL, yaw)
		return
	end
	local door: BasePart? = nil
	for _, item in van:GetDescendants() do
		if item:IsA("BasePart") and item.Size.Z < VAN_DOOR_THIN then
			door = item
		end
	end
	if not door then
		return
	end
	for _, child in door:GetChildren() do
		child:Destroy()
	end
	local width, height = door.Size.X, door.Size.Y
	door.Transparency = 0
	door.Color = VAN_DOOR
	door.Material = Enum.Material.SmoothPlastic
	for index = 1, VAN_SEAMS do
		local y = (index / (VAN_SEAMS + 1) - 0.5) * height
		local seam = MapKit.part(
			van,
			"VanSeam",
			Vector3.new(width, 0.08, 0.14),
			door.CFrame * CFrame.new(0, y, 0),
			VAN_SEAM,
			Enum.Material.SmoothPlastic
		)
		seam.CanCollide = false
		seam.CanQuery = false
		seam.CanTouch = false
		seam.CastShadow = false
	end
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

-- A camera position for the home screen behind the menu (M6): the camera
-- sits at `eye` looking at `target`. Shots are shown in name order.
function MapKit.menuShot(parent: Instance, index: number, eye: Vector3, target: Vector3)
	local folder = parent:FindFirstChild("MenuShots")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "MenuShots"
		folder.Parent = parent
	end
	local part =
		MapKit.part(folder :: Instance, `Shot{index}`, Vector3.new(1, 1, 1), CFrame.lookAt(eye, target))
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- A street lamp: a post with a glowing head and a real light (M6). `height`
-- is the head's height above `base`.
function MapKit.lamp(parent: Instance, base: Vector3, color: Color3, height: number?, range: number?)
	local h = height or 10
	MapKit.part(
		parent,
		"LampPost",
		Vector3.new(0.4, h, 0.4),
		CFrame.new(base + Vector3.new(0, h / 2, 0)),
		LAMP_IRON,
		Enum.Material.Metal
	)
	for _, piece in
		{
			{ name = "LampFoot", size = Vector3.new(1, 1.4, 1), up = 0.7 },
			{ name = "LampCollar", size = Vector3.new(0.9, 0.3, 0.9), up = h - 0.1 },
		}
	do
		local part = MapKit.part(
			parent,
			piece.name,
			piece.size,
			CFrame.new(base + Vector3.new(0, piece.up, 0)),
			LAMP_IRON,
			Enum.Material.Metal
		)
		part.CastShadow = false
		part.CanCollide = false
		part.CanQuery = false
	end
	local middle = CFrame.new(base + Vector3.new(0, h + 0.85, 0))
	local cage = MapKit.shaped(
		parent,
		"Lantern",
		"LampCage",
		Vector3.new(1.5, 1.9, 1.5),
		middle,
		LAMP_IRON,
		Enum.Material.Metal
	)
	cage.CastShadow = false
	local head = MapKit.part(
		parent,
		"LampHead",
		Vector3.new(1.1, 1.3, 1.1),
		middle * CFrame.new(0, -0.1, 0),
		color,
		Enum.Material.Neon
	)
	head.CastShadow = false
	head:SetAttribute("LampGlow", true) -- glows only while lamps are on (TimeOfDay)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range or 24
	light.Brightness = 1.6
	light.Shadows = false
	light:SetAttribute("PropLight", true)
	light.Parent = head
	return head
end

-- Falling snow, drifting dust or rising embers over the whole map
-- (M6): one large invisible emitter above the play area.
function MapKit.weather(parent: Instance, kind: Weather, centre: Vector3, size: Vector2)
	local part = MapKit.part(
		parent,
		`Weather{kind}`,
		Vector3.new(size.X, 1, size.Y),
		CFrame.new(centre),
		Color3.new(1, 1, 1),
		Enum.Material.SmoothPlastic
	)
	part.Transparency = 1
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = kind
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.LockedToPart = false
	if kind == "Snow" then
		-- Soft round flakes (the sparkle texture reads as stars; Studio, M6).
		emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
		emitter.Rate = 260
		emitter.Lifetime = NumberRange.new(12, 16)
		emitter.Speed = NumberRange.new(4, 7)
		emitter.Size = NumberSequence.new(0.3)
		emitter.LightEmission = 0.4
		emitter.SpreadAngle = Vector2.new(20, 20)
		emitter.Color = ColorSequence.new(Color3.fromRGB(240, 245, 255))
		emitter.Acceleration = Vector3.new(1.5, 0, 0.5)
		emitter.RotSpeed = NumberRange.new(-60, 60)
	elseif kind == "Dust" then
		emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Rate = 14
		emitter.Lifetime = NumberRange.new(8, 12)
		emitter.Speed = NumberRange.new(0.5, 2)
		emitter.Size = NumberSequence.new(10, 18)
		emitter.Transparency = NumberSequence.new(0.92)
		emitter.Color = ColorSequence.new(Color3.fromRGB(230, 200, 150))
		emitter.Acceleration = Vector3.new(4, 0, 1)
	else -- Embers
		emitter.Texture = "rbxasset://textures/particles/fire_sparks_main.dds"
		emitter.EmissionDirection = Enum.NormalId.Top
		emitter.Rate = 40
		emitter.Lifetime = NumberRange.new(4, 7)
		emitter.Speed = NumberRange.new(1, 3)
		emitter.Size = NumberSequence.new(0.25)
		emitter.LightEmission = 1
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 170, 80))
	end
	emitter.Parent = part
	return part
end

-- Ground stretching to the horizon beyond the play area (M6): a ring of
-- slabs around it, a little below the playable ground so the boundary reads
-- as a kerb, not a cliff; nothing is filled inside (canals, trenches).
function MapKit.surround(parent: Instance, half: Vector2, color: Color3, material: Enum.Material)
	local far = 1200
	local x, z = half.X, half.Y
	for _, corners in
		{
			{ Vector3.new(-far, -6, -far), Vector3.new(far, -0.5, -z) },
			{ Vector3.new(-far, -6, z), Vector3.new(far, -0.5, far) },
			{ Vector3.new(-far, -6, -z), Vector3.new(-x, -0.5, z) },
			{ Vector3.new(x, -6, -z), Vector3.new(far, -0.5, z) },
		}
	do
		local plate = MapKit.box(parent, "Surround", corners[1], corners[2], color, material)
		plate.CanQuery = false
	end
end

return MapKit
