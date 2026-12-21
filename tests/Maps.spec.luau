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

-- City maps (docs/CITY_MAPS_DESIGN.md) carry real street detail; 4,500 is
-- their budget, and still to be checked on a phone (KI-059).
local MAX_PARTS = 4500
local BODY_SAMPLE_HEIGHTS = { 1, 2.5, 4, 5.5 } -- above the spawn point, feet to head
local GROUND_PROBE = 0.75 -- below the spawn point

local globals = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	UDim2 = roblox.UDim2,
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
-- The same vetted props the game loads into ServerStorage (default.project.json).
MapKit.setPropSource(roblox.deserializeModel(fs.readFile("assets/Props.rbxm"))[1])

local function siblings(modules: { [string]: any }): { [string]: any }
	return {
		script = { Parent = modules },
		require = function(module: any)
			return module
		end,
	}
end
local CityKit = loadModule("src/server/Maps/CityKit.luau", siblings({ MapKit = MapKit }))
local CityProps =
	loadModule("src/server/Maps/CityProps.luau", siblings({ MapKit = MapKit, CityKit = CityKit }))
local CityRows = loadModule(
	"src/server/Maps/CityRows.luau",
	siblings({ MapKit = MapKit, CityKit = CityKit, CityProps = CityProps })
)

local function loadMap(path: string): any
	return loadModule(path, {
		script = {
			Parent = { MapKit = MapKit, CityKit = CityKit, CityProps = CityProps, CityRows = CityRows },
		},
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

-- The box around every part of a model, in world space.
local function bounds(model: any): (any, any)
	local lo = roblox.Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local half = item.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local corner = item.CFrame:PointToWorldSpace(
							roblox.Vector3.new(half.X * sx, half.Y * sy, half.Z * sz)
						)
						lo = roblox.Vector3.new(
							math.min(lo.X, corner.X),
							math.min(lo.Y, corner.Y),
							math.min(lo.Z, corner.Z)
						)
						hi = roblox.Vector3.new(
							math.max(hi.X, corner.X),
							math.max(hi.Y, corner.Y),
							math.max(hi.Z, corner.Z)
						)
					end
				end
			end
		end
	end
	return lo, hi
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
	"src/server/Maps/ShahiChowk.luau",
	"src/server/Maps/MorroAzul.luau",
	"src/server/Maps/KhanAlHareer.luau",
	"src/server/Maps/GirniLane.luau",
	"src/server/Maps/OldClockSquare.luau",
	"src/server/Maps/IronLoop.luau",
	"src/server/Maps/PaseoAzul.luau",
	"src/server/Maps/KitsuneAlley.luau",
	"src/server/Maps/BabAlNahas.luau",
	"src/server/Maps/RueDesEscaliers.luau",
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

		T.it("stands every prop on ground, clear of walls and other props", function()
			local owner: { [any]: any } = {}
			local props = {}
			for _, item in map:GetDescendants() do
				if item:IsA("Model") and item:GetAttribute("Prop") then
					table.insert(props, item)
					for _, part in item:GetDescendants() do
						if part:IsA("BasePart") then
							owner[part] = item
						end
					end
				end
			end
			for _, prop in props do
				local lo, hi = bounds(prop)
				local span = hi - lo
				local label = `{prop:GetAttribute("Prop")} at {math.floor((lo.X + hi.X) / 2)}, {math.floor(
					(lo.Z + hi.Z) / 2
				)}`
				for _, fx in { 0.2, 0.5, 0.8 } do
					for _, fz in { 0.2, 0.5, 0.8 } do
						for _, fy in { 0.35, 0.75 } do
							local sample = lo + span * roblox.Vector3.new(fx, fy, fz)
							for _, part in solids do
								if owner[part] ~= prop and inside(part, sample) then
									error(`{label} cuts into {part:GetFullName()}`)
								end
							end
						end
					end
				end
				local below = roblox.Vector3.new((lo.X + hi.X) / 2, lo.Y - GROUND_PROBE, (lo.Z + hi.Z) / 2)
				local grounded = false
				for _, part in solids do
					if not owner[part] and inside(part, below) then
						grounded = true
						break
					end
				end
				if not grounded then
					error(`{label} is not standing on ground`)
				end
			end
			print(`        {mapModule.displayName}: {#props} props`)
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

T.describe("Time of day", function()
	local TimeOfDay = loadMap("src/server/Maps/TimeOfDay.luau")
	local function channels(colour: any): { number }
		return { colour.R * 255, colour.G * 255, colour.B * 255 }
	end

	T.it("offers four times, each with a display name", function()
		T.equal(#TimeOfDay.TIMES, 4)
		for _, time in TimeOfDay.TIMES do
			T.equal(typeof(TimeOfDay.NAMES[time]), "string")
			T.equal(TimeOfDay.isTime(time), true)
		end
		T.equal(TimeOfDay.isTime("Noonish"), false)
	end)

	T.it("reads each map's own time from its clock", function()
		local natives: { [string]: string } = {}
		for _, path in MAP_PATHS do
			local map = loadMap(path)
			natives[map.id] = TimeOfDay.nativeOf(map.lighting)
		end
		T.equal(natives.KitsuneAlley, "Night")
		T.equal(natives.BabAlNahas, "Day")
		T.equal(natives.RueDesEscaliers, "Evening")
		T.equal(natives.PaseoAzul, "Morning")
	end)

	T.it("keeps a map's own lighting at its own time", function()
		for _, path in MAP_PATHS do
			local map = loadMap(path)
			T.equal(TimeOfDay.lighting(map.lighting, TimeOfDay.nativeOf(map.lighting)), map.lighting)
		end
	end)

	T.it("lights every map at every time, leaving the map's own table alone", function()
		for _, path in MAP_PATHS do
			local map = loadMap(path)
			local clock = map.lighting.clockTime
			for _, time in TimeOfDay.TIMES do
				local lit = TimeOfDay.lighting(map.lighting, time)
				T.equal(typeof(lit.clockTime), "number")
				T.equal(lit.atmosphereDensity, map.lighting.atmosphereDensity)
			end
			T.equal(map.lighting.clockTime, clock)
		end
	end)

	T.it("keeps night readable: ambient light and exposure above the floor", function()
		for _, path in MAP_PATHS do
			local map = loadMap(path)
			local lit = TimeOfDay.lighting(map.lighting, "Night")
			if lit ~= map.lighting then
				for _, value in channels(lit.ambient) do
					T.equal(value >= TimeOfDay.NIGHT_MIN_AMBIENT - 0.5, true)
				end
				for _, value in channels(lit.outdoorAmbient) do
					T.equal(value >= TimeOfDay.NIGHT_MIN_OUTDOOR - 0.5, true)
				end
				T.equal(lit.exposure >= TimeOfDay.NIGHT_MIN_EXPOSURE, true)
			end
		end
	end)

	T.it("turns lamps on at dusk and night only", function()
		T.equal(TimeOfDay.lampsOn("Morning"), false)
		T.equal(TimeOfDay.lampsOn("Day"), false)
		T.equal(TimeOfDay.lampsOn("Evening"), true)
		T.equal(TimeOfDay.lampsOn("Night"), true)
	end)
end)

return T.finish()
