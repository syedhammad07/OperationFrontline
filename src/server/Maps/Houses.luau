--!strict
-- Buildings players can go into (docs/CITY_MAPS_DESIGN.md, "Open houses"):
-- shops and flats with real doors, glass windows to shoot through, two floors,
-- a stair to a walled roof terrace, and on some a cellar joined to another
-- house by a tunnel under the streets. Everything else in a city stays solid.
--   * A house has its own coordinates: u runs along the street front, v goes
--     in from the front wall to the back one. Side u = 0 always lies towards
--     the middle of the map, so both teams get mirror images.
--   * Panes go in the map's Glass folder. They never collide, so bullets,
--     the server's checks and bots' eyes go through; GlassService breaks them.
--   * Room centres go in the Rooms folder, for bots to visit.
--   * Every solid part carries the attribute House, which tells StreetFronts
--     not to paint doors and windows on it.

local CityKit = require(script.Parent.CityKit)
local Interiors = require(script.Parent.Interiors)
local MapKit = require(script.Parent.MapKit)

local Houses = {}

Houses.GLASS_FOLDER = "Glass"
Houses.ROOMS_FOLDER = "Rooms"
Houses.TUNNEL_WIDTH = 10
Houses.CELLAR_HEADROOM = 8

export type FloorKind = "Door" | "Windows" | "Closed"
export type Spec = {
	min: Vector2,
	max: Vector2,
	base: number?,
	fromNorth: boolean?, -- the front wall is the north one, not the south
	front: { FloorKind }, -- what each of the two floors has in that wall
	back: { FloorKind },
	sideWest: boolean?, -- this end faces an alley: it gets windows too
	sideEast: boolean?,
	towardEast: boolean?, -- the middle of the map lies east (default: west half does)
	floorHeight: number?,
	solidFloors: number?, -- closed floors on top, instead of the roof terrace
	cellar: ("Side" | "Front" | "Back")?, -- the wall its tunnel leaves by
	color: Color3,
	material: Enum.Material,
	style: CityKit.Style,
	seed: number,
	plan: string?, -- by name (Interiors.PLANS); otherwise the next in turn
}

type House = {
	map: Instance,
	model: Model,
	spec: Spec,
	flip: boolean,
	length: number,
	depth: number,
	base: number,
	storey: number,
	rand: CityKit.Random,
	plan: Interiors.Plan,
	turned: boolean, -- seen from the back wall (see `roomsOf`)
}
type Opening = { at: number, width: number, door: boolean }
type Rect = Interiors.Rect

local PANE_TAG = "Pane" -- Shared/Combat/GlassCast.TAG
local WALL = 1
local STAIR = 5.5 -- wide enough for bots, who need four studs and some slack
local LANDING = 3.5 -- floor in front of a stair's first and last step
local SILL, HEAD = 3, 8.4
local DOOR, WINDOW = 6, 4
local COLUMNS = 4 -- doors and windows across a front
local PARAPET = 3.2
local PIER_DEPTH = 1 -- keeps anyone inside from looking far along the street
local RAIL = 3
local NEAREST = 2 -- a stair can start this close to the wall: the first steps are low enough to climb from the side
local HALL = 5.5 -- wall and room to turn at the end of a stair well; bots need four studs
local GLASS_COLOR = Color3.fromRGB(176, 206, 216)
local LAMP_COLOR = Color3.fromRGB(255, 226, 184)
local CELLAR_WALL = Color3.fromRGB(128, 120, 110)
local CELLAR_FLOOR = Color3.fromRGB(104, 100, 94)
local FLOORBOARDS = Color3.fromRGB(184, 146, 104) -- pale: they are the ceiling below too
local TILES = Color3.fromRGB(150, 140, 128)
local WOODS = {
	Color3.fromRGB(110, 78, 52),
	Color3.fromRGB(86, 62, 46),
	Color3.fromRGB(134, 104, 74),
}

-- Coordinates -------------------------------------------------------------------

local function at(h: House, u: number, y: number, v: number): Vector3
	local min, max = h.spec.min, h.spec.max
	return Vector3.new(
		if h.flip then max.X - u else min.X + u,
		h.base + y,
		if h.spec.fromNorth then max.Y - v else min.Y + v
	)
