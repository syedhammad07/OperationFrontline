--!strict
--!native
--!optimize 2
-- Works out where soldiers can walk on a built map, from the shapes of its
-- parts alone (no physics, so the tests run it too): a grid of cells, each
-- with the heights that can be stood on, filled outwards from the spawns.
-- StreetFronts uses it to decorate only walls that are walked past, and
-- MapService to scatter Free For All spawns over the whole map and to place
-- the zones and flags (survey).

local WalkGrid = {}

WalkGrid.CELL = 3 -- studs
WalkGrid.STANDING = 4 -- headroom a soldier needs at the least
local CELL, STANDING = WalkGrid.CELL, WalkGrid.STANDING
local CLIMB = 3.4 -- highest step between two cells: stairs, a jump
local SPOT_GAP = 24 -- studs between open spawn spots
local SPOT_CLEAR = 2.6 -- free ground on every side of one
local SPOT_HEADROOM = 7
local SPOT_EDGE = 6 -- and this far inside the boundary
local ROOM_CELLS = 4 -- how far around a spot `survey` looks for open ground

-- Called between small pieces of work, so a caller can spread it over frames.
export type Breathe = () -> ()
local function straightOn() end

export type Box = { part: BasePart, lo: Vector3, hi: Vector3, solid: boolean }

local function isUpright(cframe: CFrame): boolean
	local up, look = cframe.UpVector, cframe.LookVector
	local square = math.max(math.abs(look.X), math.abs(look.Z)) > 0.999
	return up.Y > 0.999 and square
end

function WalkGrid.readBoxes(model: Instance, breathe: Breathe?): { Box }
	local rest = breathe or straightOn
	local boxes: { Box } = {}
	for _, item in model:GetDescendants() do
		rest()
		if not item:IsA("BasePart") or item.Transparency > 0.5 then
			continue
		end
		local upright = isUpright(item.CFrame)
		local size = item.Size
		if upright and math.abs(item.CFrame.LookVector.X) > 0.5 then
			size = Vector3.new(size.Z, size.Y, size.X)
		elseif not upright then
			local widest = math.max(size.X, size.Y, size.Z) * 0.7 -- near enough for a slanted piece
			size = Vector3.new(widest, widest, widest)
		end
		local centre = item.CFrame.Position
		table.insert(boxes, {
			part = item,
			lo = centre - size / 2,
			hi = centre + size / 2,
			solid = item.CanCollide and upright,
		})
	end
	return boxes
end

-- The playable rectangle (x0, z0, x1, z1), from the map's boundary walls.
function WalkGrid.playArea(model: Instance): (number, number, number, number)
	local folder = model:FindFirstChild("Boundary")
	local lo = Vector3.new(math.huge, 0, math.huge)
	local hi = -lo
	for _, wall in if folder then folder:GetChildren() else {} do
		if wall:IsA("BasePart") then
			lo = lo:Min(wall.CFrame.Position)
			hi = hi:Max(wall.CFrame.Position)
		end
	end
	return lo.X, lo.Z, hi.X, hi.Z
end

-- Every place a soldier can walk to from the spawns: a grid of cells, each
-- with the heights that can be stood on. Without it the walls round flat
-- roofs nobody reaches would use up the budget.
export type Reach = { [number]: { number } }

local function cellOf(x: number, z: number): number
	return (math.floor(x / CELL) + 2048) * 4096 + math.floor(z / CELL) + 2048
end

