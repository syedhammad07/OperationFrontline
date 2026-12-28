--!strict
--!optimize 2
-- Finishes the walls the city maps leave plain. A map's builder dresses its
-- main streets by hand; this looks at every other tall wall a player can
-- stand in front of and gives it a base course, a string course, doors,
-- shutters and windows in colours taken from the wall itself. Decoration
-- only: nothing here collides, stops a bullet or casts a shadow, and the
-- same map always comes out the same. Runs on the built model before it
-- reaches the players, and needs no physics, so the tests run it too.

local CityKit = require(script.Parent.CityKit)
local MapKit = require(script.Parent.MapKit)
local WalkGrid = require(script.Parent.WalkGrid)

local StreetFronts = {}

StreetFronts.MAX_ADDED = 1100 -- parts per map
StreetFronts.MAP_PARTS = 5600 -- and none past this many in all

local MIN_WALL_HEIGHT = 9 -- of wall above the street
local MIN_RUN = 7 -- studs of plain wall worth dressing
local STEP = 2 -- studs between samples along a wall
local REACH = 1.8 -- where a passer-by would stand, off the wall
local BEYOND_EDGE = 8 -- walls just past the invisible boundary are seen too
local DETAIL_DEPTH = 1.7 -- decoration this near the wall counts as dressing
local SLOT = 8 -- studs per door or window
local FLOOR = 10
local OVERHANG = 1.5 -- a wall starting this far up has a passage under it, not a door
local MAX_UPPER_FLOORS = 2 -- above that nobody looks
local STAND_IN = "SkylineWindows" -- the plain windows CityProps.skyline gives far buildings
local DRESSED_TO = 28 -- studs up: stand-ins above this stay
local STANDING = WalkGrid.STANDING
local CELL = WalkGrid.CELL

type Box = WalkGrid.Box
type Run = {
	origin: Vector3, -- on the wall at street level, where the run starts
	along: Vector3,
	out: Vector3,
	length: number,
	height: number, -- of wall above the street
	color: Color3,
	folder: Instance,
	strips: { BasePart }, -- the skyline's stand-in windows, replaced by real ones
}

local function covers(box: Box, x: number, z: number): boolean
	return x > box.lo.X and x < box.hi.X and z > box.lo.Z and z < box.hi.Z
end

-- Street level in front of the wall at (x, z), or nil when nobody can stand there.
local function streetAt(near: { Box }, wall: Box, x: number, z: number): number?
	local street: number? = nil
	for _, box in near do
		if box.solid and box ~= wall and covers(box, x, z) and box.hi.Y < wall.hi.Y - MIN_WALL_HEIGHT then
			street = math.max(street or -math.huge, box.hi.Y)
		end
	end
	if not street then
		return nil
	end
	local head = (street :: number) + STANDING
	for _, box in near do
		if box.solid and covers(box, x, z) and box.lo.Y < head and box.hi.Y > head then
			return nil -- another building fills the space
		end
	end
	return street
end

-- Whether something already decorates the wall at this point.
local function dressed(near: { Box }, wall: Box, point: Vector3, out: Vector3, street: number): boolean
	for _, box in near do
		local tall = box.hi.Y - box.lo.Y
		if
			box == wall
			or box.part.Name == STAND_IN
			or tall < 1.6
			or box.lo.Y > street + 20
			or box.hi.Y < street + 1.5
		then
			continue
		end
		local centre = (box.lo + box.hi) / 2
		local off = (centre - point):Dot(out)
		local half = (box.hi - box.lo) / 2
		local along = Vector3.new(math.abs(out.Z), 0, math.abs(out.X))
		local gap = math.abs((centre - point):Dot(along)) - half:Dot(along)
		if off > -0.2 and off < DETAIL_DEPTH and gap < 1.5 then
			return true
		end
	end
	return false
end

local FACES = {
	{ out = Vector3.new(0, 0, -1), along = Vector3.new(1, 0, 0) },
	{ out = Vector3.new(0, 0, 1), along = Vector3.new(-1, 0, 0) },
	{ out = Vector3.new(-1, 0, 0), along = Vector3.new(0, 0, -1) },
	{ out = Vector3.new(1, 0, 0), along = Vector3.new(0, 0, 1) },
}

