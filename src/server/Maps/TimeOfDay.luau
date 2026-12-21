--!strict
-- Morning, midday, dusk and night for any map (docs/M7_LOOK_DESIGN.md).
-- Each map's own lighting is kept for its own time (from its clockTime); the
-- other times swap in a preset for the sun, sky, ambient light, exposure and
-- grade tint, blended with the map's air colour so it keeps its character
-- (atmosphere density, haze, clouds and weather are the map's own). Night has
-- a floor on ambient light and exposure so enemies stay readable. Lamps and
-- prop lights are on at dusk and at night.

local MapKit = require(script.Parent.MapKit)

local TimeOfDay = {}

export type Time = "Morning" | "Day" | "Evening" | "Night"

TimeOfDay.TIMES = table.freeze({ "Morning", "Day", "Evening", "Night" }) :: { Time }
TimeOfDay.NAMES =
	table.freeze({ Morning = "Morning", Day = "Midday", Evening = "Dusk", Night = "Night" }) :: {
		[string]: string,
	}

type Preset = {
	clockTime: number,
	brightness: number,
	outdoorAmbient: Color3,
	colorShiftTop: Color3,
	ambient: Color3,
	exposure: number,
	tint: Color3,
	air: Color3,
	decay: Color3,
	sunRays: { intensity: number, spread: number }?,
}

local PRESETS: { [Time]: Preset } = {
	Morning = {
		clockTime = 7.2,
		brightness = 2.2,
		outdoorAmbient = Color3.fromRGB(150, 140, 135),
		colorShiftTop = Color3.fromRGB(255, 205, 165),
		ambient = Color3.fromRGB(95, 90, 95),
		exposure = 0.1,
		tint = Color3.fromRGB(255, 242, 232),
		air = Color3.fromRGB(225, 205, 195),
		decay = Color3.fromRGB(140, 120, 115),
		sunRays = { intensity = 0.1, spread = 0.7 },
	},
	Day = {
		clockTime = 13,
		brightness = 3,
		outdoorAmbient = Color3.fromRGB(150, 150, 150),
		colorShiftTop = Color3.fromRGB(255, 245, 230),
		ambient = Color3.fromRGB(100, 100, 100),
		exposure = 0,
		tint = Color3.fromRGB(255, 255, 255),
		air = Color3.fromRGB(200, 210, 225),
		decay = Color3.fromRGB(110, 120, 140),
		sunRays = nil,
	},
	Evening = {
		clockTime = 18.1,
		brightness = 1.6,
		outdoorAmbient = Color3.fromRGB(140, 112, 100),
		colorShiftTop = Color3.fromRGB(255, 150, 90),
		ambient = Color3.fromRGB(90, 78, 80),
		exposure = 0.2,
		tint = Color3.fromRGB(255, 226, 205),
		air = Color3.fromRGB(230, 170, 140),
		decay = Color3.fromRGB(120, 80, 90),
		sunRays = { intensity = 0.12, spread = 0.8 },
	},
	Night = {
		clockTime = 22,
		brightness = 0.6,
		outdoorAmbient = Color3.fromRGB(85, 90, 120),
		colorShiftTop = Color3.fromRGB(120, 130, 190),
		ambient = Color3.fromRGB(72, 72, 92),
		exposure = 0.5,
		tint = Color3.fromRGB(225, 232, 255),
		air = Color3.fromRGB(60, 65, 100),
		decay = Color3.fromRGB(35, 35, 60),
		sunRays = nil,
	},
}

-- The floor at night, on each colour channel (0..255) and on exposure.
TimeOfDay.NIGHT_MIN_AMBIENT = 60
TimeOfDay.NIGHT_MIN_OUTDOOR = 80
TimeOfDay.NIGHT_MIN_EXPOSURE = 0.4
local AIR_BLEND = 0.6 -- how far a map's air colour moves toward the preset's

function TimeOfDay.isTime(value: unknown): boolean
	return typeof(value) == "string" and PRESETS[value :: Time] ~= nil
end

-- The time a map's own lighting was tuned for.
function TimeOfDay.nativeOf(lighting: MapKit.Lighting): Time
	local hour = lighting.clockTime
	if hour >= 5 and hour < 10 then
		return "Morning"
	elseif hour >= 10 and hour < 16.5 then
		return "Day"
	elseif hour >= 16.5 and hour < 19.5 then
		return "Evening"
	end
	return "Night"
end

function TimeOfDay.lampsOn(time: Time): boolean
	return time == "Evening" or time == "Night"
end

local function atLeast(colour: Color3, floor: number): Color3
	local f = floor / 255
	return Color3.new(math.max(colour.R, f), math.max(colour.G, f), math.max(colour.B, f))
end

-- The lighting for `map` at `time`: the map's own at its native time, else a new table.
function TimeOfDay.lighting(map: MapKit.Lighting, time: Time): MapKit.Lighting
	if time == TimeOfDay.nativeOf(map) then
		return map
	end
	local preset = PRESETS[time]
	local out = table.clone(map) :: any
	out.clockTime = preset.clockTime
	out.brightness = preset.brightness
	out.outdoorAmbient = preset.outdoorAmbient
	out.colorShiftTop = preset.colorShiftTop
	out.ambient = preset.ambient
	out.exposure = preset.exposure
	out.atmosphereColor = map.atmosphereColor:Lerp(preset.air, AIR_BLEND)
	out.atmosphereDecay = map.atmosphereDecay:Lerp(preset.decay, AIR_BLEND)
	out.sunRays = preset.sunRays
	local grade = map.grade
	out.grade = {
		brightness = if grade then grade.brightness else 0,
		contrast = if grade then grade.contrast else 0.08,
		saturation = if grade then grade.saturation else 0.05,
		tint = preset.tint,
	}
	if time == "Night" then
		out.ambient = atLeast(out.ambient, TimeOfDay.NIGHT_MIN_AMBIENT)
		out.outdoorAmbient = atLeast(out.outdoorAmbient, TimeOfDay.NIGHT_MIN_OUTDOOR)
		out.exposure = math.max(out.exposure, TimeOfDay.NIGHT_MIN_EXPOSURE)
		out.bloom = map.bloom or { intensity = 0.7, size = 24, threshold = 1.1 }
	end
	return out :: MapKit.Lighting
end

return TimeOfDay
