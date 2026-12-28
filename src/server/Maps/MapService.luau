--!strict
-- Loads one map at a time into Workspace.Map. Each map module builds its
-- geometry plus a "Spawns" folder of invisible parts tagged with a Team
-- attribute ("Alpha", "Bravo", or none for free-for-all). The match service
-- asks for the vote choices and loads the winner between matches.
-- M7: every map can be played in the morning, at midday, at dusk or at night
-- (TimeOfDay); lights tagged PropLight, and parts tagged LampGlow, are on only
-- at dusk and at night. City maps (CityKit) add lit windows (WindowGlow, with
-- DayColor and NightColor) and sign GUIs (SignGlow) to the same switch.
-- Swapping maps moves the parts in small batches, a few per frame: putting
-- four thousand parts in at once froze players' screens for a sixth of a
-- second. load() therefore yields; nobody may spawn while isLoading().

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ObjectiveSpots = require(ReplicatedStorage.Shared.Match.ObjectiveSpots)
local TeamScores = require(ReplicatedStorage.Shared.Match.Modes.TeamScores)

local BabAlNahas = require(script.Parent.BabAlNahas)
local CanalDorato = require(script.Parent.CanalDorato)
local GirniLane = require(script.Parent.GirniLane)
local IronLoop = require(script.Parent.IronLoop)
local JadeHarbour = require(script.Parent.JadeHarbour)
local KhanAlHareer = require(script.Parent.KhanAlHareer)
local KillHouse = require(script.Parent.KillHouse)
local KitsuneAlley = require(script.Parent.KitsuneAlley)
local MapDoors = require(script.Parent.MapDoors)
local MapKit = require(script.Parent.MapKit)
local MorroAzul = require(script.Parent.MorroAzul)
local OldClockSquare = require(script.Parent.OldClockSquare)
local PaseoAzul = require(script.Parent.PaseoAzul)
local RueDesEscaliers = require(script.Parent.RueDesEscaliers)
local ShahiChowk = require(script.Parent.ShahiChowk)
local Breakables = require(script.Parent.Breakables)
local Finish = require(script.Parent.Finish)
local MenuGlide = require(script.Parent.MenuGlide)
local StreetDetail = require(script.Parent.StreetDetail)
local StreetFronts = require(script.Parent.StreetFronts)
local TimeOfDay = require(script.Parent.TimeOfDay)
local Houses = require(script.Parent.Houses)
local WalkGrid = require(script.Parent.WalkGrid)

local MapService = {}

MapKit.setPropSource(ServerStorage:FindFirstChild("Props"))
MapKit.setShapeSource(ServerStorage:FindFirstChild("MapShapes"))

export type MapModule = {
	read id: string,
	read displayName: string,
	read build: (map: Model) -> (),
	read lighting: MapKit.Lighting,
}

export type SpawnPoint = {
	read cframe: CFrame,
	read team: string?,
}

local MAP_NAME = "Map"
local SPAWNS_FOLDER = "Spawns"

local MAPS: { MapModule } = {
	ShahiChowk,
	MorroAzul,
	KhanAlHareer,
	GirniLane,
	OldClockSquare,
	IronLoop,
	PaseoAzul,
	KitsuneAlley,
	BabAlNahas,
	RueDesEscaliers,
	CanalDorato,
	JadeHarbour,
	KillHouse,
}
local byId: { [string]: MapModule } = {}
for _, map in MAPS do
	byId[map.id] = map
end

local BATCH_INSTANCES = 250 -- parts moved in or out per frame during a swap

local currentId: string? = nil
local loading = false
local currentTime: TimeOfDay.Time? = nil
local spawnCache: { SpawnPoint } = {}
local openCache: { SpawnPoint } = {}
local roomCache: { Vector3 } = {}
local objectiveCache: ObjectiveSpots.Spots? = nil
local loadListeners: { () -> () } = {}
local WORK_SLICE = 0.006 -- seconds of map work per frame while a match is on screen
local FEWEST_OPEN_SPAWNS = 12 -- with fewer, the team spawns are used as well