local function overlaps(box: Box, wall: Box, margin: number): boolean
	return box.hi.X > wall.lo.X - margin
		and box.lo.X < wall.hi.X + margin
		and box.hi.Z > wall.lo.Z - margin
		and box.lo.Z < wall.hi.Z + margin
end

-- Every stretch of plain wall on one side of `wall` that players walk past.
local function plainRuns(
	wall: Box,
	near: { Box },
	face: any,
	walked: (number, number, number) -> boolean,
	runs: { Run }
)
	local size = wall.hi - wall.lo
	local centre = (wall.lo + wall.hi) / 2
	local out: Vector3, along: Vector3 = face.out, face.along
	local length = math.abs(size:Dot(along))
	local start = centre + out * (math.abs(size:Dot(out)) / 2) - along * (length / 2)
	local strips: { BasePart } = {}
	for _, box in near do
		local off = ((box.lo + box.hi) / 2 - start):Dot(out)
		if box.part.Name == STAND_IN and math.abs(off) < 1 and box.lo.Y < wall.lo.Y + DRESSED_TO then
			table.insert(strips, box.part)
		end
	end
	local runStart: number?, runStreet = nil, 0
	local function close(at: number)
		if runStart and at - runStart >= MIN_RUN then
			local origin = start + along * runStart
			table.insert(runs, {
				origin = Vector3.new(origin.X, runStreet, origin.Z),
				along = along,
				out = out,
				length = at - runStart,
				height = wall.hi.Y - runStreet,
				color = wall.part.Color,
				folder = wall.part.Parent :: Instance,
				strips = strips,
			})
		end
		runStart = nil
	end
	local at = STEP / 2
	while at < length do
		local point = start + along * at
		local spot = point + out * REACH
		local street = streetAt(near, wall, spot.X, spot.Z)
		if street and (wall.lo.Y > street + OVERHANG or not walked(spot.X, spot.Z, street)) then
			street = nil
		end
		local plain = street ~= nil and not dressed(near, wall, point, out, street)
		if plain and runStart and math.abs(street :: number - runStreet) < 0.6 then
			runStreet = math.max(runStreet, street :: number)
		else
			close(at - STEP / 2)
			if plain then
				runStart, runStreet = at - STEP / 2, street :: number
			end
		end
		at += STEP
	end
	close(length)
end

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local DOORS = {
	Color3.fromRGB(92, 58, 40),
	Color3.fromRGB(52, 74, 70),
	Color3.fromRGB(70, 48, 44),
	Color3.fromRGB(62, 70, 88),
}

type Look = { trim: Color3, base: Color3 }

local function lookFor(color: Color3): Look
	local light = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return {
		trim = color:Lerp(if light > 0.62 then BLACK else WHITE, 0.28),
		base = color:Lerp(BLACK, 0.35),
	}
end

local function piece(
	run: Run,
	shape: MapKit.Shape?,
	name: string,
	size: Vector3,
	at: number,
	up: number,
	off: number,
	color: Color3,
	material: Enum.Material?
): BasePart
	local position = run.origin + run.along * at + Vector3.new(0, up, 0) + run.out * off
	local place = CFrame.lookAt(position, position + run.out)
	if shape then
		return CityKit.shaped(run.folder, shape, name, size, place, color, material)
	end
	return CityKit.detail(run.folder, name, size, place, color, material)
end

local function window(run: Run, look: Look, at: number, up: number, tall: number, rand: CityKit.Random)
	local position = run.origin + run.along * at + Vector3.new(0, up, 0)
	local glass =
		CityKit.glazing(run.folder, "Front", 3, tall, CFrame.lookAt(position, position + run.out), look.trim)
	if rand() < 0.4 then
		CityKit.glow(glass, rand)
	end
end

