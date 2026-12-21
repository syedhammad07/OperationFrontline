--!strict
-- Rows of city buildings and the street pieces every city map shares
-- (docs/CITY_MAPS_DESIGN.md). A row splits a strip of ground into buildings
-- of varied widths, heights and colours, each a CityKit block; cuts leave
-- gaps for alleys and stairs.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local MapKit = require(script.Parent.MapKit)

local CityRows = {}

export type Range = { number }
export type Wall = { color: Color3, material: Enum.Material }
export type RowSpec = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	base: number?,
	axis: ("X" | "Z")?, -- the row runs along x (default) or z
	fronts: { CityKit.Face }, -- dressed faces of every building
	shopFaces: { CityKit.Face }?, -- nil: no shops
	first: boolean?, -- dress the outer end of the first building (west or south)
	last: boolean?, -- and of the last one (east or north)
	floors: Range,
	widths: Range?, -- building widths along the row (8 to 14)
	seed: number,
	style: CityKit.Style,
	walls: { Wall },
	name: string?,
	-- Called for each building with its footprint and the height of its
	-- flat roof (parapet included), to add a pitched roof or the like.
	onBlock: ((min: Vector2, max: Vector2, top: number, seed: number) -> ())?,
}

-- [a, b] with the cut ranges taken out.
function CityRows.without(a: number, b: number, cuts: { Range }): { Range }
	local pieces: { Range } = { { a, b } }
	for _, cut in cuts do
		local next: { Range } = {}
		for _, piece in pieces do
			if cut[2] <= piece[1] or cut[1] >= piece[2] then
				table.insert(next, piece)
			else
				if cut[1] > piece[1] then
					table.insert(next, { piece[1], cut[1] })
				end
				if cut[2] < piece[2] then
					table.insert(next, { cut[2], piece[2] })
				end
			end
		end
		pieces = next
	end
	return pieces
end

-- Whether `x` is the edge of one of the cuts (a building end facing a gap).
function CityRows.isEdge(x: number, cuts: { Range }): boolean
	for _, cut in cuts do
		if x == cut[1] or x == cut[2] then
			return true
		end
	end
	return false
end

