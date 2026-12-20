--!strict
-- Loads one map at a time into Workspace.Map. Each map module builds its
-- geometry plus a "Spawns" folder of invisible parts tagged with a Team
-- attribute ("Alpha", "Bravo", or none for free-for-all). The match service
-- asks for the vote choices and loads the winner between matches.
-- A map with moving parts also registers a runner in RUNNERS, started after
-- it loads and expected to stop once the map is removed (Heliostat's mirrors).

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Dunemark = require(script.Parent.Dunemark)
local FrostlineYard = require(script.Parent.FrostlineYard)
local Heliostat = require(script.Parent.Heliostat)
local LanternRow = require(script.Parent.LanternRow)
local MapKit = require(script.Parent.MapKit)
local Saltworks = require(script.Parent.Saltworks)
local VessenQuay = require(script.Parent.VessenQuay)

local MapService = {}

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

local MAPS: { MapModule } = { VessenQuay, Saltworks, Heliostat, FrostlineYard, LanternRow, Dunemark }
-- Maps with moving parts: started after the map loads, stop once it is removed.
local RUNNERS: { [string]: (map: Model) -> () } = { [Heliostat.id] = Heliostat.run }
local byId: { [string]: MapModule } = {}
for _, map in MAPS do
	byId[map.id] = map
end

local currentId: string? = nil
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

-- Replaces the current map. Returns false (keeping the old map) if building fails.
function MapService.load(id: string): boolean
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
	applyLighting(map.lighting)
	currentId = id
	spawnCache = readSpawns(model)
	local run = RUNNERS[id]
	if run then
		task.spawn(function()
			local ran, problem = pcall(run, model)
			if not ran then
				warn(`[MapService] {id} stopped its moving parts: {problem}`)
			end
		end)
	end
	return true
end

function MapService.spawns(): { SpawnPoint }
	return spawnCache
end

return MapService
