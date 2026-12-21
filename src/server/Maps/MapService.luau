--!strict
-- Loads one map at a time into Workspace.Map. Each map module builds its
-- geometry plus a "Spawns" folder of invisible parts tagged with a Team
-- attribute ("Alpha", "Bravo", or none for free-for-all). The match service
-- asks for the vote choices and loads the winner between matches.
-- M7: every map can be played in the morning, at midday, at dusk or at night
-- (TimeOfDay); lights tagged PropLight, and parts tagged LampGlow, are on only
-- at dusk and at night. City maps (CityKit) add lit windows (WindowGlow, with
-- DayColor and NightColor) and sign GUIs (SignGlow) to the same switch.

local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local BabAlNahas = require(script.Parent.BabAlNahas)
local GirniLane = require(script.Parent.GirniLane)
local IronLoop = require(script.Parent.IronLoop)
local KhanAlHareer = require(script.Parent.KhanAlHareer)
local KitsuneAlley = require(script.Parent.KitsuneAlley)
local MapKit = require(script.Parent.MapKit)
local MorroAzul = require(script.Parent.MorroAzul)
local OldClockSquare = require(script.Parent.OldClockSquare)
local PaseoAzul = require(script.Parent.PaseoAzul)
local RueDesEscaliers = require(script.Parent.RueDesEscaliers)
local ShahiChowk = require(script.Parent.ShahiChowk)
local TimeOfDay = require(script.Parent.TimeOfDay)

local MapService = {}

MapKit.setPropSource(ServerStorage:FindFirstChild("Props"))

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
}
local byId: { [string]: MapModule } = {}
for _, map in MAPS do
	byId[map.id] = map
end

local currentId: string? = nil
local currentTime: TimeOfDay.Time? = nil
local spawnCache: { SpawnPoint } = {}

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
		grade.Saturation = settings.grade.saturation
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
	setLamps(model, TimeOfDay.lampsOn(time))
	model:SetAttribute("TimeOfDay", time)
	currentTime = time
end

-- Changes the time of day on the loaded map, without rebuilding it.
function MapService.relight(time: TimeOfDay.Time): boolean
	local map = if currentId then byId[currentId] else nil
	local model = Workspace:FindFirstChild(MAP_NAME)
	if not map or not model then
		return false
	end
	light(map, model, time)
	return true
end

-- Replaces the current map, at `time` (default: the map's own time).
-- Returns false (keeping the old map) if building fails.
function MapService.load(id: string, time: TimeOfDay.Time?): boolean
	local map = byId[id]
	if not map then
		warn(`[MapService] unknown map {id}`)
		return false
	end
	local model = Instance.new("Model")
	model.Name = MAP_NAME
	local ok, message = pcall(map.build, model)
	if not ok then
		warn(`[MapService] building {id} failed: {message}`)
		model:Destroy()
		return false
	end
	local old = Workspace:FindFirstChild(MAP_NAME)
	if old then
		old:Destroy()
	end
	model:SetAttribute("MapId", id)
	model:SetAttribute("DisplayName", map.displayName)
	model.Parent = Workspace
	currentId = id
	light(map, model, time or TimeOfDay.nativeOf(map.lighting))
	spawnCache = readSpawns(model)
	return true
end

function MapService.spawns(): { SpawnPoint }
	return spawnCache
end

return MapService