local function streetLevel(run: Run, look: Look, rand: CityKit.Random)
	for _, strip in run.strips do
		strip:Destroy()
	end
	local middle = run.length / 2
	piece(run, "Plinth", "BaseCourse", Vector3.new(run.length, 1.6, 0.7), middle, 0.8, 0, look.base)
	if run.height > FLOOR + 1 then
		piece(run, "Cornice", "StringCourse", Vector3.new(run.length, 0.8, 1.1), middle, FLOOR, 0, look.trim)
	end
	local slots = math.max(1, math.floor(run.length / SLOT))
	local width = run.length / slots
	for slot = 1, slots do
		local at = (slot - 0.5) * width
		local roll = rand()
		if roll < 0.24 then
			piece(
				run,
				nil,
				"FrontSurround",
				Vector3.new(4.6, 7.9, 0.5),
				at,
				3.95,
				0.15,
				look.trim,
				Enum.Material.Concrete
			)
			local position = run.origin + run.along * at + Vector3.new(0, 3.6, 0) + run.out * 0.28
			CityKit.door(
				run.folder,
				"FrontDoor",
				Vector2.new(3.6, 7.2),
				CFrame.lookAt(position, position + run.out),
				CityKit.pick(rand, DOORS)
			)
		elseif roll < 0.46 then
			piece(
				run,
				"RollShutter",
				"FrontShutter",
				Vector3.new(math.min(width - 1.4, 6.4), 7, 0.5),
				at,
				3.5,
				0.16,
				CityKit.pick(rand, DOORS):Lerp(WHITE, 0.25),
				Enum.Material.Metal
			)
		else
			window(run, look, at, 5.2, 3.6, rand)
		end
	end
end

local function upperFloor(run: Run, look: Look, floor: number, rand: CityKit.Random)
	local slots = math.max(1, math.floor(run.length / SLOT))
	local width = run.length / slots
	for slot = 1, slots do
		window(run, look, (slot - 0.5) * width, floor * FLOOR + 5, 4.6, rand)
	end
end

-- Dresses every plain street wall of a built map; returns the parts added.
local function partsIn(model: Instance): number
	local count = 0
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

function StreetFronts.dress(model: Instance, breathe: WalkGrid.Breathe?): number
	local rest = breathe or function() end
	local budget = math.min(StreetFronts.MAX_ADDED, StreetFronts.MAP_PARTS - partsIn(model))
	local boxes = WalkGrid.readBoxes(model, rest)
	local x0, z0, x1, z1 = WalkGrid.playArea(model)
	local reached = WalkGrid.reachable(model, WalkGrid.standable(boxes, x0, z0, x1, z1, rest), rest)
	local function walked(x: number, z: number, height: number): boolean
		-- Walls just past the boundary count from the nearest point inside it.
		if x < x0 - BEYOND_EDGE or x > x1 + BEYOND_EDGE or z < z0 - BEYOND_EDGE or z > z1 + BEYOND_EDGE then
			return false
		end
		return WalkGrid.canWalk(
			reached,
			math.clamp(x, x0 + CELL, x1 - CELL),
			math.clamp(z, z0 + CELL, z1 - CELL),
			height
		)
	end
	local runs: { Run } = {}
	for _, wall in boxes do
		rest()
		local size = wall.hi - wall.lo
		local isWall = wall.solid
			and size.Y >= MIN_WALL_HEIGHT
			and math.max(size.X, size.Z) >= MIN_RUN
			and wall.part:GetAttribute("House") == nil -- real rooms, real windows
			and wall.part:IsA("Part")
			and wall.part.Shape == Enum.PartType.Block
			and overlaps(
				wall,
				{ part = wall.part, lo = Vector3.new(x0, 0, z0), hi = Vector3.new(x1, 0, z1), solid = true },
				BEYOND_EDGE
			)
		if not isWall then
			continue
		end
		local near: { Box } = {}
		for _, box in boxes do
			if overlaps(box, wall, REACH + 1) then
				table.insert(near, box)
			end
		end
		for _, face in FACES do
			plainRuns(wall, near, face, walked, runs)
		end
	end
	-- The longest stretches first, street level before the floors above, so a
	-- busy map spends its budget where it shows.
	table.sort(runs, function(a: Run, b: Run)
		if a.length ~= b.length then
			return a.length > b.length
		end
		local p, q = a.origin, b.origin
		return if p.X ~= q.X then p.X < q.X else p.Z < q.Z
	end)
	local rand = CityKit.random(#runs * 131 + 7)
	local added = 0
	for floor = 0, MAX_UPPER_FLOORS do
		for _, run in runs do
			rest()
			local cost = 2 + 2 * math.max(1, math.floor(run.length / SLOT))
			local fits = floor == 0 or run.height > floor * FLOOR + 8.5
			if fits and added + cost <= budget then
				local look = lookFor(run.color)
				if floor == 0 then
					streetLevel(run, look, rand)
				else
					upperFloor(run, look, floor, rand)
				end
				added += cost
			end
		end
	end
	return added
end

return StreetFronts
