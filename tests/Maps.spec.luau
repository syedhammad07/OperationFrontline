--!strict
-- Builds the grey-box maps outside Studio (Lune's Roblox instances) and
-- checks what can be checked without physics: they build, each team has six
-- spawn points inside the play area, every spawn stands on ground with room
-- for a body (no wall or prop overlapping it), and the part count stays modest.
-- Walkability, sightlines and balance still need a play test in Studio.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local T = require("./lib/TestKit")

local MAX_PARTS = 2000
local BODY_SAMPLE_HEIGHTS = { 1, 2.5, 4, 5.5 } -- above the spawn point, feet to head
local GROUND_PROBE = 0.75 -- below the spawn point

local globals = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
	ColorSequence = roblox.ColorSequence,
	NumberSequence = roblox.NumberSequence,
	NumberRange = roblox.NumberRange,
	math = math,
	table = table,
	string = string,
	typeof = typeof,
	type = type,
	error = error,
	tostring = tostring,
	ipairs = ipairs,
	pairs = pairs,
}

local function loadModule(path: string, extra: { [string]: any }): any
	-- luau.load copies the environment's own keys, so merge rather than inherit.
	local env = table.clone(globals) :: { [string]: any }
	for key, value in extra do
		env[key] = value
	end
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

local MapKit = loadModule("src/server/Maps/MapKit.luau", {})

local function loadMap(path: string): any
	return loadModule(path, {
		script = { Parent = { MapKit = MapKit } },
		require = function(module: any)
			return module
		end,
	})
end

local function inside(part: any, point: any): boolean
	local localPoint = part.CFrame:PointToObjectSpace(point)
	local half = part.Size / 2
	return math.abs(localPoint.X) < half.X
		and math.abs(localPoint.Y) < half.Y
		and math.abs(localPoint.Z) < half.Z
end

local function solidParts(map: any): { any }
	local parts = {}
	for _, item in map:GetDescendants() do
		if item:IsA("BasePart") and item.CanCollide and item.Parent.Name ~= "Spawns" then
			table.insert(parts, item)
		end
	end
	return parts
end

local MAP_PATHS = {
	"src/server/Maps/VessenQuay.luau",
	"src/server/Maps/Saltworks.luau",
	"src/server/Maps/Heliostat.luau",
	"src/server/Maps/FrostlineYard.luau",
	"src/server/Maps/LanternRow.luau",
	"src/server/Maps/Dunemark.luau",
}

