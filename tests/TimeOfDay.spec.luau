--!strict
-- The four times of day on every map: readable, and lamps only when dark.

local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

local MAP_PATHS = MapChecks.PATHS
local loadMap = MapChecks.loadMap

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
		T.equal(natives.CanalDorato, "Evening")
		T.equal(natives.JadeHarbour, "Night")
	end)

	T.it("keeps a map's own lighting at its own time, by day", function()
		for _, path in MAP_PATHS do
			local map = loadMap(path)
			local native = TimeOfDay.nativeOf(map.lighting)
			local lit = TimeOfDay.lighting(map.lighting, native)
			T.equal(TimeOfDay.nativeOf(lit), native)
			T.equal(lit.atmosphereColor, map.lighting.atmosphereColor)
			if not TimeOfDay.FLOORS[native] then
				T.equal(lit, map.lighting)
			end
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

	T.it("keeps dusk and night readable on every map, whoever tuned the light", function()
		for _, path in MAP_PATHS do
			local map = loadMap(path)
			for time, ownFloor in TimeOfDay.FLOORS do
				local lit = TimeOfDay.lighting(map.lighting, time)
				-- An indoor map keeps its own hour, whatever the clock says.
				local floor = if map.lighting.indoors
					then TimeOfDay.FLOORS[TimeOfDay.nativeOf(map.lighting)]
					else ownFloor
				for _, value in channels(lit.ambient) do
					T.equal(value >= floor.ambient - 0.5, true)
				end
				for _, value in channels(lit.outdoorAmbient) do
					T.equal(value >= floor.outdoor - 0.5, true)
				end
				T.equal(lit.exposure >= floor.exposure - (map.lighting.glare or 0) - 1e-6, true)
				T.equal(lit.grade == nil or lit.grade.contrast <= floor.contrast, true)
			end
		end
	end)

	T.it("turns the snow map down, so white ground does not burn out", function()
		local snow = loadMap("src/server/Maps/RueDesEscaliers.luau").lighting
		for _, time in TimeOfDay.TIMES do
			local lit = TimeOfDay.lighting(snow, time)
			T.equal(lit.exposure < 0.2, true)
		end
		for _, path in MAP_PATHS do
			local map = loadMap(path)
			T.equal(map.id == "RueDesEscaliers" or map.lighting.glare == nil, true)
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