end

local function box(
	h: House,
	name: string,
	u0: number,
	y0: number,
	v0: number,
	u1: number,
	y1: number,
	v1: number,
	color: Color3,
	material: Enum.Material
): Part
	local part = MapKit.box(h.model, name, at(h, u0, y0, v0), at(h, u1, y1, v1), color, material)
	part:SetAttribute("House", true)
	return part
end

local function trim(
	h: House,
	name: string,
	u0: number,
	y0: number,
	v0: number,
	u1: number,
	y1: number,
	v1: number,
	color: Color3,
	material: Enum.Material?
): Part
	local part = box(h, name, u0, y0, v0, u1, y1, v1, color, material or Enum.Material.SmoothPlastic)
	CityKit.decor(part)
	return part
end

local function folder(map: Instance, name: string): Instance
	local found = map:FindFirstChild(name)
	if found then
		return found
	end
	local made = Instance.new("Folder")
	made.Name = name
	made.Parent = map
	return made
end

local function room(map: Instance, position: Vector3)
	local mark = Instance.new("Vector3Value")
	mark.Name = "Room"
	mark.Value = position
	mark.Parent = folder(map, Houses.ROOMS_FOLDER)
end

-- A ceiling lamp that is always on: rooms are dark by day as well.
local function lamp(parent: Instance, position: Vector3, range: number)
	local fitting = CityKit.detail(
		parent,
		"RoomLamp",
		Vector3.new(1.8, 0.25, 1.8),
		CFrame.new(position),
		LAMP_COLOR,
		Enum.Material.Neon
	)
	fitting:SetAttribute("House", true)
	local light = Instance.new("PointLight")
	light.Color = LAMP_COLOR
	light.Range = range
	light.Brightness = 0.55
	light.Shadows = false
	light.Parent = fitting
end

-- Walls ---------------------------------------------------------------------------

type Put = (name: string, a0: number, a1: number, y0: number, y1: number) -> Part

-- A wall from a to b with its openings, in as few parts as it takes: one strip
-- over them, one under the windows, and the piers between.
local function openWall(h: House, put: Put, a: number, b: number, floorY: number, openings: { Opening })
	local head = math.min(HEAD, h.storey - 1.4)
	if #openings == 0 then
		put("HouseWall", a, b, floorY, floorY + h.storey)
		return
	end
	put("HouseWall", a, b, floorY + head, floorY + h.storey)
	local low, pier = a, a
	for _, opening in openings do
		local left, right = opening.at - opening.width / 2, opening.at + opening.width / 2
		put("HouseWall", pier, left, floorY + SILL, floorY + head)
		pier = right
		if opening.door then
			put("HouseWall", low, left, floorY, floorY + SILL)
			low = right
		else
			local pane = put("Pane", left, right, floorY + SILL, floorY + head)
			pane.Parent = folder(h.map, Houses.GLASS_FOLDER)
		end
	end
	put("HouseWall", pier, b, floorY + SILL, floorY + head)
	put("HouseWall", low, b, floorY, floorY + SILL)
end

local function glaze(pane: Part)
	local size = pane.Size
	pane.Size =
		Vector3.new(if size.X < size.Z then 0.2 else size.X, size.Y, if size.X < size.Z then size.Z else 0.2)
	pane.Color = GLASS_COLOR
	pane.Material = Enum.Material.Glass
	pane.Transparency = 0.6
	pane.CanCollide = false
	pane.CanQuery = true
	pane.CanTouch = true
	pane.CastShadow = false
	pane:AddTag(PANE_TAG)
end

-- The front (v = 0) or back wall.
local function longWall(h: House, back: boolean): Put
	local v0 = if back then h.depth - WALL else 0
	return function(name, a0, a1, y0, y1)
		local part = box(h, name, a0, y0, v0, a1, y1, v0 + WALL, h.spec.color, h.spec.material)
		if name == "Pane" then
			glaze(part)
		end
		return part
	end
end

local function sideWall(h: House, far: boolean): Put
	local u0 = if far then h.length - WALL else 0
	return function(name, a0, a1, y0, y1)
		local part = box(h, name, u0, y0, a0, u0 + WALL, y1, a1, h.spec.color, h.spec.material)
		if name == "Pane" then
			glaze(part)
		end
		return part
	end