-- A row of buildings filling the rectangle x0..x1, z0..z1.
function CityRows.row(parent: Instance, spec: RowSpec)
	local rand = CityKit.random(spec.seed)
	local alongZ = spec.axis == "Z"
	local from = if alongZ then spec.z0 else spec.x0
	local to = if alongZ then spec.z1 else spec.x1
	local low, high = 8, 14
	if spec.widths then
		low, high = spec.widths[1], spec.widths[2]
	end
	local startFace: CityKit.Face = if alongZ then "S" else "W"
	local endFace: CityKit.Face = if alongZ then "N" else "E"
	local at = from
	local index = 0
	while to - at > 0.5 do
		local width = low + rand() * (high - low)
		if to - (at + width) < low * 0.75 then
			width = to - at
		end
		index += 1
		local fronts = table.clone(spec.fronts)
		if index == 1 and spec.first then
			fronts[#fronts + 1] = startFace
		end
		if at + width >= to - 0.01 and spec.last then
			fronts[#fronts + 1] = endFace
		end
		local wall = CityKit.pick(rand, spec.walls)
		local floors = rand(spec.floors[1], spec.floors[2])
		local min = if alongZ then Vector2.new(spec.x0, at) else Vector2.new(at, spec.z0)
		local max = if alongZ then Vector2.new(spec.x1, at + width) else Vector2.new(at + width, spec.z1)
		CityKit.block(parent, {
			name = spec.name or "Building",
			min = min,
			max = max,
			base = spec.base,
			floors = floors,
			color = wall.color,
			material = wall.material,
			fronts = fronts,
			shops = spec.shopFaces ~= nil,
			shopFaces = spec.shopFaces,
			style = spec.style,
			seed = spec.seed * 41 + index,
		})
		if spec.onBlock then
			spec.onBlock(
				min,
				max,
				(spec.base or 0) + floors * spec.style.floorHeight + 1.4,
				spec.seed * 43 + index
			)
		end
		at += width
	end
end

-- A row with gaps cut out of it; each piece's ends facing a gap get dressed.
function CityRows.cutRow(parent: Instance, spec: RowSpec, cuts: { Range })
	local alongZ = spec.axis == "Z"
	local from = if alongZ then spec.z0 else spec.x0
	local to = if alongZ then spec.z1 else spec.x1
	for index, piece in CityRows.without(from, to, cuts) do
		local part = table.clone(spec)
		if alongZ then
			part.z0, part.z1 = piece[1], piece[2]
		else
			part.x0, part.x1 = piece[1], piece[2]
		end
		part.first = spec.first or CityRows.isEdge(piece[1], cuts)
		part.last = spec.last or CityRows.isEdge(piece[2], cuts)
		part.seed = spec.seed * 7 + index
		CityRows.row(parent, part)
	end
end

-- Six spawn points per team, Alpha at -x and Bravo at +x, facing the centre.
-- Builds a row in the west half and its mirror image (x -> -x) in the
-- east half, for maps whose halves mirror each other across x = 0. Cuts
-- are given in the west half's coordinates along the row's axis.
local TURN_X: { [CityKit.Face]: CityKit.Face } = { W = "E", E = "W", N = "N", S = "S" }

local function turnFaces(list: { CityKit.Face }?): { CityKit.Face }?
	if not list then
		return nil
	end
	local out: { CityKit.Face } = {}
	for _, face in list do
		table.insert(out, TURN_X[face])
	end
	return out
end

function CityRows.mirrored(parent: Instance, spec: RowSpec, cuts: { Range }?)
	local westCuts = cuts or {}
	CityRows.cutRow(parent, spec, westCuts)
	local east = table.clone(spec)
	east.x0, east.x1 = -spec.x1, -spec.x0
	east.fronts = turnFaces(spec.fronts) :: { CityKit.Face }
	east.shopFaces = turnFaces(spec.shopFaces)
	east.seed = spec.seed + 7000
	local eastCuts: { Range } = westCuts
	if spec.axis == "Z" then
		-- Along z the row keeps its ends; only its faces turn.
		east.first, east.last = spec.first, spec.last
	else
		east.first, east.last = spec.last, spec.first
		eastCuts = {}
		for _, cut in westCuts do
			table.insert(eastCuts, { -cut[2], -cut[1] })
		end
	end
	CityRows.cutRow(parent, east, eastCuts)
end

function CityRows.spawns(parent: Instance, x: number, y: number, zs: { number })
	for _, z in zs do
		MapKit.spawn(parent, Vector3.new(-x, y + 0.5, z), "Alpha", Vector3.new(0, y, z))
		MapKit.spawn(parent, Vector3.new(x, y + 0.5, z), "Bravo", Vector3.new(0, y, z))
	end
end

-- A strip of paving or road with its top at `y`.
function CityRows.ground(
	parent: Instance,
	name: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	y: number,
	color: Color3,
	material: Enum.Material
): Part
	return MapKit.box(parent, name, Vector3.new(x0, y - 0.6, z0), Vector3.new(x1, y, z1), color, material)
end

-- Overhead wires across a lane running along x between z0 and z1, every
-- 7 to 11 studs, well above head height.
function CityRows.wires(
	parent: Instance,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	seed: number
)
	local rand = CityKit.random(seed)
	local x = x0 + 3
	while x < x1 - 2 do
		local a = Vector3.new(x + (rand() - 0.5) * 4, y + 10 + rand() * 6, z0 + 0.4)
		local b = Vector3.new(x + (rand() - 0.5) * 6, y + 10 + rand() * 6, z1 - 0.4)
		CityProps.wire(parent, a, b, 0.5 + rand() * 1.5)
		x += 7 + rand() * 4
	end
end

return CityRows
