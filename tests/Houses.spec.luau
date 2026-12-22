--!strict
-- The open houses (src/server/Maps/Houses, Interiors): every floor plan, at
-- every size the maps use, can be walked from the front door to every room by
-- something as wide as a soldier, whatever furniture landed where.

local roblox = require("@lune/roblox")
local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

local Houses, Interiors, MapKit = MapChecks.Houses, MapChecks.Interiors, MapChecks.MapKit
local Vector2, Vector3 = roblox.Vector2, roblox.Vector3

local RADIUS = 1.5 -- a bot's
local HEIGHT = 5
local STEP = 1.3 -- up from one stud to the next: a stair
local OVER = 2.4 -- and what the body's edge may already be over
local DROP = 1.3

local STYLE = {
	floorHeight = 11,
	windowWidth = 3,
	windowHeight = 5,
	windowSpacing = 6,
	shopColors = { roblox.Color3.fromRGB(90, 60, 44) },
}

type Case = { depth: number, storey: number, cellar: string?, back: { string }?, length: number? }
local CASES: { Case } = {
	{ depth = 16, storey = 10 },
	{ depth = 18, storey = 10 },
	{ depth = 18, storey = 10, back = { "Closed", "Closed" } },
	{ depth = 20, storey = 10, back = { "Closed", "Closed" } },
	{ depth = 24, storey = 11 },
	{ depth = 24, storey = 11, cellar = "Side" },
	{ depth = 26, storey = 11 },
	{ depth = 28, storey = 10 },
	{ depth = 30, storey = 10, cellar = "Side" },
	{ depth = 32, storey = 11, cellar = "Side", back = { "Closed", "Closed" } },
	{ depth = 34, storey = 11, length = 24 },
	{ depth = 34, storey = 11.6, cellar = "Side" },
	{ depth = 36, storey = 10, cellar = "Side" },
	{ depth = 42, storey = 10.5, length = 28 },
	{ depth = 46, storey = 10, back = { "Closed", "Closed" } },
}

local function build(case: Case, plan: string?, east: boolean, turned: boolean?): any
	local map = roblox.Instance.new("Model")
	MapKit.box(map, "Ground", Vector3.new(-90, -4, -30), Vector3.new(90, 0, 80))
	local length = case.length or 26
	local x0 = if east then 20 else -20 - length
	Houses.build(map, {
		min = Vector2.new(x0, 0),
		max = Vector2.new(x0 + length, case.depth),
		fromNorth = turned,
		front = { "Door", "Windows" },
		back = case.back or { "Door", "Windows" },
		sideWest = true,
		sideEast = true,
		floorHeight = case.storey,
		cellar = case.cellar,
		color = roblox.Color3.fromRGB(200, 190, 170),
		material = roblox.Enum.Material.Plaster,
		style = STYLE,
		seed = if east then 7001 else 1,
		plan = plan,
	})
	return map
end

type Solid = { x0: number, y0: number, z0: number, x1: number, y1: number, z1: number }

local function solids(map: any): { Solid }
	local list: { Solid } = {}
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			local p, half = part.CFrame.Position, part.Size / 2
			if math.abs(part.CFrame.LookVector.X) > 0.5 then
				half = Vector3.new(half.Z, half.Y, half.X)
			end
			table.insert(list, {
				x0 = p.X - half.X,
				y0 = p.Y - half.Y,
				z0 = p.Z - half.Z,
				x1 = p.X + half.X,
				y1 = p.Y + half.Y,
				z1 = p.Z + half.Z,
			})
		end
	end
	return list
end

-- The solids near each stud, so that the walk below stays quick.
local function gridOf(list: { Solid }): { [number]: { Solid } }
	local grid: { [number]: { Solid } } = {}
	for _, s in list do
		for x = math.max(-60, math.floor(s.x0 - 2)), math.min(60, math.ceil(s.x1 + 2)) do
			for z = math.max(-12, math.floor(s.z0 - 2)), math.min(60, math.ceil(s.z1 + 2)) do
				local key = (x + 512) * 1024 + z + 512
				local cell = grid[key]
				if cell then
					table.insert(cell, s)
				else
					grid[key] = { s }
				end
			end
		end
	end
	return grid
end