end

local function columnAt(h: House, column: number): number
	return (column - 0.5) * h.length / COLUMNS
end

local function doorWidth(h: House): number
	return math.min(DOOR, h.length / COLUMNS - 0.2)
end

local function openingsFor(h: House, kind: FloorKind): { Opening }
	local list: { Opening } = {}
	if kind == "Closed" then
		return list
	end
	for column = 1, COLUMNS do
		local door = kind == "Door" and column == h.plan.door
		table.insert(list, {
			at = columnAt(h, column),
			width = if door then doorWidth(h) else WINDOW,
			door = door,
		})
	end
	return list
end

-- Ledges, shutters and the shop sign on the street side of a wall.
local function dressWall(h: House, back: boolean, floor: number, kind: FloorKind)
	if kind == "Closed" then
		return
	end
	local style, rand = h.spec.style, h.rand
	local y = (floor - 1) * h.storey
	local head = math.min(HEAD, h.storey - 1.4)
	local edge = if back then h.depth else 0
	local function out(studs: number): number
		return if back then edge + studs else edge - studs
	end
	local frame = style.frame or style.band or h.spec.color:Lerp(Color3.new(1, 1, 1), 0.35)
	trim(h, "HouseBand", 0, y + head, edge, h.length, y + head + 0.6, out(0.35), frame)
	for _, opening in openingsFor(h, kind) do
		local left, right = opening.at - opening.width / 2, opening.at + opening.width / 2
		if opening.door then
			for _, u in { left - 0.6, right } do
				trim(h, "DoorFrame", u, y, edge, u + 0.6, y + head, out(PIER_DEPTH + 0.1), frame)
			end
		else
			trim(h, "WindowLedge", left - 0.4, y + SILL - 0.4, edge, right + 0.4, y + SILL, out(0.6), frame)
			local shutters = style.shutters
			if shutters and floor == 2 and rand() < (style.shutterChance or 0.5) then
				local color = CityKit.pick(rand, shutters)
				for _, u in { left - 1.5, right + 0.1 } do
					trim(
						h,
						"HouseShutter",
						u,
						y + SILL,
						edge,
						u + 1.4,
						y + head,
						out(PIER_DEPTH + 0.12),
						color,
						Enum.Material.WoodPlanks
					)
				end
			end
		end
	end
	if floor ~= 1 or kind ~= "Door" then
		return
	end
	local centre = at(h, columnAt(h, h.plan.door), 0, edge)
	local outward = (at(h, 0, 0, out(1)) - at(h, 0, 0, edge)).Unit
	local signs = style.signs
	if signs and #signs > 0 then
		local spot = centre
			+ Vector3.new(0, style.signHeight or math.min(head + 1.7, h.storey - 0.2), 0)
			+ outward * (PIER_DEPTH + 0.15)
		local colors = style.signColors
			or { { bg = Color3.fromRGB(240, 236, 220), fg = Color3.fromRGB(30, 30, 30) } }
		CityKit.sign(
			h.model,
			CFrame.lookAt(spot, spot + outward),
			Vector2.new(doorWidth(h) + 2, 1.8),
			CityKit.pick(rand, signs),
			CityKit.pick(rand, colors),
			style.font
		)
	end
end

-- Stone piers up the front between the windows. They stand out into the street,
-- so windows look across it and not along it, at a team's spawns.
local function piers(h: House, back: boolean, kinds: { FloorKind })
	if kinds[1] == "Closed" and kinds[2] == "Closed" then
		return
	end
	local v0 = if back then h.depth else -PIER_DEPTH
	local color = (h.spec.style.frame or h.spec.color):Lerp(h.spec.color, 0.5)
	local function pier(u0: number, u1: number)
		box(h, "HousePier", u0, 0, v0, u1, 2 * h.storey - 0.6, v0 + PIER_DEPTH, color, h.spec.material)
	end
	local edge = 0
	for column = 1, COLUMNS do
		local half = (if column == h.plan.door and kinds[1] == "Door" then doorWidth(h) else WINDOW) / 2
		pier(edge, columnAt(h, column) - half)
		edge = columnAt(h, column) + half
	end
	pier(edge, h.length)
