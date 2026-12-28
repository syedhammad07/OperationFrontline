--!strict
-- Builds the grey-box maps outside Studio (Lune's Roblox instances) and
-- checks what can be checked without physics: they build, each team has six
-- spawn points inside the play area, every spawn stands on ground with room
-- for a body (no wall or prop overlapping it), and the part count stays modest.
-- Walkability, sightlines and balance still need a play test in Studio.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local GlassCast = require("../../src/shared/Combat/GlassCast")
local ObjectiveSpots = require("../../src/shared/Match/ObjectiveSpots")
local T = require("./TestKit")

-- City maps (docs/CITY_MAPS_DESIGN.md) carry real street detail; 6,000 is
-- their budget, and still to be checked on a phone (KI-059).
local MAX_PARTS = 6000
local BODY_SAMPLE_HEIGHTS = { 1, 2.5, 4, 5.5 } -- above the spawn point, feet to head
local GROUND_PROBE = 0.75 -- below the spawn point

local MapChecks = {}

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

-- A home-screen shot must not stare at a wall: most of the view stays open.
local SHOT_CLEAR_STUDS = 12
local SHOT_BLOCKED_MAX = 0.45
local SHOT_GLIDE_MIN = 4 -- studs from one end of its glide to the other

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
MapKit.setShapeSource(roblox.deserializeModel(fs.readFile("assets/MapShapes.rbxm"))[1])

local function siblings(modules: { [string]: any }): { [string]: any }
	return {
		script = { Parent = modules },
		require = function(module: any)
			return module
		end,
	}
end
local CityKit = loadModule("src/server/Maps/CityKit.luau", siblings({ MapKit = MapKit }))
local Vehicles = loadModule("src/server/Maps/Vehicles.luau", siblings({ MapKit = MapKit, CityKit = CityKit }))
local CityProps =
	loadModule("src/server/Maps/CityProps.luau", siblings({ MapKit = MapKit, CityKit = CityKit }))
local Interiors = loadModule("src/server/Maps/Interiors.luau", siblings({ CityKit = CityKit }))
local Houses = loadModule(
	"src/server/Maps/Houses.luau",
	siblings({ MapKit = MapKit, CityKit = CityKit, Interiors = Interiors })
)
local CityRows = loadModule(
	"src/server/Maps/CityRows.luau",
	siblings({ MapKit = MapKit, CityKit = CityKit, CityProps = CityProps, Houses = Houses })
)

-- For tests of a single house (Houses.spec).
MapChecks.Houses = Houses
MapChecks.Interiors = Interiors
MapChecks.MapKit = MapKit
MapChecks.Vehicles = Vehicles

local CityLandmarks = loadModule(
	"src/server/Maps/CityLandmarks.luau",
	siblings({ MapKit = MapKit, CityKit = CityKit, CityProps = CityProps })
)

local KillHouseKit =
	loadModule("src/server/Maps/KillHouseKit.luau", siblings({ MapKit = MapKit, CityKit = CityKit }))

local WalkGrid = loadModule("src/server/Maps/WalkGrid.luau", {})
local StreetFronts =
	loadModule("src/server/Maps/StreetFronts.luau", siblings({ CityKit = CityKit, WalkGrid = WalkGrid }))

local MenuGlide = loadModule("src/server/Maps/MenuGlide.luau", {})
local Finish = loadModule("src/server/Maps/Finish.luau", {})
local StreetDetail = loadModule(
	"src/server/Maps/StreetDetail.luau",
	siblings({ CityKit = CityKit, Finish = Finish, WalkGrid = WalkGrid })
)
local Breakables = loadModule("src/server/Maps/Breakables.luau", {
	game = {
		GetService = function()
			return { Shared = { Combat = { GlassCast = GlassCast } } }
		end,
	},
	require = function(module: any)
		return module
	end,
})
MapChecks.Finish = Finish
MapChecks.Breakables = Breakables

local ROUGH = {
	Concrete = true,
	Limestone = true,
	Sandstone = true,
	Marble = true,
	Slate = true,
	Cobblestone = true,
	DiamondPlate = true,
}
local WALL_BEHIND = 0.3 -- studs behind a pane
local MIN_WORN = 25 -- cracks, litter and the like
local MIN_BREAKABLES = 25 -- besides windows, on every map

local function loadMap(path: string): any
	return loadModule(path, {
		script = {
			Parent = {
				MapKit = MapKit,
				CityKit = CityKit,
				CityProps = CityProps,
				CityLandmarks = CityLandmarks,
				CityRows = CityRows,
				Houses = Houses,
				Vehicles = Vehicles,
				KillHouseKit = KillHouseKit,
			},
		},
		require = function(module: any)
			return module
		end,
	})
end

-- A part's geometry as plain numbers. Asking Lune for a part's CFrame is slow,
-- and these checks ask millions of times, so each part is read once.
type Shape = {
	x: number,
	y: number,
	z: number,
	hx: number,
	hy: number,
	hz: number,
	m: { number },
	reach: number,
}
local shapes: { [any]: Shape } = {}

local function shapeOf(part: any): Shape
	local known = shapes[part]
	if known then
		return known
	end
	local x, y, z, a, b, c, d, e, f, g, h, i = part.CFrame:GetComponents()
	local half = part.Size / 2
	local shape = {
		x = x,
		y = y,
		z = z,
		hx = half.X,
		hy = half.Y,
		hz = half.Z,
		m = { a, b, c, d, e, f, g, h, i },
		reach = half.Magnitude,
	}
	shapes[part] = shape
	return shape
end

-- A world offset turned into the part's own space.
local function turned(m: { number }, x: number, y: number, z: number): (number, number, number)
	return m[1] * x + m[4] * y + m[7] * z, m[2] * x + m[5] * y + m[8] * z, m[3] * x + m[6] * y + m[9] * z
end

local function holds(s: Shape, px: number, py: number, pz: number): boolean
	local dx, dy, dz = px - s.x, py - s.y, pz - s.z
	if math.abs(dx) > s.reach or math.abs(dy) > s.reach or math.abs(dz) > s.reach then
		return false
	end
	local x, y, z = turned(s.m, dx, dy, dz)
	return math.abs(x) < s.hx and math.abs(y) < s.hy and math.abs(z) < s.hz
end

local function inside(part: any, point: any): boolean
	return holds(shapeOf(part), point.X, point.Y, point.Z)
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

-- Whether the segment from `a` to `b` misses every solid part (slab test in
-- each part's own space; wedges count as their boxes).
local function clearLine(a: any, b: any, solids: { any }): boolean
	local ax, ay, az = a.X, a.Y, a.Z
	local wx, wy, wz = b.X - ax, b.Y - ay, b.Z - az
	for _, part in solids do
		local s = shapeOf(part)
		local px, py, pz = turned(s.m, ax - s.x, ay - s.y, az - s.z)
		local dx, dy, dz = turned(s.m, wx, wy, wz)
		local enter, leave = 0, 1
		local function slab(p: number, d: number, h: number)
			if math.abs(d) < 1e-6 then
				if math.abs(p) > h then
					leave = -1
				end
				return
			end
			local t0, t1 = (-h - p) / d, (h - p) / d
			enter = math.max(enter, math.min(t0, t1))
			leave = math.min(leave, math.max(t0, t1))
		end
		slab(px, dx, s.hx)
		slab(py, dy, s.hy)
		slab(pz, dz, s.hz)
		if enter <= leave then
			return false
		end
	end
	return true
end

-- Whether a point is inside an open house: one of its floors is overhead.
local function underRoof(point: any, solids: { any }): boolean
	for _, part in solids do
		if part.Name == "HouseFloor" or part.Name == "HouseRoof" then
			for up = 1, 9 do
				if inside(part, point + roblox.Vector3.new(0, up, 0)) then
					return true
				end
			end
		end
	end
	return false
end

-- Whether a pair of eyes is over an open house's roof.
local function onRoof(eye: any, solids: { any }): boolean
	for _, part in solids do
		if part.Name == "HouseRoof" and inside(part, eye - roblox.Vector3.new(0, 4.9, 0)) then
			return true
		end
	end
	return false
end

local MIN_ROOMS = 12
local CAMP_RANGE = 85 -- studs; from further off a window is no better than the street outside
local MIN_OPEN_SPAWNS = 20 -- twice a Free For All lobby
local MIN_TEAM_SPAWNS = 8 -- the six marked ones and what the survey adds
local MIN_ROOM = 0.5 -- of the ground around a zone or flag
local ZONE_TO_BASE = 35 -- studs; nobody appears inside a zone

MapChecks.PATHS = {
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
	"src/server/Maps/CanalDorato.luau",
	"src/server/Maps/JadeHarbour.luau",
	"src/server/Maps/KillHouse.luau",
}

MapChecks.loadMap = loadMap

-- Runs every check on the maps numbered `from` to `to` in PATHS. The spec
-- files split the list so that they can run side by side.
function MapChecks.run(from: number, to: number)
	for index = from, to do
		local path = MapChecks.PATHS[index]
		local mapModule = loadMap(path)
		T.describe(`Map {mapModule.displayName}`, function()
			local map = roblox.Instance.new("Model")
			local dressed, seconds, loose, worn = 0, 0, 0, 0
			local built, problem = pcall(function()
				mapModule.build(map)
				local started = os.clock()
				dressed = StreetFronts.dress(map)
				seconds = os.clock() - started
				worn = StreetDetail.dress(map)
				Finish.surface(map)
				loose = Breakables.mark(map)
				MenuGlide.measure(map)
			end)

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
						local x, y, z = sample.X, sample.Y, sample.Z
						for _, part in solids do
							if holds(shapeOf(part), x, y, z) then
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

			T.it("has open spawns all over for Free For All, each clear and on ground", function()
				local spots = WalkGrid.openSpots(map)
				print(`        {mapModule.displayName}: {#spots} open spawns`)
				if #spots < MIN_OPEN_SPAWNS then
					error(`only {#spots} open spawns`)
				end
				for _, spot in spots do
					for _, height in BODY_SAMPLE_HEIGHTS do
						for _, part in solids do
							if inside(part, spot + roblox.Vector3.new(0, height, 0)) then
								error(`open spawn at {spot} overlaps {part:GetFullName()}`)
							end
						end
					end
					local onGround = false
					for _, part in solids do
						onGround = onGround or inside(part, spot - roblox.Vector3.new(0.01, 0.05, 0.01)) -- decks are thin; off any seam
					end
					if not onGround then
						error(`open spawn at {spot} has nothing under it`)
					end
				end
			end)

			T.it("has fair places for the zones and flags, and more spawns on each side", function()
				local places = WalkGrid.survey(map, { "Alpha", "Bravo" })
				local byPosition: { [any]: any } = {}
				local more = { Alpha = 0, Bravo = 0 }
				for _, place in places do
					byPosition[place.position] = place
					local side = ObjectiveSpots.sideOf(place, "Alpha", "Bravo")
					if side then
						more[side] += 1
					end
				end
				for side, count in more do
					if count + 6 < MIN_TEAM_SPAWNS then
						error(`{side} has only {count + 6} spawns`)
					end
				end
				local spots = ObjectiveSpots.find(places, "Alpha", "Bravo")
				if not spots then
					error("no places for zones and flags")
				end
				local function look(position: any, label: string): number
					local place = byPosition[position]
					local a, b = place.steps.Alpha, place.steps.Bravo
					print(
						string.format(
							"        %s at %d,%d,%d: %d / %d steps, room %.2f",
							label,
							position.X,
							position.Y,
							position.Z,
							a,
							b,
							place.room
						)
					)
					if place.room < MIN_ROOM then
						error(`{label} is cramped: {place.room}`)
					end
					return a / (a + b)
				end
				local a = look(spots.zones[1], "zone A")
				local b = look(spots.zones[2], "zone B")
				local c = look(spots.zones[3], "zone C")
				local home = look(spots.flags.Alpha, "flag Alpha")
				local away = look(spots.flags.Bravo, "flag Bravo")
				T.equal(math.abs(b - 0.5) < 0.07, true)
				T.equal(math.abs(a + c - 1) < 0.07, true)
				T.equal(math.abs(home + away - 1) < 0.07, true)
				T.equal(a > 0.17 and a < 0.4, true)
				T.equal(home < 0.25, true)
				for _, zone in spots.zones do
					for _, point in spawns do
						if (point.CFrame.Position - zone).Magnitude < ZONE_TO_BASE then
							error(`a spawn is inside the zone at {zone}`)
						end
					end
				end
			end)

			T.it("hides every spawn from the other team's spawns", function()
				local EYE = roblox.Vector3.new(0, 4.5, 0)
				for _, a in spawns do
					for _, b in spawns do
						if a:GetAttribute("Team") == "Alpha" and b:GetAttribute("Team") == "Bravo" then
							local from, to = a.CFrame.Position + EYE, b.CFrame.Position + EYE
							if clearLine(from, to, solids) then
								error(`spawns at {from} and {to} see each other`)
							end
						end
					end
				end
			end)

			T.it("has open houses whose every room can be stood in", function()
				local folder = map:FindFirstChild("Rooms")
				local rooms = if folder then folder:GetChildren() else {}
				if #rooms < MIN_ROOMS then
					error(`only {#rooms} rooms`)
				end
				for _, mark in rooms do
					local spot = mark.Value
					for _, height in BODY_SAMPLE_HEIGHTS do
						for _, part in solids do
							if inside(part, spot + roblox.Vector3.new(0, height, 0)) then
								error(`room at {spot} is blocked by {part:GetFullName()}`)
							end
						end
					end
					local floor = false
					for _, part in solids do
						floor = floor or inside(part, spot - roblox.Vector3.new(0.01, 0.3, 0.01))
					end
					if not floor then
						error(`room at {spot} has no floor`)
					end
				end
			end)

			T.it("has no window or roof to shoot into a team's spawns from", function()
				local glass = map:FindFirstChild("Glass")
				local panes = if glass then glass:GetChildren() else {}
				local seen: { string } = {}
				local function look(eye: any, what: string)
					for _, point in spawns do
						local to = point.CFrame.Position + roblox.Vector3.new(0, 4.5, 0)
						if (to - eye).Magnitude < CAMP_RANGE and clearLine(eye, to, solids) then
							table.insert(seen, `{what} at {eye} sees the spawn at {to}`)
							return
						end
					end
				end
				for _, pane in panes do
					T.equal(pane.CanCollide, false)
					T.equal(pane:HasTag("Pane"), true)
					local thinX = pane.Size.X < pane.Size.Z
					for _, side in { -1, 1 } do
						for _, across in { -1.8, 1.8 } do
							local eye = pane.CFrame.Position
								+ (
									if thinX
										then roblox.Vector3.new(side * 2, 0, across)
										else roblox.Vector3.new(across, 0, side * 2)
								)
							if mapModule.enclosed or underRoof(eye, solids) then
								look(eye, "the window")
							end
						end
					end
				end
				for _, part in solids do
					if part.Name == "HouseParapet" then
						local top = part.CFrame.Position.Y + part.Size.Y / 2
						local long = part.Size.X > part.Size.Z
						local half = (if long then part.Size.X else part.Size.Z) / 2 - 2
						for _, along in { -half, 0, half } do
							for _, side in { -2, 2 } do
								local x = part.CFrame.Position.X + (if long then along else side)
								local z = part.CFrame.Position.Z + (if long then side else along)
								local eye = roblox.Vector3.new(x, top - 3.2 + 4.6, z)
								if part.Size.Y > 3 and onRoof(eye, solids) then
									look(eye, "the roof")
								end
							end
						end
					end
				end
				print(`        {mapModule.displayName}: {#panes} windows`)
				if #seen > 0 then
					error(`{#seen}: {table.concat(seen, "; ", 1, math.min(#seen, 6))}`)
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
					local label =
						`{prop:GetAttribute("Prop")} at {math.floor((lo.X + hi.X) / 2)}, {math.floor(
							(lo.Z + hi.Z) / 2
						)}`
					for _, fx in { 0.2, 0.5, 0.8 } do
						for _, fz in { 0.2, 0.5, 0.8 } do
							for _, fy in { 0.35, 0.75 } do
								local sample = lo + span * roblox.Vector3.new(fx, fy, fz)
								local x, y, z = sample.X, sample.Y, sample.Z
								for _, part in solids do
									if holds(shapeOf(part), x, y, z) and owner[part] ~= prop then
										error(`{label} cuts into {part:GetFullName()}`)
									end
								end
							end
						end
					end
					local below =
						roblox.Vector3.new((lo.X + hi.X) / 2, lo.Y - GROUND_PROBE, (lo.Z + hi.Z) / 2)
					local grounded = false
					for _, part in solids do
						if inside(part, below) and not owner[part] then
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

			T.it("has home-screen camera shots of the city, not of a wall", function()
				local poor: { string } = {}
				local visible = {}
				for _, item in map:GetDescendants() do
					if item:IsA("BasePart") and item.Transparency < 1 then
						table.insert(visible, item)
					end
				end
				local function check(shot: any, along: number)
					local frame = MenuGlide.at(shot.CFrame, along)
					local eye = frame.Position
					local blocked, rays = 0, 0
					for across = -3, 3 do
						for up = -1, 1 do
							local way =
								frame:VectorToWorldSpace(roblox.Vector3.new(across * 0.5, up * 0.6, -1))
							rays += 1
							if not clearLine(eye, eye + way.Unit * SHOT_CLEAR_STUDS, visible) then
								blocked += 1
							end
						end
					end
					if blocked / rays > SHOT_BLOCKED_MAX then
						table.insert(
							poor,
							`{shot.Name} at {along}: {blocked} of {rays} sight lines end close by`
						)
					end
				end
				for _, shot in map:FindFirstChild("MenuShots"):GetChildren() do
					local left, right = shot:GetAttribute("GlideLeft"), shot:GetAttribute("GlideRight")
					if left + right < SHOT_GLIDE_MIN then
						table.insert(poor, `{shot.Name} glides {left} left and {right} right only`)
					end
					check(shot, -left)
					check(shot, 0)
					check(shot, right)
				end
				if #poor > 0 then
					error(table.concat(poor, "; "))
				end
			end)

			T.it("has calm walls, and rough stone only underfoot", function()
				for _, item in map:GetDescendants() do
					if item:IsA("BasePart") and ROUGH[item.Material.Name] and not Finish.isGround(item) then
						error(`{item:GetFullName()} is still {item.Material.Name}`)
					end
				end
			end)

			T.it("has loose things to break, none of them cover, none left hanging", function()
				T.equal(loose >= MIN_BREAKABLES, true)
				local kinds: { [string]: number } = {}
				for _, item in map:GetDescendants() do
					local kind = item:GetAttribute(GlassCast.KIND)
					if kind and not item:HasTag(GlassCast.SOLID_TAG) then
						kinds[kind] = (kinds[kind] or 0) + 1
						T.equal(item.CanCollide, false)
						T.equal(item.CanQuery, true)
						local partnered = item.Name == "ChairBack" or item.Name == "PlantLeaves"
						if partnered and #GlassCast.together(item) ~= 2 then
							error(`{item:GetFullName()} breaks without its other half`)
						end
					end
				end
				local list = {}
				for kind, count in kinds do
					table.insert(list, `{count} {kind}`)
				end
				table.sort(list)
				print(`        {mapModule.displayName}: breakable {table.concat(list, ", ")}`)
			end)

			T.it("still hides the spawns, with nothing left in the air, when every crate is gone", function()
				local EYE = roblox.Vector3.new(0, 4.5, 0)
				local lasting, crates = {}, {}
				for _, part in solids do
					table.insert(if part:HasTag(GlassCast.SOLID_TAG) then crates else lasting, part)
				end
				for _, a in spawns do
					for _, b in spawns do
						if a:GetAttribute("Team") == "Alpha" and b:GetAttribute("Team") == "Bravo" then
							local from, to = a.CFrame.Position + EYE, b.CFrame.Position + EYE
							if clearLine(from, to, lasting) then
								error(`with the crates gone, spawns at {from} and {to} see each other`)
							end
						end
					end
				end
				local hanging = {}
				for _, crate in crates do
					local top = crate.CFrame.Position.Y + crate.Size.Y / 2
					for _, item in map:GetDescendants() do
						if not item:IsA("BasePart") or item == crate then
							continue
						end
						local set = item:GetAttribute(GlassCast.SET)
						if
							set
							and set == crate:GetAttribute(GlassCast.SET)
							and item.Parent == crate.Parent
						then
							continue
						end
						local bottom = item.CFrame.Position.Y - item.Size.Y / 2
						local at = crate.CFrame:PointToObjectSpace(item.CFrame.Position)
						if
							math.abs(bottom - top) < 0.12
							and math.abs(at.X) < crate.Size.X / 2
							and math.abs(at.Z) < crate.Size.Z / 2
							and item.Transparency < 1
						then
							table.insert(hanging, `{item.Name} on {crate.Name} at {crate.CFrame.Position}`)
						end
					end
				end
				print(`        {mapModule.displayName}: {#crates} crates and wardrobes that break`)
				if #hanging > 0 then
					error(table.concat(hanging, "; ", 1, math.min(#hanging, 4)))
				end
			end)

			T.it("hangs every window on a wall", function()
				local tall = {}
				for _, part in solids do
					if part.Size.Y > 3 then
						table.insert(tall, part)
					end
				end
				for _, pane in map:GetDescendants() do
					if not pane:IsA("BasePart") or (pane.Name ~= "Window" and pane.Name ~= "FrontWindow") then
						continue
					end
					for _, side in { -0.4, 0.4 } do
						local behind = pane.CFrame * roblox.CFrame.new(side * pane.Size.X, 0, WALL_BEHIND)
						local held = false
						for _, part in tall do
							held = held or inside(part, behind.Position)
						end
						if not held then
							error(`{pane:GetFullName()} at {pane.CFrame.Position} has no wall behind it`)
						end
					end
				end
			end)

			T.it("has worn streets", function()
				T.equal(worn >= MIN_WORN, true)
				for _, item in (map:FindFirstChild("StreetDetail") :: any):GetChildren() do
					T.equal(item.CanCollide or item.CanQuery, false)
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
				print(
					`        {mapModule.displayName}: {count} parts, {dressed} on plain walls, {worn} on the streets ({math.round(
						seconds * 1000
					)} ms)`
				)
			end)
		end)
	end
end

return MapChecks
