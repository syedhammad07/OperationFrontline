--!strict
-- AirTime: jumps and hard landings are heard once each; kerbs and stairs are not.

local AirTime = require("../src/shared/Audio/AirTime")
local T = require("./lib/TestKit")

-- Feeds { grounded, rise } looks and lists what was heard.
local function heard(looks: { { any } }): { string }
	local flight = AirTime.new()
	local events = {}
	for _, look in looks do
		local event = AirTime.step(flight, look[1], look[2])
		if event then
			table.insert(events, event)
		end
	end
	return events
end

T.describe("AirTime.step", function()
	T.it("hears one jump and one landing", function()
		local events =
			heard({ { true, 0 }, { false, 34 }, { false, 5 }, { false, -30 }, { true, 0 }, { true, 0 } })
		T.equal(table.concat(events, " "), "Jump Land")
	end)
	T.it("hears only the landing after walking off a roof", function()
		T.equal(table.concat(heard({ { true, 0 }, { false, -2 }, { false, -50 }, { true, 0 } }), " "), "Land")
	end)
	T.it("says nothing of a step down", function()
		T.equal(#heard({ { true, 0 }, { false, -4 }, { false, -8 }, { true, 0 } }), 0)
	end)
	T.it("gives the fastest speed of the fall", function()
		local flight = AirTime.new()
		AirTime.step(flight, false, -20)
		AirTime.step(flight, false, -44)
		local _, fall = AirTime.step(flight, true, 0)
		T.equal(fall, 44)
	end)
	T.it("starts the next fall from nothing", function()
		local flight = AirTime.new()
		AirTime.step(flight, false, -44)
		AirTime.step(flight, true, 0)
		AirTime.step(flight, false, -3)
		T.equal(AirTime.step(flight, true, 0), nil)
	end)
end)

return T.finish()