end

local function facesAlley(h: House, far: boolean): boolean
	local east = far ~= h.flip
	return (if east then h.spec.sideEast else h.spec.sideWest) == true
end

-- Where the windows in an end wall go, from the v = 0 wall: in the half that
-- has no stair standing against it.
local function sideOpenings(h: House, far: boolean): { number }
	local backwards = h.plan.turned and h.spec.cellar == nil and not h.turned
	if far ~= backwards then
		return if h.depth >= 34 then { 5, 12 } else { 5 }
	end
	return if h.depth >= 34 then { h.depth - 12, h.depth - 5 } else { h.depth - 5 }
end

local function walls(h: House)
	local spec = h.spec
	for floor = 1, 2 do
		local y = (floor - 1) * h.storey
		openWall(h, longWall(h, false), 0, h.length, y, openingsFor(h, spec.front[floor]))
		openWall(h, longWall(h, true), 0, h.length, y, openingsFor(h, spec.back[floor]))
		dressWall(h, false, floor, spec.front[floor])
		dressWall(h, true, floor, spec.back[floor])
	end
	piers(h, false, spec.front)
	piers(h, true, spec.back)
	local a, b = WALL, h.depth - WALL
	for _, far in { false, true } do
		local put = sideWall(h, far)
		if not facesAlley(h, far) then
			put("HouseWall", a, b, 0, 2 * h.storey)
			continue
		end
		-- The stairs stand along these walls; the windows go in the clear end.
		local openings: { Opening } = {}
		for _, spot in sideOpenings(h, far) do
			table.insert(openings, { at = spot, width = WINDOW, door = false })
		end
		for floor = 1, 2 do
			openWall(h, put, a, b, (floor - 1) * h.storey, openings)
		end
	end
end

-- Floors and stairs -------------------------------------------------------------------

-- A floor whose top is at y, with holes left for stairs and halls.
local function slab(
	h: House,
	name: string,
	y: number,
	thickness: number,
	holes: { Rect },
	color: Color3,
	material: Enum.Material
)
	local pieces: { Rect } = { { u0 = WALL, v0 = WALL, u1 = h.length - WALL, v1 = h.depth - WALL } }
	for _, hole in holes do
		local left: { Rect } = {}
		for _, p in pieces do
			local v0, v1 = math.clamp(hole.v0, p.v0, p.v1), math.clamp(hole.v1, p.v0, p.v1)
			local u0, u1 = math.clamp(hole.u0, p.u0, p.u1), math.clamp(hole.u1, p.u0, p.u1)
			if u1 - u0 < 0.05 or v1 - v0 < 0.05 then
				table.insert(left, p)
				continue
			end
			for _, q in
				{
					{ u0 = p.u0, v0 = p.v0, u1 = p.u1, v1 = v0 },
					{ u0 = p.u0, v0 = v1, u1 = p.u1, v1 = p.v1 },
					{ u0 = p.u0, v0 = v0, u1 = u0, v1 = v1 },
					{ u0 = u1, v0 = v0, u1 = p.u1, v1 = v1 },
				}
			do
				if q.u1 - q.u0 > 0.05 and q.v1 - q.v0 > 0.05 then
					table.insert(left, q)
				end
			end
		end
		pieces = left
	end
	for _, p in pieces do
		box(h, name, p.u0, y - thickness, p.v0, p.u1, y, p.v1, color, material)
	end
end

local function rail(h: House, y: number, u0: number, v0: number, u1: number, v1: number)
	box(
		h,
		"StairRail",
		u0,
		y,
		v0,
		u1,
		y + RAIL,
		v1,
		h.spec.style.balconyColor or WOODS[2],
		Enum.Material.Wood
	)
end

local function flight(h: House, from: Vector3, to: Vector3, color: Color3)
	local first = #h.model:GetChildren()
	MapKit.stairs(h.model, "HouseStairs", from, to, STAIR, color)
	local children = h.model:GetChildren()
	for index = first + 1, #children do
		children[index]:SetAttribute("House", true)
	end
end

local function run(rise: number): number
	return math.ceil(rise) * MapKit.STEP_RUN