-- Called after every map change, once the new map stands.
function MapService.onLoaded(listener: () -> ())
	table.insert(loadListeners, listener)
end

function MapService.ids(): { string }
	local ids = {}
	for _, map in MAPS do
		table.insert(ids, map.id)
	end
	return ids
end

function MapService.displayName(id: string): string
	local map = byId[id]
	return if map then map.displayName else id
end

function MapService.current(): string?
	return currentId
end

function MapService.currentTime(): TimeOfDay.Time?
	return currentTime
end

-- The time a map looks its own best in (the one its lighting was tuned for).
-- Whether a map lies under a roof, where the hour outside changes nothing.
function MapService.indoors(id: string): boolean
	local map = byId[id]
	return map ~= nil and map.lighting.indoors == true
end

function MapService.nativeTime(id: string): TimeOfDay.Time
	local map = byId[id]
	return if map then TimeOfDay.nativeOf(map.lighting) else "Day"
end

local GLOW_ON = Enum.Material.Neon
local GLOW_OFF = Enum.Material.Glass
local SIGN_BRIGHTNESS = 1.4 -- a lit sign at night

local function setLamps(model: Instance, on: boolean)
	for _, descendant in model:GetDescendants() do
		if descendant:GetAttribute("PropLight") == true and descendant:IsA("Light") then
			descendant.Enabled = on
		elseif descendant:GetAttribute("LampGlow") == true and descendant:IsA("BasePart") then
			descendant.Material = if on then GLOW_ON else GLOW_OFF
		elseif descendant:GetAttribute("WindowGlow") == true and descendant:IsA("BasePart") then
			local color = descendant:GetAttribute(if on then "NightColor" else "DayColor")
			descendant.Material = if on then GLOW_ON else GLOW_OFF
			if typeof(color) == "Color3" then
				descendant.Color = color
			end
		elseif descendant:GetAttribute("SignGlow") == true and descendant:IsA("SurfaceGui") then
			descendant.LightInfluence = if on then 0 else 1
			descendant.Brightness = if on then SIGN_BRIGHTNESS else 1
		end
	end
end

local function readSpawns(model: Model): { SpawnPoint }
	local points: { SpawnPoint } = {}
	local folder = model:FindFirstChild(SPAWNS_FOLDER)
	if not folder then
		warn(`[MapService] map {model.Name} has no {SPAWNS_FOLDER} folder`)
		return points
	end
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then
			local team = part:GetAttribute("Team")
			table.insert(
				points,
				{ cframe = part.CFrame, team = if typeof(team) == "string" then team else nil }
			)
		end
	end
	return points
end

-- The middle of every room, roof terrace, cellar and tunnel of the open houses.
local function readRooms(model: Model): { Vector3 }
	local spots: { Vector3 } = {}
	local folder = model:FindFirstChild(Houses.ROOMS_FOLDER)
	if folder then
		for _, mark in folder:GetChildren() do
			if mark:IsA("Vector3Value") then
				table.insert(spots, mark.Value)
			end
		end
		folder:Destroy()
	end
	return spots
end

-- A place to spawn at, facing the middle of the map.
local function spawnAt(spot: Vector3, team: string?): SpawnPoint
	local middle = Vector3.new(0, spot.Y, 0)
	local facing = if (middle - spot).Magnitude > 1 then CFrame.lookAt(spot, middle) else CFrame.new(spot)
	return { cframe = facing, team = team }
end

-- Spawns all over the map for modes without teams.
local function openSpawnsFrom(places: { WalkGrid.Place }, teamSpawns: { SpawnPoint }): { SpawnPoint }
	local points: { SpawnPoint } = {}
	for _, place in places do
		table.insert(points, spawnAt(place.position, nil))
	end
	if #points < FEWEST_OPEN_SPAWNS then
		for _, point in teamSpawns do
			table.insert(points, { cframe = point.cframe, team = nil })
		end
	end
	return points