-- The height stood at after stepping onto x, z from height `from`, if there is room.
local function stand(grid: { [number]: { Solid } }, x: number, z: number, from: number): number?
	local near = grid[(x + 512) * 1024 + z + 512] or {}
	local floor = -math.huge
	for _, s in near do
		if x >= s.x0 and x <= s.x1 and z >= s.z0 and z <= s.z1 and s.y1 <= from + STEP then
			floor = math.max(floor, s.y1)
		end
	end
	if floor < from - DROP then
		return nil
	end
	for _, s in near do
		if s.y1 > floor + OVER and s.y0 < floor + HEIGHT then
			if x + RADIUS > s.x0 and x - RADIUS < s.x1 and z + RADIUS > s.z0 and z - RADIUS < s.z1 then
				return nil
			end
		end
	end
	return floor
end

-- Every place walked to from the street in front of the house.
local function walk(map: any, x: number, z: number): { { number } }
	local grid = gridOf(solids(map))
	local seen: { [string]: boolean } = {}
	local queue = { { x, 0, z } }
	local at = 1
	while queue[at] do
		local here = queue[at]
		for _, way in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local nx, nz = here[1] + way[1], here[3] + way[2]
			if math.abs(nx) > 56 or nz < -8 or nz > 56 then
				continue
			end
			local y = stand(grid, nx, nz, here[2])
			local key = if y then `{nx}:{nz}:{math.floor(y * 2 + 0.5)}` else ""
			if y and not seen[key] then
				seen[key] = true
				table.insert(queue, { nx, y, nz })
			end
		end
		at += 1
	end
	return queue
end

local function unreached(map: any): { string }
	local reached = walk(map, 0, -6)
	local missing: { string } = {}
	for _, mark in map:FindFirstChild("Rooms"):GetChildren() do
		local spot = mark.Value
		local found = false
		for _, place in reached do
			if
				math.abs(place[1] - spot.X) < 1.5
				and math.abs(place[3] - spot.Z) < 1.5
				and math.abs(place[2] - spot.Y) < 1
			then
				found = true
				break
			end
		end
		if not found then
			table.insert(missing, tostring(spot))
		end
	end
	return missing
end

-- The furniture and inner walls, told from the middle of the map outwards.
local function layout(map: any, turned: boolean): { string }
	local list: { string } = {}
	for _, part in map:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Ground" and part.CanCollide then
			local p, s = part.CFrame.Position, part.Size
			local z = if turned then 34 - p.Z else p.Z
			table.insert(
				list,
				string.format("%s %.1f %.1f %.1f %.1f", part.Name, math.abs(p.X), p.Y, z, s.X * s.Y * s.Z)
			)
		end
	end
	table.sort(list)
	return list
end

T.describe("Open houses", function()
	for _, plan in Interiors.PLANS do
		T.it(`{plan.name}: every room can be walked to at every size`, function()
			local problems: { string } = {}
			for _, case in CASES do
				if case.depth < plan.minDepth then
					continue
				end
				for _, spot in unreached(build(case, plan.name, false)) do
					table.insert(problems, `depth {case.depth} {case.cellar or "no"} cellar: {spot}`)
				end
			end
			if #problems > 0 then
				error(`{#problems} out of reach: {table.concat(problems, "; ", 1, math.min(#problems, 8))}`)
			end
		end)

		T.it(`{plan.name}: both teams get the same rooms`, function()
			local case: Case = { depth = 34, storey = 11 }
			local west = layout(build(case, plan.name, false), false)
			for _, turned in { false, true } do
				local east = layout(build(case, plan.name, true, turned), turned)
				T.equal(#east, #west)
				for index, line in west do
					T.equal(east[index], line)
				end
			end
		end)
	end

	T.it("gives neighbours different plans, and opposite numbers the same", function()
		local map = roblox.Instance.new("Model")
		local first = Interiors.planFor(map, -30, 20, 40)
		local second = Interiors.planFor(map, -70, 20, 40)
		T.equal(first ~= second, true)
		T.equal(Interiors.planFor(map, 30, 20, 40), first)
		T.equal(Interiors.planFor(map, 70, -20, 40), second)
	end)

	T.it("never puts a plan in a house too small for it", function()
		local map = roblox.Instance.new("Model")
		for index = 1, 12 do
			local plan = Interiors.planFor(map, index * 30, 0, 20)
			T.equal(plan.minDepth <= 20, true)
		end
	end)
end)

return T.finish()