end

-- Too shallow for stairs along the side walls: one runs along the middle.
local function isShallow(h: House): boolean
	return h.depth < NEAREST + run(h.storey) + HALL
end

-- The stair to the first floor climbs along the side nearer the middle of the
-- map; the one to the roof climbs back along the far side, over the cellar's.
local function stairHoles(r: House): (Rect, Rect)
	local length, depth, climb = r.length, r.depth, run(r.storey)
	if isShallow(r) then
		-- Against the back wall if nobody comes in that way: more room to pass.
		local shut = r.spec.back[1] == "Closed"
		local v0 = if shut then depth - WALL - STAIR else (depth - STAIR) / 2
		local only = { u0 = LANDING, v0 = v0, u1 = LANDING + climb, v1 = v0 + STAIR }
		return only, only
	end
	local start = math.min(LANDING, depth - climb - HALL)
	local far = length - WALL - STAIR
	return { u0 = WALL, v0 = start, u1 = WALL + STAIR, v1 = start + climb }, {
		u0 = far,
		v0 = depth - start - climb,
		u1 = far + STAIR,
		v1 = depth - start,
	}
end

local function stairs(r: House, terrace: boolean)
	local s = r.storey
	local low, high = stairHoles(r)
	local boards = Enum.Material.WoodPlanks
	if isShallow(r) then
		local middle = low.v0 + STAIR / 2
		flight(r, at(r, low.u0, 0, middle), at(r, low.u1, s, middle), MapKit.WOOD)
		slab(r, "HouseFloor", s, 1, { low }, FLOORBOARDS, boards)
		rail(r, s, low.u0, low.v0 - 0.3, low.u1, low.v0)
		rail(r, s, low.u0, low.v1, low.u1, low.v1 + 0.3)
		rail(r, s, low.u0 - 0.3, low.v0 - 0.3, low.u0, low.v1 + 0.3)
		slab(r, "HouseRoof", 2 * s, 1, {}, TILES, Enum.Material.Concrete)
		return
	end
	local holes = { low }
	local well = Interiors.well(r.plan, r.length, WALL)
	if well then
		table.insert(holes, well)
	end
	flight(r, at(r, low.u0 + STAIR / 2, 0, low.v0), at(r, low.u0 + STAIR / 2, s, low.v1), MapKit.WOOD)
	slab(r, "HouseFloor", s, 1, holes, FLOORBOARDS, boards)
	rail(r, s, low.u1, low.v0, low.u1 + 0.3, low.v1)
	if not terrace then
		slab(r, "HouseRoof", 2 * s, 1, {}, TILES, Enum.Material.Concrete)
		return
	end
	flight(r, at(r, high.u0 + STAIR / 2, s, high.v1), at(r, high.u0 + STAIR / 2, 2 * s, high.v0), MapKit.WOOD)
	slab(r, "HouseRoof", 2 * s, 1, { high }, TILES, Enum.Material.Concrete)
	rail(r, 2 * s, high.u0 - 0.3, high.v0, high.u0, high.v1)
	rail(r, 2 * s, high.u0 - 0.3, high.v1, high.u1, high.v1 + 0.3)
end

local function parapet(h: House, height: number)
	local y0, y1 = 2 * h.storey, 2 * h.storey + height
	local color = h.spec.style.parapet or h.spec.color
	local l, d, material = h.length, h.depth, h.spec.material
	box(h, "HouseParapet", 0, y0, 0, l, y1, WALL, color, material)
	box(h, "HouseParapet", 0, y0, d - WALL, l, y1, d, color, material)
	box(h, "HouseParapet", 0, y0, WALL, WALL, y1, d - WALL, color, material)
	box(h, "HouseParapet", l - WALL, y0, WALL, l, y1, d - WALL, color, material)
end

-- Rooms -----------------------------------------------------------------------------

