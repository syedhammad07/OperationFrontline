--!strict
-- What is inside the open houses (Houses): five floor plans, and the furniture
-- of their rooms (docs/CITY_MAPS_DESIGN.md, "Open houses").
--   * A plan says which column the doors are in, which way round the stairs
--     go, where the inner walls stand, and what each floor is used for.
--   * Rooms are furnished by trying pieces along the walls in turn. The ways
--     from door to door, to the stairs and to the room marks are kept clear
--     first, so a piece only ever lands where nobody needs to walk.
--   * Coordinates are a Houses room's own: u along the front, v in from the
--     wall the first stair starts at. The first stair climbs along u = 0 and
--     the one to the roof comes back along the far side.

local CityKit = require(script.Parent.CityKit)

local Interiors = {}

export type Rect = { u0: number, v0: number, u1: number, v1: number }
export type Use =
	"Shop"
	| "Cafe"
	| "Store"
	| "Hall"
	| "Parlour"
	| "Home"
	| "Lounge"
	| "Office"
	| "Study"
	| "Flat"
export type Plan = {
	name: string,
	door: number, -- which of the four columns, from the side towards the middle of the map
	turned: boolean, -- the stairs start at the back of the house
	uses: { Use }, -- of the ground floor and the first floor
	side: "None" | "Rooms" | "Well", -- a closed side room on both floors, or a hall two floors high
	minDepth: number,
}
export type Put = (
	name: string,
	u0: number,
	y0: number,
	v0: number,
	u1: number,
	y1: number,
	v1: number,
	color: Color3,
	material: Enum.Material
) -> Part
export type Space = {
	plan: Plan,
	put: Put,
	mark: (u: number, y: number, v: number) -> (),
	length: number,
	depth: number,
	storey: number,
	wall: number, -- how thick the walls are
	door: number, -- u of the middle of the doors
	shallow: boolean,
	terrace: boolean,
	low: Rect, -- the first stair
	high: Rect?, -- the one to the roof
	cellar: Rect?, -- the hole for the one to the cellar
	openFront: { boolean }, -- whether each floor has windows in the v = 0 wall
	openBack: { boolean },
	sideWindows: { near: { number }, far: { number } }, -- v of their middles
	color: Color3,
	accents: { Color3 },
	seed: number,
}

Interiors.PLANS = {
	{ name = "Shop", door = 2, turned = false, uses = { "Shop", "Home" }, side = "None", minDepth = 0 },
	{ name = "Cafe", door = 3, turned = true, uses = { "Cafe", "Lounge" }, side = "None", minDepth = 0 },
	{ name = "Hall", door = 2, turned = false, uses = { "Hall", "Study" }, side = "Well", minDepth = 32 },
	{ name = "Store", door = 3, turned = false, uses = { "Store", "Office" }, side = "None", minDepth = 0 },
	{ name = "Flats", door = 2, turned = true, uses = { "Parlour", "Flat" }, side = "Rooms", minDepth = 32 },
} :: { Plan }

local WAY = 5.4 -- width kept clear for walking; bots need four
local WALL_WIDTH = 0.8
local DOORWAY, DOOR_HEAD = 5, 8.4
local SILL = 3 -- pieces no higher than this may stand under a window
local WELL_U, WELL_V = 12, 14.5 -- the two-storey hall: from here to the far corner
local RAIL = 3
local MOST_PIECES = 9 -- on a floor

local BOARDS = Enum.Material.WoodPlanks
local WOOD = Enum.Material.Wood
local FABRIC = Enum.Material.Fabric
local METAL = Enum.Material.Metal
local SMOOTH = Enum.Material.SmoothPlastic
local WOODS = {
	Color3.fromRGB(110, 78, 52),
	Color3.fromRGB(86, 62, 46),
	Color3.fromRGB(134, 104, 74),
}
local FABRICS = {
	Color3.fromRGB(122, 58, 52),
	Color3.fromRGB(62, 84, 98),
	Color3.fromRGB(96, 104, 74),
	Color3.fromRGB(150, 122, 84),
}
local LINEN = Color3.fromRGB(222, 216, 204)
local STEEL = Color3.fromRGB(150, 154, 158)
local DARK = Color3.fromRGB(44, 44, 48)
local WHITE = Color3.fromRGB(226, 226, 222)
local LEAF = Color3.fromRGB(72, 112, 62)
local CLAY = Color3.fromRGB(150, 92, 66)
local GOODS = {
	Color3.fromRGB(176, 72, 54),
	Color3.fromRGB(206, 160, 70),
	Color3.fromRGB(70, 110, 120),
	Color3.fromRGB(110, 124, 74),
}