end

-- Each team's marked spawns, plus the open ground well on its own side.
local function widerTeamSpawns(places: { WalkGrid.Place }, teamSpawns: { SpawnPoint }): { SpawnPoint }
	local points = table.clone(teamSpawns)
	local first, second = TeamScores.TEAMS[1], TeamScores.TEAMS[2]
	for _, place in places do
		local side = ObjectiveSpots.sideOf(place, first, second)
		if side then
			table.insert(points, spawnAt(place.position, side))
		end
	end
	return points
end

-- Paint and plaster should look like paint and plaster, not neon.
local MAX_SATURATION = 0.08

local function applyLighting(settings: MapKit.Lighting)
	Lighting.ClockTime = settings.clockTime
	Lighting.Brightness = settings.brightness
	Lighting.OutdoorAmbient = settings.outdoorAmbient
	Lighting.ColorShift_Top = settings.colorShiftTop
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end
	local air = atmosphere :: Atmosphere
	air.Density = settings.atmosphereDensity
	air.Haze = settings.atmosphereHaze
	air.Color = settings.atmosphereColor
	air.Decay = settings.atmosphereDecay
	Lighting.Ambient = settings.ambient or Color3.fromRGB(70, 70, 70)
	Lighting.ExposureCompensation = settings.exposure or 0
	-- Post effects (M6): each map sets its own; one it lacks is removed, so
	-- nothing carries over from the previous map.
	local function effect(className: string, name: string, wanted: boolean): Instance?
		local existing = Lighting:FindFirstChild(name)
		if not wanted then
			if existing then
				existing:Destroy()
			end
			return nil
		end
		if existing and existing.ClassName == className then
			return existing
		end
		if existing then
			existing:Destroy()
		end
		local created = Instance.new(className)
		created.Name = name
		created.Parent = Lighting
		return created
	end
	local grade = effect("ColorCorrectionEffect", "OF_Grade", settings.grade ~= nil) :: ColorCorrectionEffect?
	if grade and settings.grade then
		grade.Brightness = settings.grade.brightness
		grade.Contrast = settings.grade.contrast
		grade.Saturation = math.min(settings.grade.saturation, MAX_SATURATION)
		grade.TintColor = settings.grade.tint
	end
	local bloom = effect("BloomEffect", "OF_Bloom", settings.bloom ~= nil) :: BloomEffect?
	if bloom and settings.bloom then
		bloom.Intensity = settings.bloom.intensity
		bloom.Size = settings.bloom.size
		bloom.Threshold = settings.bloom.threshold
	end
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		local wanted = settings.clouds or { cover = 0.45, density = 0.4, color = Color3.new(1, 1, 1) }
		local sky = clouds :: Clouds
		sky.Cover = wanted.cover
		sky.Density = wanted.density
		sky.Color = wanted.color
		sky.Parent = terrain
	end
	local rays = effect("SunRaysEffect", "OF_SunRays", settings.sunRays ~= nil) :: SunRaysEffect?
	if rays and settings.sunRays then
		rays.Intensity = settings.sunRays.intensity
		rays.Spread = settings.sunRays.spread
	end
end

local function light(map: MapModule, model: Instance, time: TimeOfDay.Time)
	applyLighting(TimeOfDay.lighting(map.lighting, time))
	model:SetAttribute("TimeOfDay", time)
	currentTime = time
end

-- Hands every child to `move`, waiting a frame after each batch.
local function inBatches(children: { Instance }, move: (Instance) -> ())
	local moved = 0
	for _, child in children do
		moved += 1 + #child:GetDescendants()
		move(child)
		if moved >= BATCH_INSTANCES then
			moved = 0
			task.wait()
		end
	end
end