for _, path in MAP_PATHS do
	local mapModule = loadMap(path)
	T.describe(`Map {mapModule.displayName}`, function()
		local map = roblox.Instance.new("Model")
		local built, problem = pcall(mapModule.build, map)

		T.it("builds without errors", function()
			if not built then
				error(problem)
			end
		end)

		if not built then
			return
		end
		local spawnFolder = map:FindFirstChild("Spawns")
		local spawns = if spawnFolder then spawnFolder:GetChildren() else {}
		local solids = solidParts(map)

		T.it("has six spawn points per team", function()
			local counts: { [string]: number } = {}
			for _, point in spawns do
				local team = point:GetAttribute("Team") or "none"
				counts[team] = (counts[team] or 0) + 1
			end
			T.equal(counts.Alpha, 6)
			T.equal(counts.Bravo, 6)
		end)

		T.it("keeps every spawn clear of walls and props, standing on ground", function()
			for _, point in spawns do
				local position = point.CFrame.Position
				for _, height in BODY_SAMPLE_HEIGHTS do
					local sample = position + roblox.Vector3.new(0, height, 0)
					for _, part in solids do
						if inside(part, sample) then
							error(`spawn at {position} overlaps {part:GetFullName()} at height {height}`)
						end
					end
				end
				local onGround = false
				for _, part in solids do
					if inside(part, position - roblox.Vector3.new(0, GROUND_PROBE, 0)) then
						onGround = true
						break
					end
				end
				T.equal(onGround, true)
			end
		end)

		T.it("has three home-screen camera shots, none inside a solid part", function()
			local folder = map:FindFirstChild("MenuShots")
			local shots = if folder then folder:GetChildren() else {}
			T.equal(#shots, 3)
			for _, shot in shots do
				for _, part in solids do
					if inside(part, shot.CFrame.Position) then
						error(`{shot.Name} sits inside {part:GetFullName()}`)
					end
				end
			end
		end)

		T.it("keeps the part count modest", function()
			local count = 0
			for _, item in map:GetDescendants() do
				if item:IsA("BasePart") then
					count += 1
				end
			end
			T.equal(count < MAX_PARTS, true)
			print(`        {mapModule.displayName}: {count} parts`)
		end)
	end)
end

-- Heliostat's mirrors move, so spawns are checked against every pose they
-- pass through, and the rows must really block and open sightlines.
T.describe("Heliostat mirrors", function()
	local Heliostat = loadMap("src/server/Maps/Heliostat.luau")
	local map = roblox.Instance.new("Model")
	Heliostat.build(map)
	local mirrors = Heliostat.mirrors(map)
	local spawnPoints = (map:FindFirstChild("Spawns") :: any):GetChildren()

	T.it("has two groups of mirror rows", function()
		local groups: { [number]: number } = {}
		for _, mirror in mirrors do
			groups[mirror.group] = (groups[mirror.group] or 0) + 1
		end
		T.equal((groups[0] or 0) > 10, true)
		T.equal((groups[1] or 0) > 10, true)
	end)

	T.it("keeps every spawn outside the whole volume a mirror sweeps", function()
		local half = Heliostat.PANEL_SIZE / 2
		local reach = half.Magnitude -- a panel never leaves this sphere around its pivot
		for _, point in spawnPoints do
			for _, mirror in mirrors do
				local distance = (point.CFrame.Position - mirror.pivot).Magnitude
				if distance <= reach + 3 then
					error(`spawn at {point.CFrame.Position} is within a mirror's sweep`)
				end
			end
		end
	end)

	T.it("keeps spawns clear in every pose from standing to flat", function()
		for step = 0, 10 do
			Heliostat.setPose(map, step / 10)
			local solids = solidParts(map)
			for _, point in spawnPoints do
				for _, height in BODY_SAMPLE_HEIGHTS do
					local sample = point.CFrame.Position + roblox.Vector3.new(0, height, 0)
					for _, part in solids do
						if inside(part, sample) then
							error(`pose {step / 10}: spawn overlaps {part:GetFullName()}`)
						end
					end
				end
			end
		end
	end)

	-- Eye height 5: a standing panel covers it, a flat one sits above it.
	local function blocksEyeLine(mirror: any): boolean
		return inside(mirror.panel, mirror.pivot + roblox.Vector3.new(0, 5 - mirror.pivot.Y, 0))
	end

	T.it("closes one group's rows and opens the other's, then swaps", function()
		for _, tilt in { 0, 1 } do
			Heliostat.setPose(map, tilt)
			for _, mirror in mirrors do
				local standing = if mirror.group == 1 then tilt == 0 else tilt == 1
				T.equal(blocksEyeLine(mirror), standing)
			end
		end
	end)

	T.it("keeps flat panels above jump height so nobody stands on them", function()
		Heliostat.setPose(map, 1)
		for _, mirror in mirrors do
			if mirror.group == 1 then
				local panel = mirror.panel
				local lowest = math.huge
				for _, corner in { -1, 1 } do
					local point = panel.CFrame:PointToWorldSpace(
						roblox.Vector3.new(corner * panel.Size.X / 2, corner * panel.Size.Y / 2, 0)
					)
					lowest = math.min(lowest, point.Y)
				end
				T.equal(lowest > 6.5, true)
			end
		end
	end)
end)

return T.finish()