function WalkGrid.standable(
	boxes: { Box },
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	breathe: Breathe?
): Reach
	local rest = breathe or straightOn
	local spans: { [number]: { Box } } = {}
	for _, box in boxes do
		rest()
		if not box.solid or box.hi.X < x0 or box.lo.X > x1 or box.hi.Z < z0 or box.lo.Z > z1 then
			continue
		end
		for i = math.ceil(math.max(box.lo.X, x0) / CELL - 0.5), math.floor(math.min(box.hi.X, x1) / CELL - 0.5) do
			for k = math.ceil(math.max(box.lo.Z, z0) / CELL - 0.5), math.floor(math.min(box.hi.Z, z1) / CELL - 0.5) do
				local key = (i + 2048) * 4096 + k + 2048
				local list = spans[key]
				if list then
					table.insert(list, box)
				else
					spans[key] = { box }
				end
			end
		end
	end
	local floors: Reach = {}
	for key, list in spans do
		rest()
		local tops: { number } = {}
		for _, box in list do
			local top, free = box.hi.Y, true
			for _, other in list do
				if other.lo.Y < top + STANDING and other.hi.Y > top + 0.05 then
					free = false
					break
				end
			end
			if free then
				table.insert(tops, top)
			end
		end
		floors[key] = tops
	end
	return floors
end

-- The cells reached from the spawns or, `back`, the ones a soldier can get
-- back to a spawn from: a drop into a pit counts for the first only. Also
-- returns how many cells away each is; `team` starts from that team's spawns.
local function spread(
	model: Instance,
	floors: Reach,
	back: boolean,
	rest: Breathe,
	team: string?
): (Reach, Reach)
	local reached: Reach = {}
	local distance: Reach = {}
	local queue: { { number } } = {}
	local function visit(key: number, from: number, steps: number)
		for _, top in floors[key] or {} do
			local seen = reached[key]
			local step = if back then from - top else top - from
			if step <= CLIMB and not (seen and table.find(seen, top)) then
				if seen then
					table.insert(seen, top)
					table.insert(distance[key], steps)
				else
					reached[key] = { top }
					distance[key] = { steps }
				end
				table.insert(queue, { key, top, steps })
			end
		end
	end
	local spawns = model:FindFirstChild("Spawns")
	for _, point in if spawns then spawns:GetChildren() else {} do
		if point:IsA("BasePart") and (not team or point:GetAttribute("Team") == team) then
			local p = point.CFrame.Position
			visit(cellOf(p.X, p.Z), p.Y, 0)
		end
	end
	local at = 1
	while queue[at] do
		rest()
		local key, height, steps = queue[at][1], queue[at][2], queue[at][3]
		for _, step in { 1, -1, 4096, -4096 } do
			visit(key + step, height, steps + 1)
		end
		at += 1
	end
	return reached, distance
end

function WalkGrid.reachable(model: Instance, floors: Reach, breathe: Breathe?): Reach
	local reached = spread(model, floors, false, breathe or straightOn)
	return reached
end

function WalkGrid.canWalk(reached: Reach, x: number, z: number, height: number): boolean
	for dx = -1, 1 do
		for dz = -1, 1 do
			for _, top in reached[cellOf(x + dx * CELL, z + dz * CELL)] or {} do
				if math.abs(top - height) < 1.5 then
					return true
				end
			end
		end
	end
	return false
end

-- Cells where something solid would touch a soldier, with the heights it does.
-- Unlike `standable` this counts slanted and invisible pieces: cars, props.
local function obstacles(model: Instance, rest: Breathe): { [number]: { { number } } }
	local taken: { [number]: { { number } } } = {}
	for _, item in model:GetDescendants() do
		rest()
		if not item:IsA("BasePart") or not item.CanCollide then
			continue
		end
		local size, frame = item.Size, item.CFrame
		local right, up, look = frame.RightVector, frame.UpVector, frame.LookVector
		local half = Vector3.new(
			math.abs(right.X) * size.X + math.abs(up.X) * size.Y + math.abs(look.X) * size.Z,
			math.abs(right.Y) * size.X + math.abs(up.Y) * size.Y + math.abs(look.Y) * size.Z,
			math.abs(right.Z) * size.X + math.abs(up.Z) * size.Y + math.abs(look.Z) * size.Z
		) / 2
		local lo, hi = frame.Position - half, frame.Position + half
		local span = { lo.Y - SPOT_HEADROOM, hi.Y - 0.3 }
		for i = math.ceil((lo.X - SPOT_CLEAR) / CELL - 0.5), math.floor((hi.X + SPOT_CLEAR) / CELL - 0.5) do
			for k = math.ceil((lo.Z - SPOT_CLEAR) / CELL - 0.5), math.floor((hi.Z + SPOT_CLEAR) / CELL - 0.5) do
				local key = (i + 2048) * 4096 + k + 2048
				local list = taken[key]
				if list then
					table.insert(list, span)
				else
					taken[key] = { span }
				end
			end
		end
	end
	return taken