-- Hands the house to Interiors, which puts up the inner walls and furniture.
local function furnish(r: House, terrace: boolean, cellarHole: Rect?)
	local spec, l, d = r.spec, r.length, r.depth
	local function hasOpenings(kinds: { FloorKind }): { boolean }
		return { kinds[1] ~= "Closed", kinds[2] ~= "Closed" }
	end
	local low, high = stairHoles(r)
	Interiors.furnish({
		plan = r.plan,
		put = function(name, u0, y0, v0, u1, y1, v1, color, material)
			return box(r, name, u0, y0, v0, u1, y1, v1, color, material)
		end,
		mark = function(u, y, v)
			room(r.map, at(r, u, y, v))
		end,
		length = l,
		depth = d,
		storey = r.storey,
		wall = WALL,
		door = columnAt(r, r.plan.door),
		shallow = isShallow(r),
		terrace = terrace,
		low = low,
		high = if terrace then high else nil,
		cellar = cellarHole,
		openFront = hasOpenings(spec.front),
		openBack = hasOpenings(spec.back),
		sideWindows = {
			near = if facesAlley(r, false) then sideOpenings(r, false) else {},
			far = if facesAlley(r, true) then sideOpenings(r, true) else {},
		},
		color = spec.color,
		accents = spec.style.shopColors or WOODS,
		seed = math.floor(math.abs(spec.min.X + spec.max.X) + math.abs(spec.min.Y + spec.max.Y) * 7),
	})
end

local function light(r: House)
	local l, d, s = r.length, r.depth, r.storey
	local well = Interiors.well(r.plan, l, WALL)
	for floor = 1, 2 do
		local ceiling = floor * s - 1.2
		if d < 28 then
			lamp(r.model, at(r, l / 2 + 3, ceiling, d / 2 - 2), 26)
			continue
		end
		if not (well and floor == 1) then
			lamp(r.model, at(r, l / 2, ceiling, d / 4), if well then 30 else 22)
		end
		lamp(r.model, at(r, l / 2, ceiling, d * 3 / 4), 22)
	end
end

-- Underground -------------------------------------------------------------------------

-- Every flat piece of ground over or under this rectangle, at the level `y`.
local function groundPieces(map: Instance, a: Vector3, b: Vector3, y: number): { BasePart }
	local lo, hi = a:Min(b), a:Max(b)
	local list: { BasePart } = {}
	for _, part in map:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		local half, centre = part.Size / 2, part.CFrame.Position
		local flat = part.CFrame.RightVector.X > 0.999 and part.CFrame.UpVector.Y > 0.999
		if
			flat
			and centre.Y + half.Y < y + 0.6
			and centre.Y - half.Y > y - 8
			and centre.X + half.X > lo.X
			and centre.X - half.X < hi.X
			and centre.Z + half.Z > lo.Z
			and centre.Z - half.Z < hi.Z
		then
			table.insert(list, part)
		end
	end
	return list
end

-- Cuts a rectangular hole through the ground.
local function dig(map: Instance, a: Vector3, b: Vector3, y: number)
	local lo, hi = a:Min(b), a:Max(b)
	for _, part in groundPieces(map, a, b, y) do
		local p0 = part.CFrame.Position - part.Size / 2
		local p1 = part.CFrame.Position + part.Size / 2
		local function keep(x0: number, z0: number, x1: number, z1: number)
			if x1 - x0 < 0.05 or z1 - z0 < 0.05 then
				return
			end
			local piece = part:Clone()
			piece.Size = Vector3.new(x1 - x0, part.Size.Y, z1 - z0)
			piece.CFrame = CFrame.new((x0 + x1) / 2, part.CFrame.Position.Y, (z0 + z1) / 2)
			piece.Parent = map
		end
		keep(p0.X, p0.Z, p1.X, math.max(p0.Z, lo.Z))
		keep(p0.X, math.min(p1.Z, hi.Z), p1.X, p1.Z)
		local z0, z1 = math.max(p0.Z, lo.Z), math.min(p1.Z, hi.Z)
		keep(p0.X, z0, math.max(p0.X, lo.X), z1)
		keep(math.min(p1.X, hi.X), z0, p1.X, z1)
		part:Destroy()
	end
end

-- How deep the ground goes under a point: 4 studs, more where canals are cut.
local function groundDepth(map: Instance, x: number, z: number, y: number): number
	local spot = Vector3.new(x, y, z)
	local depth = 0
	for _, part in groundPieces(map, spot - Vector3.new(0.1, 0, 0.1), spot + Vector3.new(0.1, 0, 0.1), y) do
		depth = math.max(depth, y - (part.CFrame.Position.Y - part.Size.Y / 2))
	end
	return depth
