--!strict
-- Hears when a soldier leaves the ground by jumping and when they come down
-- hard, from whether they stand on something and how fast they rise or fall.
-- Works for the player and, sampled a few times a second, for everyone else.

local AirTime = {}

export type Flight = { airborne: boolean, fall: number }
export type Event = "Jump" | "Land"

AirTime.JUMP_RISE = 10 -- studs per second; walking off a kerb is no jump
AirTime.HARD_FALL = 12 -- slower than this is a step down

function AirTime.new(): Flight
	return { airborne = false, fall = 0 }
end

-- What has just happened, if anything, and for a landing the speed of the fall.
function AirTime.step(flight: Flight, grounded: boolean, rise: number): (Event?, number)
	if grounded then
		local landed, fall = flight.airborne, flight.fall
		flight.airborne, flight.fall = false, 0
		if landed and fall > AirTime.HARD_FALL then
			return "Land", fall
		end
		return nil, 0
	end
	local left = not flight.airborne
	flight.airborne = true
	flight.fall = math.max(flight.fall, -rise)
	if left and rise > AirTime.JUMP_RISE then
		return "Jump", 0
	end
	return nil, 0
end

return AirTime