-- Plans -----------------------------------------------------------------------------

type Rota = { chosen: { [string]: Plan }, next: number }
local rotas: { [Instance]: Rota } = setmetatable({}, { __mode = "k" }) :: any

-- The next plan in turn for a house, so that a map shows as many as it can.
-- Its opposite number in the other half gets the same one: `x` and `z` are the
-- middle of the house, and both kinds of symmetry only change their signs.
function Interiors.planFor(map: Instance, x: number, z: number, depth: number, name: string?): Plan
	local rota = rotas[map]
	if not rota then
		rota = { chosen = {}, next = math.floor(math.abs(x) + math.abs(z)) % #Interiors.PLANS }
		rotas[map] = rota
	end
	local key = `{math.floor(math.abs(x) + 0.5)}:{math.floor(math.abs(z) + 0.5)}:{name or ""}`
	local known = rota.chosen[key]
	if known then
		return known
	end
	for turn = 0, #Interiors.PLANS - 1 do
		local index = (rota.next + turn) % #Interiors.PLANS + 1
		local plan = Interiors.PLANS[index]
		if depth >= plan.minDepth and (name == nil or plan.name == name) then
			if not name then
				rota.next = index
			end
			rota.chosen[key] = plan
			return plan
		end
	end
	error(`no plan {name or ""} for a house {depth} studs deep`)
end

-- The hole in the first floor over a two-storey hall.
function Interiors.well(plan: Plan, length: number, wall: number): Rect?
	if plan.side ~= "Well" then
		return nil
	end
	return { u0 = WELL_U, v0 = wall, u1 = length - wall, v1 = WELL_V }
end

-- Pieces ------------------------------------------------------------------------------

-- Draws in a piece's own box: a along the wall, b out from it, y up.
type Draw = (
	name: string,
	a0: number,
	y0: number,
	b0: number,
	a1: number,
	y1: number,
	b1: number,
	color: Color3,
	material: Enum.Material
) -> Part
type Look = { wood: Color3, fabric: Color3, accent: Color3, rand: CityKit.Random }
type Piece = {
	width: number,
	out: number,
	height: number,
	free: boolean?, -- stands away from the walls
	draw: (draw: Draw, look: Look) -> (),
}

local function trim(part: Part)
	CityKit.decor(part)
end

-- Puts real goods where a plain block was drawn: x along the shelf, z out.
local function goods(block: Part, shape: "Stock" | "Produce")
	local size, place = block.Size, block.CFrame
	if size.X < size.Z then
		size, place = Vector3.new(size.Z, size.Y, size.X), place * CFrame.Angles(0, math.rad(90), 0)
	end
	local shaped =
		CityKit.shaped(block.Parent :: Instance, shape, block.Name, size, place, block.Color, block.Material)
	shaped:SetAttribute("House", block:GetAttribute("House"))
	block:Destroy()
end

local function shelves(name: string, width: number, height: number, rows: number): Piece
	return {
		width = width,
		out = 1.4,
		height = height,
		draw = function(draw, look)
			draw(name, 0, 0, 0, width, height, 1, look.wood, BOARDS)
			for row = 1, rows do
				local y = (row - 1) * height / rows + 0.5
				local long = width * (0.6 + 0.3 * look.rand())
				local color = CityKit.pick(look.rand, GOODS)
				goods(
					draw(
						"Goods",
						0.3,
						y,
						1,
						long,
						y + height / rows - 0.7,
						1.4,
						color,
						Enum.Material.Cardboard
					),
					"Stock"
				)
			end
		end,
	}
end

local PIECES: { [string]: Piece } = {
	Bookcase = shelves("Bookcase", 4.6, 6.8, 4),
	Shelves = shelves("Shelf", 4.6, 6.4, 3),
	Rack = shelves("Rack", 6, 7, 3),
	Counter = {
		width = 6,
		out = 1.8,
		height = 3,
		draw = function(draw, look)
			draw("ShopCounter", 0, 0, 0, 6, 2.7, 1.6, look.accent, BOARDS)
			trim(draw("CounterTop", -0.1, 2.7, 0, 6.1, 2.95, 1.8, look.wood, WOOD))
			trim(draw("Till", 3.8, 2.95, 0.5, 5, 3.8, 1.3, DARK, SMOOTH))
		end,
	},
	Fridge = {
		width = 2.8,
		out = 2.4,
		height = 6.6,
		draw = function(draw, _look)
			draw("Fridge", 0, 0, 0, 2.8, 6.6, 2.3, WHITE, SMOOTH)
			trim(draw("FridgeHandle", 2.3, 2.4, 2.3, 2.5, 5, 2.45, STEEL, METAL))
		end,
	},
	Stove = {
		width = 5.4,
		out = 2.2,
		height = 3,
		draw = function(draw, look)
			draw("Kitchen", 0, 0, 0, 5.4, 2.8, 2.1, WHITE:Lerp(look.accent, 0.35), SMOOTH)
			trim(draw("Worktop", 0, 2.8, 0, 5.4, 3, 2.2, look.wood, WOOD))
			trim(draw("Hob", 0.4, 3, 0.4, 2.4, 3.08, 1.8, DARK, METAL))
		end,
	},
	Sofa = {
		width = 6,
		out = 2.8,
		height = 3,
		draw = function(draw, look)
			draw("Sofa", 0, 0, 0, 6, 1.5, 2.8, look.fabric, FABRIC)
			draw("SofaBack", 0, 1.5, 0, 6, 3, 0.8, look.fabric, FABRIC)
			trim(draw("SofaArm", 0, 1.5, 0.8, 0.7, 2.2, 2.8, look.fabric, FABRIC))
			trim(draw("SofaArm", 5.3, 1.5, 0.8, 6, 2.2, 2.8, look.fabric, FABRIC))
		end,
	},
	Bed = {
		width = 4.4,
		out = 6.6,
		height = 3,
		draw = function(draw, look)
			draw("Bed", 0, 0, 0, 4.4, 1.2, 6.6, look.wood, WOOD)
			trim(draw("Mattress", 0.15, 1.2, 0.3, 4.25, 1.8, 6.5, LINEN, FABRIC))
			trim(draw("Blanket", 0.1, 1.25, 2.6, 4.3, 1.9, 6.55, look.fabric, FABRIC))
			trim(draw("Pillow", 0.8, 1.8, 0.5, 3.6, 2.2, 1.8, WHITE, FABRIC))
		end,
	},
	Wardrobe = {
		width = 4,
		out = 1.9,
		height = 7,
		draw = function(draw, look)
			draw("Wardrobe", 0, 0, 0, 4, 7, 1.8, look.wood, BOARDS)
			trim(draw("WardrobeDoor", 1.95, 0.4, 1.8, 2.05, 6.6, 1.86, DARK, SMOOTH))
		end,
	},
	Desk = {
		width = 4.8,
		out = 4,
		height = 3,
		draw = function(draw, look)
			draw("Desk", 0, 2.3, 0, 4.8, 2.6, 2.2, look.wood, WOOD)
			draw("DeskEnd", 0, 0, 0, 1.3, 2.3, 2.1, look.wood, WOOD)
			trim(draw("DeskEnd", 4.5, 0, 0, 4.8, 2.3, 2.1, look.wood, WOOD))
			trim(draw("Screen", 1.5, 2.6, 0.5, 3.3, 3.9, 0.7, DARK, SMOOTH))
			trim(draw("ChairSeat", 1.6, 1.3, 2.4, 3.2, 1.6, 3.8, look.fabric, FABRIC))
			trim(draw("ChairBack", 1.6, 1.6, 3.6, 3.2, 3.4, 3.8, look.fabric, FABRIC))
		end,
	},
	Table = {
		width = 4,
		out = 6,
		height = 3,
		free = true,
		draw = function(draw, look)
			draw("Table", 0, 2.4, 1.6, 4, 2.7, 4.4, look.wood, WOOD)
			trim(draw("TableLeg", 1.6, 0, 2.6, 2.4, 2.4, 3.4, look.wood, WOOD))
			for _, b in { 0, 4.8 } do
				trim(draw("ChairSeat", 1.2, 1.3, b, 2.8, 1.6, b + 1.2, look.accent, WOOD))
				local back = if b == 0 then 0 else 5.8
				trim(draw("ChairBack", 1.2, 0, back, 2.8, 3.2, back + 0.2, look.accent, WOOD))
			end
		end,
	},
	Display = {
		width = 5,
		out = 2.6,
		height = 3,
		free = true,
		draw = function(draw, look)
			draw("DisplayTable", 0, 0, 0, 5, 2.4, 2.6, look.accent, BOARDS)
			for index = 1, 3 do
				local a = (index - 1) * 1.6 + 0.3
				goods(
					draw("Goods", a, 2.4, 0.4, a + 1.3, 3.2, 2.2, GOODS[index], Enum.Material.Plaster),
					"Produce"
				)
			end
		end,
	},
	Crates = {
		width = 4.2,
		out = 3.4,
		height = 5,
		draw = function(draw, look)
			draw("Crate", 0, 0, 0, 3.4, 3, 3.4, WOODS[3], BOARDS)
			draw("Crate", 0.4, 3, 0.3, 2.6, 5, 2.5, WOODS[1], BOARDS)
			trim(draw("Box", 3.4, 0, 0.6, 4.2, 0.9, 1.8, look.accent, SMOOTH))
		end,
	},
	Bench = {
		width = 6,
		out = 2.2,
		height = 4.4,
		draw = function(draw, look)
			draw("Workbench", 0, 0, 0, 6, 2.8, 2, look.wood, BOARDS)
			trim(draw("Vice", 0.6, 2.8, 0.7, 1.6, 3.5, 1.7, STEEL, METAL))
			trim(draw("Toolbox", 3.4, 2.8, 0.6, 5, 3.6, 1.5, GOODS[1], METAL))
		end,
	},
	Cabinet = {
		width = 3.2,
		out = 1.8,
		height = 5,
		draw = function(draw, _look)
			draw("Cabinet", 0, 0, 0, 3.2, 5, 1.7, STEEL, METAL)
			trim(draw("Drawers", 0.3, 2.4, 1.7, 2.9, 2.55, 1.76, DARK, METAL))
		end,
	},
	Plant = {
		width = 1.8,
		out = 1.8,
		height = 4,
		draw = function(draw, _look)
			trim(draw("PlantPot", 0.4, 0, 0.4, 1.4, 1.2, 1.4, CLAY, SMOOTH))
			local leaves = draw("PlantLeaves", -0.2, 1, -0.2, 2, 3.2, 2, LEAF, Enum.Material.Grass)
			leaves.Shape = Enum.PartType.Ball
			trim(leaves)
		end,
	},
	Vent = {
		width = 3,
		out = 2.4,
		height = 3.4,
		free = true,
		draw = function(draw, _look)
			draw("RoofVent", 0, 0, 0, 3, 3.2, 2.4, STEEL, METAL)
			trim(draw("VentGrille", 0.3, 0.6, 2.4, 2.7, 2.6, 2.46, DARK, METAL))
		end,
	},
	Tank = {
		width = 3.6,
		out = 3.6,
		height = 5.4,
		draw = function(draw, look)
			draw("WaterTank", 0, 0.9, 0, 3.6, 5.2, 3.6, STEEL:Lerp(look.accent, 0.25), METAL)
			draw("TankStand", 0.2, 0, 0.2, 3.4, 0.9, 3.4, DARK, METAL)
		end,
	},
	Lounger = {
		width = 2.2,
		out = 5,
		height = 2.4,
		draw = function(draw, look)
			draw("Lounger", 0, 0, 0, 2.2, 1, 5, look.fabric, FABRIC)
			trim(draw("LoungerBack", 0, 1, 0, 2.2, 2.4, 0.5, look.fabric, FABRIC))
		end,
	},
}

-- What goes in each kind of room, most telling pieces first.
local SETS: { [string]: { string } } = {
	Shop = { "Counter", "Shelves", "Display", "Shelves", "Fridge", "Crates", "Display", "Shelves", "Plant" },
	Cafe = { "Table", "Counter", "Fridge", "Table", "Stove", "Plant", "Table", "Shelves", "Plant" },
	Store = { "Rack", "Crates", "Bench", "Rack", "Crates", "Rack", "Cabinet", "Crates" },
	Hall = { "Display", "Table", "Bookcase", "Counter", "Plant", "Bookcase", "Sofa", "Plant", "Bookcase" },
	Parlour = { "Sofa", "Table", "Stove", "Fridge", "Bookcase", "Plant", "Wardrobe", "Counter" },
	Home = { "Bed", "Wardrobe", "Table", "Stove", "Sofa", "Plant", "Bookcase" },
	Lounge = { "Sofa", "Bookcase", "Sofa", "Plant", "Table", "Cabinet", "Bookcase" },
	Office = { "Desk", "Cabinet", "Desk", "Bookcase", "Cabinet", "Plant", "Desk" },
	Study = { "Desk", "Bookcase", "Sofa", "Bookcase", "Plant", "Bookcase" },
	Flat = { "Bed", "Wardrobe", "Desk", "Bookcase", "Plant", "Stove", "Table" },
}
local PAINTS: { [string]: Color3 } = {
	Shop = Color3.fromRGB(226, 214, 186),
	Cafe = Color3.fromRGB(94, 132, 126),
	Store = Color3.fromRGB(172, 170, 162),
	Hall = Color3.fromRGB(216, 196, 160),
	Parlour = Color3.fromRGB(176, 112, 92),
	Home = Color3.fromRGB(202, 178, 138),
	Lounge = Color3.fromRGB(104, 122, 148),
	Office = Color3.fromRGB(188, 198, 196),
	Study = Color3.fromRGB(98, 120, 96),
	Flat = Color3.fromRGB(206, 168, 152),
}
local RUGS =
	{ Cafe = true, Hall = true, Parlour = true, Home = true, Lounge = true, Study = true, Flat = true }
local ROOFS: { [string]: { string } } = {
	Shop = { "Crates", "Vent", "Tank" },
	Cafe = { "Lounger", "Table", "Lounger", "Plant", "Plant" },
	Store = { "Vent", "Crates", "Vent" },
	Hall = { "Plant", "Vent", "Lounger", "Plant" },
	Flats = { "Tank", "Lounger", "Vent", "Crates" },
}

-- Placing ------------------------------------------------------------------------------

type Floor = {
	y: number,
	busy: { Rect }, -- nothing may stand here
	windows: { Rect }, -- nor anything taller than a sill here
	bounds: Rect,
}
type Side = "Near" | "Far" | "Front" | "Back"

local function overlaps(a: Rect, b: Rect): boolean
	return a.u0 < b.u1 and a.u1 > b.u0 and a.v0 < b.v1 and a.v1 > b.v0
end

local function isFree(floor: Floor, rect: Rect, height: number): boolean
	local b = floor.bounds
	if rect.u0 < b.u0 or rect.v0 < b.v0 or rect.u1 > b.u1 or rect.v1 > b.v1 then
		return false
	end
	for _, taken in floor.busy do
		if overlaps(rect, taken) then
			return false
		end
	end
	if height > SILL then
		for _, window in floor.windows do
			if overlaps(rect, window) then
				return false
			end
		end
	end
	return true
end

-- The piece's box when it stands `along` studs down a wall.
local function footprint(piece: Piece, bounds: Rect, side: Side, along: number): Rect
	local w, d = piece.width, piece.out
	if side == "Near" then
		return { u0 = bounds.u0, v0 = along, u1 = bounds.u0 + d, v1 = along + w }
	elseif side == "Far" then
		return { u0 = bounds.u1 - d, v0 = along, u1 = bounds.u1, v1 = along + w }
	elseif side == "Front" then
		return { u0 = along, v0 = bounds.v0, u1 = along + w, v1 = bounds.v0 + d }
	end
	return { u0 = along, v0 = bounds.v1 - d, u1 = along + w, v1 = bounds.v1 }
end

local function drawPiece(space: Space, floor: Floor, piece: Piece, rect: Rect, side: Side, look: Look)
	piece.draw(function(name, a0, y0, b0, a1, y1, b1, color, material)
		local u0, v0, u1, v1 = rect.u0 + b0, rect.v0 + a0, rect.u0 + b1, rect.v0 + a1
		if side == "Far" then
			u0, u1 = rect.u1 - b0, rect.u1 - b1
		elseif side == "Front" then
			u0, v0, u1, v1 = rect.u0 + a0, rect.v0 + b0, rect.u0 + a1, rect.v0 + b1
		elseif side == "Back" then
			u0, v0, u1, v1 = rect.u0 + a0, rect.v1 - b0, rect.u0 + a1, rect.v1 - b1
		end
		return space.put(name, u0, floor.y + y0, v0, u1, floor.y + y1, v1, color, material)
	end, look)
end

local SIDES: { Side } = { "Far", "Back", "Near", "Front" }

-- Where a piece could go: against a wall, or for a free one anywhere.
local function spotFor(floor: Floor, piece: Piece, first: number): (Rect?, Side)
	local b = floor.bounds
	if piece.free then
		for u = b.u0 + 0.5, b.u1 - piece.width, 1 do
			for v = b.v0 + 0.5, b.v1 - piece.out, 1 do
				local rect = { u0 = u, v0 = v, u1 = u + piece.width, v1 = v + piece.out }
				if isFree(floor, rect, piece.height) then
					return rect, "Front"
				end
			end
		end
		return nil, "Front"
	end
	for turn = 0, #SIDES - 1 do
		local side = SIDES[(first + turn) % #SIDES + 1]
		local long = side == "Near" or side == "Far"
		local from, to = if long then b.v0 else b.u0, if long then b.v1 else b.u1
		for along = from + 0.3, to - piece.width, 0.5 do
			local rect = footprint(piece, b, side, along)
			if isFree(floor, rect, piece.height) then
				return rect, side
			end
		end
	end
	return nil, "Front"
end

local function furnishFloor(space: Space, floor: Floor, set: { string }, look: Look)
	local placed = 0
	for index, name in set do
		local piece = PIECES[name]
		local rect, side = spotFor(floor, piece, index)
		if rect and placed < MOST_PIECES then
			drawPiece(space, floor, piece, rect, side, look)
			table.insert(
				floor.busy,
				{ u0 = rect.u0 - 0.2, v0 = rect.v0 - 0.2, u1 = rect.u1 + 0.2, v1 = rect.v1 + 0.2 }
			)
			placed += 1
		end
	end
end

-- Inner walls and the ways round them ---------------------------------------------------

local function way(floor: Floor, u0: number, v0: number, u1: number, v1: number)
	table.insert(floor.busy, {
		u0 = math.min(u0, u1),
		v0 = math.min(v0, v1),
		u1 = math.max(u0, u1),
		v1 = math.max(v0, v1),
	})
end

local function inner(space: Space, floor: Floor, u0: number, v0: number, u1: number, v1: number, low: number?)
	local color = space.color:Lerp(Color3.new(1, 1, 1), 0.3)
	local y0, y1 = floor.y + (low or 0), floor.y + space.storey - 1
	space.put("RoomWall", u0, y0, v0, u1, y1, v1, color, Enum.Material.Plaster)
	if not low then
		way(floor, u0, v0, u1, v1)
	end
end

-- A wall across the middle, in line with the doors, so that no shot goes in at
-- one and out at the other; the way round it is past the other half.
local function crossWall(space: Space, floor: Floor, upstairs: boolean)
	local l, middle, half = space.length, space.depth / 2, WAY / 2
	local stair = space.low.u1
	local low = (space.plan.door == 2) ~= upstairs -- whether it stands in the lower half of u
	local a0, a1 = if low then stair else l / 2, if low then l / 2 else l - stair
	inner(space, floor, a0, middle - WALL_WIDTH / 2, a1, middle + WALL_WIDTH / 2)
	local g0, g1 = if low then l / 2 else stair, if low then l - stair else l / 2
	local d0, d1 = space.door - half, space.door + half
	way(floor, d0, 0, d1, middle)
	way(floor, d0, middle, d1, space.depth)
	way(floor, g0, middle - WAY, g1, middle + WAY)
	way(floor, math.min(d0, g0), middle - WAY, math.max(d1, g1), middle + WAY)
end

-- A closed room in the far front corner, with a doorway in its long wall.
local function sideRoom(space: Space, floor: Floor)
	local u0 = space.length / 2 + 0.2
	local u1 = u0 + WALL_WIDTH
	local v1 = space.depth / 2 - WAY
	local at = (space.wall + v1) / 2
	local d0, d1 = at - DOORWAY / 2, at + DOORWAY / 2
	inner(space, floor, u0, space.wall, u1, d0)
	inner(space, floor, u0, d1, u1, v1)
	inner(space, floor, u0, d0, u1, d1, DOOR_HEAD)
	inner(space, floor, u1, v1 - WALL_WIDTH, space.length - space.wall, v1)
	way(floor, u0 - 3, d0, u1 + 3.4, d1)
end

-- Things that take no room: painted end walls, a rug and a picture. Nothing
-- collides with them, so they may lie in the ways.
local function dress(space: Space, index: number, look: Look)
	local use = space.plan.uses[index]
	local paint = PAINTS[use]
	local l, d, wall = space.length, space.depth, space.wall
	local y0 = (index - 1) * space.storey + 0.12
	local y1 = index * space.storey - 1
	for _, far in { false, true } do
		if #(if far then space.sideWindows.far else space.sideWindows.near) == 0 then
			local u = if far then l - wall - 0.06 else wall
			trim(space.put("WallPaint", u, y0, wall, u + 0.06, y1, d - wall, paint, Enum.Material.Plaster))
			trim(space.put("Skirting", u - 0.02, y0, wall, u + 0.1, y0 + 0.7, d - wall, look.wood, WOOD))
		end
	end
	if space.shallow then
		return
	end
	local middle = d / 2 + WALL_WIDTH / 2
	if RUGS[use] then
		local v = middle + 1
		trim(space.put("Rug", l / 2 - 5, y0, v, l / 2 + 5, y0 + 0.05, v + 6.5, look.fabric, FABRIC))
		trim(space.put("Rug", l / 2 - 4.4, y0, v + 0.6, l / 2 + 4.4, y0 + 0.08, v + 5.9, LINEN, FABRIC))
	end
	local left = (space.plan.door == 2) == (index == 1)
	local u = if left then (space.low.u1 + l / 2) / 2 else (l / 2 + l - space.low.u1) / 2
	local y = y0 + 4
	trim(space.put("PictureFrame", u - 2, y, middle, u + 2, y + 2.8, middle + 0.1, DARK, WOOD))
	trim(space.put("Picture", u - 1.8, y + 0.2, middle, u + 1.8, y + 2.6, middle + 0.14, look.accent, SMOOTH))
end

local function emptyFloor(space: Space, index: number): Floor
	local l, d, wall = space.length, space.depth, space.wall
	local floor: Floor = {
		y = (index - 1) * space.storey + (if index == 1 then 0.12 else 0),
		busy = {},
		windows = {},
		bounds = { u0 = wall, v0 = wall, u1 = l - wall, v1 = d - wall },
	}
	if space.openFront[index] then
		table.insert(floor.windows, { u0 = 0, v0 = 0, u1 = l, v1 = wall + 0.5 })
	end
	if space.openBack[index] then
		table.insert(floor.windows, { u0 = 0, v0 = d - wall - 0.5, u1 = l, v1 = d })
	end
	for _, v in space.sideWindows.near do
		table.insert(floor.windows, { u0 = 0, v0 = v - 2.2, u1 = wall + 0.5, v1 = v + 2.2 })
	end
	for _, v in space.sideWindows.far do
		table.insert(floor.windows, { u0 = l - wall - 0.5, v0 = v - 2.2, u1 = l, v1 = v + 2.2 })
	end
	local low = space.low
	way(floor, low.u0, low.v0, low.u1 + 0.3, low.v1)
	return floor
end

local function markBothEnds(space: Space, floor: Floor)
	local u = if space.plan.side == "Well" and floor.y > 1 then space.door - 0.5 else space.door
	space.mark(u, floor.y + 0.1, 5)
	space.mark(u + (if space.plan.side == "Well" then 0 else 1), floor.y + 0.1, space.depth - 5)
end

-- The two floors of a house deep enough for stairs along its sides.
local function deepFloors(space: Space): { Floor }
	local l, d, wall, low = space.length, space.depth, space.wall, space.low
	local ground, upper = emptyFloor(space, 1), emptyFloor(space, 2)
	way(ground, 0, 0, space.door, math.max(low.v0, 4.5)) -- to the foot of the stair
	way(upper, 0, low.v1, space.door, low.v1 + 4.5) -- and from its top
	local cellar = space.cellar
	if cellar then
		way(ground, cellar.u0 - 0.3, cellar.v0 - 0.3, l, d)
		way(ground, space.door, cellar.v1, l, d)
	end
	local high = space.high
	if high then
		way(upper, high.u0, high.v0, l, d)
		way(upper, space.door, high.v1 - 3.5, l, d) -- the first steps can be climbed from the side
	end
	crossWall(space, ground, false)
	crossWall(space, upper, true)
	local well = Interiors.well(space.plan, l, wall)
	if well then
		local wood = space.accents[1]
		local y = upper.y
		way(upper, well.u0 - 0.3, 0, l, well.v1 + 0.3)
		space.put("StairRail", well.u0 - 0.3, y, wall, well.u0, y + RAIL, well.v1, wood, WOOD)
		space.put("StairRail", well.u0 - 0.3, y, well.v1, well.u1, y + RAIL, well.v1 + 0.3, wood, WOOD)
	elseif space.plan.side == "Rooms" then
		sideRoom(space, ground)
		sideRoom(space, upper)
	end
	markBothEnds(space, ground)
	markBothEnds(space, upper)
	return { ground, upper }
end

local function shallowFloors(space: Space): { Floor }
	local l, d, low = space.length, space.depth, space.low
	local floors: { Floor } = {}
	for index = 1, 2 do
		local floor = emptyFloor(space, index)
		way(floor, 0, 0, low.u0, d) -- the foot of the stair
		way(floor, low.u1, low.v0 - 1, low.u1 + 4.5, d) -- its top
		way(floor, 0, low.v0 - 5, low.u1 + 4.5, low.v0) -- along it
		way(floor, space.door - WAY / 2, 0, space.door + WAY / 2, d)
		way(floor, l - 7, d / 2 - 2, l - 3, d / 2 + 2)
		space.mark(l - 5, floor.y + 0.1, d / 2)
		table.insert(floors, floor)
	end
	return floors
end

local function furnishRoof(space: Space, look: Look)
	local high = space.high
	if not high then
		return
	end
	local l, d, wall = space.length, space.depth, space.wall
	local u, v = l / 2 - 2.5, d / 2
	local roof: Floor = {
		y = 2 * space.storey,
		busy = {},
		windows = {},
		bounds = { u0 = wall, v0 = wall, u1 = l - wall, v1 = d - wall },
	}
	way(roof, high.u0 - 0.6, high.v0, l, high.v1 + 0.6)
	way(roof, u - 3, high.v0 - 5, l, high.v0) -- from the top of the stair
	way(roof, u - 3, v - 3, l, v + 3)
	way(roof, u - 3, high.v0 - 5, u + 3, v)
	space.mark(u, roof.y + 0.2, v)
	furnishFloor(space, roof, ROOFS[space.plan.name], look)
end

-- Inner walls, furniture and room marks for the whole house.
function Interiors.furnish(space: Space)
	local rand = CityKit.random(space.seed)
	local floors = if space.shallow then shallowFloors(space) else deepFloors(space)
	for index, floor in floors do
		local look: Look = {
			wood = CityKit.pick(rand, WOODS),
			fabric = CityKit.pick(rand, FABRICS),
			accent = CityKit.pick(rand, space.accents),
			rand = rand,
		}
		furnishFloor(space, floor, SETS[space.plan.uses[index]], look)
		dress(space, index, look)
	end
	if space.terrace then
		furnishRoof(space, {
			wood = WOODS[3],
			fabric = CityKit.pick(rand, FABRICS),
			accent = CityKit.pick(rand, space.accents),
			rand = rand,
		})
	end
end

return Interiors