end

local function cellar(h: House, exit: "Side" | "Front" | "Back"): Rect
	local l, d = h.length, h.depth
	local middle = at(h, l / 2, 0, d / 2)
	local roof = groundDepth(h.map, middle.X, middle.Z, h.base)
	local deep = roof + Houses.CELLAR_HEADROOM
	local climb = run(deep)
	local far = l - WALL - STAIR
	local hole = { u0 = far, v0 = d - HALL - climb, u1 = far + STAIR, v1 = d - HALL }
	dig(h.map, at(h, hole.u0, 0, hole.v0), at(h, hole.u1, 0, hole.v1), h.base)
	flight(h, at(h, far + STAIR / 2, -deep, hole.v0), at(h, far + STAIR / 2, 0, hole.v1), MapKit.CONCRETE)
	rail(h, 0, hole.u0 - 0.3, hole.v0 - 0.3, hole.u0, hole.v1)
	rail(h, 0, hole.u0 - 0.3, hole.v0 - 0.3, hole.u1, hole.v0)
	local brick = Enum.Material.Brick
	box(h, "CellarFloor", 0, -deep - 1, 0, l, -deep, d, CELLAR_FLOOR, Enum.Material.Concrete)
	local half = Houses.TUNNEL_WIDTH / 2
	local function wall(name: string, open: boolean, long: boolean, start: number)
		local size = if long then l else d
		local function piece(a0: number, a1: number)
			if long then
				box(h, name, a0, -deep, start, a1, -roof, start + WALL, CELLAR_WALL, brick)
			else
				box(h, name, start, -deep, a0, start + WALL, -roof, a1, CELLAR_WALL, brick)
			end
		end
		if open then
			piece(0, size / 2 - half)
			piece(size / 2 + half, size)
		else
			piece(0, size)
		end
	end
	wall("CellarWall", exit == "Side", false, 0)
	wall("CellarWall", false, false, l - WALL)
	wall("CellarWall", exit == "Front", true, 0)
	wall("CellarWall", exit == "Back", true, d - WALL)
	box(h, "Barrels", WALL + 0.4, -deep, 1.6, WALL + 4, -deep + 3.4, 5, WOODS[2], Enum.Material.WoodPlanks)
	box(
		h,
		"Crate",
		l / 2 - 1.6,
		-deep,
		d - 5,
		l / 2 + 1.6,
		-deep + 3,
		d - 1.8,
		WOODS[3],
		Enum.Material.WoodPlanks
	)
	lamp(h.model, at(h, l / 2, -roof - 0.2, d / 2), 26)
	room(h.map, at(h, l / 2 - 1, -deep + 0.2, d / 2))
	return hole
end

-- A lit tunnel along straight runs between `points` (x, z), its ceiling the
-- underside of the ground. Half-width walls in the long runs break the view.
function Houses.tunnel(map: Instance, points: { Vector2 }, base: number?)
	local y = base or 0
	local width = Houses.TUNNEL_WIDTH
	local half = width / 2
	local first = points[1]:Lerp(points[2], 0.5)
	local top = y - groundDepth(map, first.X, first.Y, y)
	local bottom = top - Houses.CELLAR_HEADROOM
	local model = Instance.new("Model")
	model.Name = "Tunnel"
	model.Parent = map
	local function solid(name: string, a: Vector3, b: Vector3, color: Color3, material: Enum.Material)
		MapKit.box(model, name, a, b, color, material):SetAttribute("House", true)
	end
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local way = (to - from).Unit
		local length = (to - from).Magnitude
		local before = if index > 1 then (from - points[index - 1]).Unit else nil
		local after = if points[index + 2] then (points[index + 2] - to).Unit else nil
		local function spot(along: number, across: number, height: number): Vector3
			return Vector3.new(
				from.X + way.X * along - way.Y * across,
				height,
				from.Y + way.Y * along + way.X * across
			)
		end
		local a = if before then half else 0
		local b = length + (if after then half else 0)
		solid(
			"TunnelFloor",
			spot(a, -half, bottom - 1),
			spot(b, half, bottom),
			CELLAR_FLOOR,
			Enum.Material.Concrete
		)
		for _, side in { -1, 1 } do
			local normal = Vector2.new(-way.Y, way.X) * side
			local w0, w1 = 0, length
			if before then
				w0 = if normal:Dot(before) < -0.5 then half else -half - WALL
			end
			if after then
				w1 = if normal:Dot(after) > 0.5 then length - half else length + half + WALL
			end
			solid(
				"TunnelWall",
				spot(w0, side * half, bottom),
				spot(w1, side * (half + WALL), top),
				CELLAR_WALL,
				Enum.Material.Brick
			)
		end
		if length > 30 then
			for turn, share in { 0.32, 0.68 } do
				local side = if turn == 1 then -1 else 1
				solid(
					"TunnelScreen",
					spot(length * share - 0.6, 0, bottom),
					spot(length * share + 0.6, side * half, top),
					CELLAR_WALL,
					Enum.Material.Brick
				)
			end
		end
		local lamps = math.max(1, math.floor(length / 20 + 0.5))
		for i = 1, lamps do
			lamp(model, spot((i - 0.5) * length / lamps, 0, top - 0.2), 20)
		end
		room(map, spot(length / 2, 0, bottom + 0.2))
	end