-- Takes the old map out and puts the new one in, a batch per frame.
local function swap(old: Instance?, model: Model)
	if not old then
		model.Parent = Workspace -- the first map: nobody is watching yet
		return
	end
	inBatches(old:GetChildren(), function(child)
		child:Destroy()
	end)
	old:Destroy()
	local children = model:GetChildren()
	for _, child in children do
		child.Parent = nil
	end
	model.Parent = Workspace
	inBatches(children, function(child)
		child.Parent = model
	end)
end

-- Changes the time of day on the loaded map, without rebuilding it.
function MapService.relight(time: TimeOfDay.Time): boolean
	local map = if currentId then byId[currentId] else nil
	local model = Workspace:FindFirstChild(MAP_NAME)
	if not map or not model then
		return false
	end
	setLamps(model, TimeOfDay.lampsOn(time))
	light(map, model, time)
	return true
end

-- Lets a frame through whenever the work so far has filled its share of one.
local function breather(): () -> ()
	local since = os.clock()
	return function()
		if os.clock() - since >= WORK_SLICE then
			task.wait()
			since = os.clock()
		end
	end
end

-- Replaces the current map, at `time` (default: the map's own time).
-- Returns false (keeping the old map) if building fails. Yields while the
-- parts move over, unless it is the server's first map.
function MapService.load(id: string, time: TimeOfDay.Time?): boolean
	local map = byId[id]
	if not map then
		warn(`[MapService] unknown map {id}`)
		return false
	end
	-- Nobody can spawn from here on. With a map already up people are watching,
	-- so the work on the next one is spread over frames.
	loading = true
	local breathe = if Workspace:FindFirstChild(MAP_NAME) then breather() else nil
	local model = Instance.new("Model")
	model.Name = MAP_NAME
	local ok, message = pcall(function()
		map.build(model)
		if breathe then
			breathe()
		end
		StreetFronts.dress(model, breathe) -- the walls the map leaves plain
		StreetDetail.dress(model, breathe) -- wear, litter and drains on the streets
		Finish.surface(model, breathe)
		Breakables.mark(model, breathe)
		MenuGlide.measure(model)
	end)
	if not ok then
		loading = false
		warn(`[MapService] building {id} failed: {message}`)
		model:Destroy()
		return false
	end
	local wanted = time or TimeOfDay.nativeOf(map.lighting)
	model:SetAttribute("MapId", id)
	model:SetAttribute("DisplayName", map.displayName)
	setLamps(model, TimeOfDay.lampsOn(wanted)) -- before players receive the parts
	local teamSpawns = readSpawns(model)
	roomCache = readRooms(model)
	local places = WalkGrid.survey(model, TeamScores.TEAMS, breathe)
	openCache = openSpawnsFrom(places, teamSpawns)
	spawnCache = widerTeamSpawns(places, teamSpawns)
	objectiveCache = ObjectiveSpots.find(places, TeamScores.TEAMS[1], TeamScores.TEAMS[2])
	MapDoors.hang(model) -- after the survey, which wants the doorways open
	currentId = id
	light(map, model, wanted)
	local swapped, problem = pcall(swap, Workspace:FindFirstChild(MAP_NAME), model)
	loading = false
	if not swapped then
		warn(`[MapService] swapping in {id} failed: {problem}`)
		model.Parent = Workspace
	end
	for _, listener in loadListeners do
		task.spawn(listener)
	end
	return true
end

-- True while a map swap is under way (no floor to stand on yet).
function MapService.isLoading(): boolean
	return loading
end

function MapService.spawns(): { SpawnPoint }
	return spawnCache
end

-- Where the zones and flags stand on this map.
function MapService.objectives(): ObjectiveSpots.Spots?
	return objectiveCache
end

-- Places indoors, for bots to visit.
function MapService.rooms(): { Vector3 }
	return roomCache
end

-- For Free For All: ten soldiers sharing two team bases met at every spawn.
function MapService.openSpawns(): { SpawnPoint }
	return openCache
end

return MapService
