--!strict
-- Morning, midday, dusk and night for any map (docs/M7_LOOK_DESIGN.md).
-- Each map's own lighting is kept for its own time (from its clockTime); the
-- other times swap in a preset for the sun, sky, ambient light, exposure and
-- grade tint, blended with the map's air colour so it keeps its character
-- (atmosphere density, haze, clouds and weather are the map's own). Night and
-- dusk have a floor on light, even over a map's own, so enemies stay readable. Lamps and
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
		clockTime = 17.5,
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

-- How dark each time may get, whoever tuned the lighting: a floor on each
-- colour channel of the ambient light (0..255) and on exposure, and a cap on
-- contrast, which crushes shadows to black (B-15: enemies vanished in them).
export type Floor = {
	ambient: number,
	outdoor: number,
	exposure: number,
	contrast: number,
	latest: number?, -- the sun stays up at dusk: after 18:00 nothing lights the ground
}
TimeOfDay.FLOORS = table.freeze({
	Morning = table.freeze({ ambient = 112, outdoor = 165, exposure = 0.1, contrast = 0.07 }),
	Day = table.freeze({ ambient = 118, outdoor = 178, exposure = 0, contrast = 0.06 }),
	Evening = table.freeze({ ambient = 115, outdoor = 140, exposure = 0.35, contrast = 0.08, latest = 17.5 }),
	Night = table.freeze({ ambient = 125, outdoor = 145, exposure = 0.65, contrast = 0.05 }),
}) :: { [string]: Floor }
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

local function readable(lighting: MapKit.Lighting, time: Time): MapKit.Lighting
	local floor = TimeOfDay.FLOORS[time]
	if not floor then
		return lighting
	end
	local out = table.clone(lighting) :: any
	out.ambient = atLeast(lighting.ambient or Color3.new(), floor.ambient)
	out.outdoorAmbient = atLeast(lighting.outdoorAmbient, floor.outdoor)
	out.exposure = math.max(lighting.exposure or 0, floor.exposure) - (lighting.glare or 0)
	if floor.latest then
		out.clockTime = math.min(lighting.clockTime, floor.latest)
	end
	local grade = lighting.grade
	if grade then
		local softer = table.clone(grade) :: any
		softer.contrast = math.min(grade.contrast, floor.contrast)
		out.grade = softer
	end
	return out
end

-- The lighting for `map` at `time`: the map's own at its native time, else a
-- new table; dusk and night never darker than their floor.
function TimeOfDay.lighting(map: MapKit.Lighting, time: Time): MapKit.Lighting
	if map.indoors then
		return readable(map, TimeOfDay.nativeOf(map))
	end
	if time == TimeOfDay.nativeOf(map) then
		return readable(map, time)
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
		out.bloom = map.bloom or { intensity = 0.7, size = 24, threshold = 1.1 }
	end
	return readable(out :: MapKit.Lighting, time)
end

return TimeOfDay