end

-- Whether the ground goes on level in all four directions.
local function onFlatGround(reached: Reach, key: number, height: number): boolean
	for _, step in { 1, -1, 4096, -4096 } do
		local level = false
		for _, top in reached[key + step] or {} do
			level = level or math.abs(top - height) < 1
		end
		if not level then
			return false
		end
	end
	return true
end

-- An open place, how open the ground around it is (0 to 1), and how many cells
-- of walking it is from each team's nearest spawn.
export type Place = {
	read position: Vector3,
	read room: number,
	read steps: { [string]: number },
}

local function roomAround(there: Reach, key: number, height: number): number
	local open, all = 0, 0
	for i = -ROOM_CELLS, ROOM_CELLS do
		for k = -ROOM_CELLS, ROOM_CELLS do
			if i * i + k * k <= ROOM_CELLS * ROOM_CELLS then
				all += 1
				for _, top in there[key + i * 4096 + k] or {} do
					if math.abs(top - height) < 1.5 then
						open += 1
						break
					end
				end
			end
		end
	end
	return open / all
end

-- Open places all over the map, at foot level: clear of every solid thing,
-- well apart, and never somewhere there is no way out of.
function WalkGrid.survey(model: Instance, teams: { string }, breathe: Breathe?): { Place }
	local rest = breathe or straightOn
	local x0, z0, x1, z1 = WalkGrid.playArea(model)
	local floors = WalkGrid.standable(WalkGrid.readBoxes(model, rest), x0, z0, x1, z1, rest)
	local there, back = spread(model, floors, false, rest), spread(model, floors, true, rest)
	local taken = obstacles(model, rest)
	local from: { [string]: { at: Reach, steps: Reach } } = {}
	for _, team in teams do
		local at, steps = spread(model, floors, false, rest, team)
		from[team] = { at = at, steps = steps }
	end
	local keys: { number } = {}
	for key in there do
		if back[key] then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	local places: { Place } = {}
	for _, key in keys do
		rest()
		local x = (math.floor(key / 4096) - 2048 + 0.5) * CELL
		local z = (key % 4096 - 2048 + 0.5) * CELL
		if x < x0 + SPOT_EDGE or x > x1 - SPOT_EDGE or z < z0 + SPOT_EDGE or z > z1 - SPOT_EDGE then
			continue
		end
		for _, top in there[key] do
			local free = table.find(back[key], top) ~= nil and onFlatGround(there, key, top)
			for _, span in taken[key] or {} do
				free = free and not (top > span[1] and top < span[2])
			end
			local spot = Vector3.new(x, top, z)
			for _, other in places do
				free = free and (other.position - spot).Magnitude >= SPOT_GAP
			end
			local steps: { [string]: number } = {}
			for team, walk in from do
				local index = table.find(walk.at[key] or {}, top)
				if index then
					steps[team] = walk.steps[key][index]
				else
					free = false -- one team cannot get here at all
				end
			end
			if free then
				table.insert(places, { position = spot, room = roomAround(there, key, top), steps = steps })
			end
		end
	end
	return places
end

-- Just the places, to spawn at.
function WalkGrid.openSpots(model: Instance, breathe: Breathe?): { Vector3 }
	local spots: { Vector3 } = {}
	for _, place in WalkGrid.survey(model, {}, breathe) do
		table.insert(spots, place.position)
	end
	return spots
end

return WalkGrid