end

-- The house ---------------------------------------------------------------------------

-- The house as its rooms see it: v runs from the wall the first stair starts
-- at. Plans that turn the stairs round measure from the back wall instead. The
-- cellar's stair stays where it is, so houses with one are never turned.
local function roomsOf(h: House): House
	if not h.plan.turned or h.spec.cellar then
		return h
	end
	local r = table.clone(h)
	r.spec = table.clone(h.spec)
	r.spec.fromNorth = not h.spec.fromNorth
	r.spec.front, r.spec.back = h.spec.back, h.spec.front
	r.turned = true
	return r
end

function Houses.build(map: Instance, spec: Spec): Model
	local model = Instance.new("Model")
	model.Name = "OpenHouse"
	model.Parent = map
	local middle = (spec.min.X + spec.max.X) / 2
	local east = if spec.towardEast == nil then middle < 0 else spec.towardEast
	local h: House = {
		map = map,
		model = model,
		spec = spec,
		flip = east,
		length = spec.max.X - spec.min.X,
		depth = spec.max.Y - spec.min.Y,
		base = spec.base or 0,
		storey = spec.floorHeight or spec.style.floorHeight,
		rand = CityKit.random(spec.seed),
		plan = Interiors.planFor(
			map,
			middle,
			(spec.min.Y + spec.max.Y) / 2,
			spec.max.Y - spec.min.Y,
			spec.plan
		),
		turned = false,
	}
	local r = roomsOf(h)
	local solidFloors = spec.solidFloors or 0
	local terrace = solidFloors == 0 and not isShallow(h)
	local hole: Rect? = nil
	if spec.cellar then
		hole = cellar(h, spec.cellar)
	end
	slab(h, "HouseFloor", 0.12, 0.12, if hole then { hole } else {}, TILES, Enum.Material.CeramicTiles)
	walls(h)
	stairs(r, terrace)
	furnish(r, terrace, hole)
	light(r)
	if solidFloors == 0 then
		parapet(h, if terrace then PARAPET else 1.4)
		return model
	end
	local faces: { CityKit.Face } = {}
	local front: CityKit.Face, back: CityKit.Face =
		if spec.fromNorth then "N" else "S", if spec.fromNorth then "S" else "N"
	if spec.front[2] ~= "Closed" then
		table.insert(faces, front)
	end
	if spec.back[2] ~= "Closed" then
		table.insert(faces, back)
	end
	local style = table.clone(spec.style)
	style.floorHeight = h.storey
	local upper = CityKit.block(map, {
		name = "OpenHouseTop",
		min = spec.min,
		max = spec.max,
		base = h.base + 2 * h.storey,
		floors = solidFloors,
		color = spec.color,
		material = spec.material,
		fronts = faces,
		style = style,
		seed = spec.seed + 5,
		upstairs = true,
	})
	for _, part in upper:GetChildren() do
		part:SetAttribute("House", true)
	end
	return model
end

return Houses
