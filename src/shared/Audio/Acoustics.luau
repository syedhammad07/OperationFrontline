--!strict
-- How a place answers back. From how far off the ceiling and the walls are, it
-- works out the echo a gunshot should have there: a tight, bright ring in a
-- small room, a longer one in a hall, a faint slap between two rows of houses
-- and next to nothing in the open. The client's Mixer casts the rays.

local Acoustics = {}

export type Echo = {
	read wet: number, -- decibels of echo: Roblox ReverbSoundEffect.WetLevel
	read decay: number, -- seconds it takes to die away
	read density: number,
}

Acoustics.REACH = 60 -- studs: a wall or a ceiling further off than this is the open

local OPEN_WET, STREET_WET = -34, -19
local HALL_WET, ROOM_WET = -9, -12
local HALL = 40 -- studs across: as big as a room can sound

local function mix(from: number, to: number, share: number): number
	return from + (to - from) * share
end

-- The distances the rays went before they hit something; REACH if they did not.
function Acoustics.isInside(ceiling: number, sides: { number }): boolean
	local walls = 0
	for _, distance in sides do
		if distance < Acoustics.REACH then
			walls += 1
		end
	end
	return ceiling < Acoustics.REACH and walls >= #sides * 0.6
end

function Acoustics.echo(ceiling: number, sides: { number }): Echo
	local total, walls = 0, 0
	for _, distance in sides do
		total += math.min(distance, Acoustics.REACH)
		if distance < Acoustics.REACH then
			walls += 1
		end
	end
	local closed = walls / math.max(#sides, 1)
	if Acoustics.isInside(ceiling, sides) then
		local across = 2 * total / #sides
		local size = math.clamp((across + ceiling) / 2 / HALL, 0, 1)
		return {
			wet = mix(ROOM_WET, HALL_WET, size),
			decay = mix(0.45, 1.7, size),
			density = mix(1, 0.75, size),
		}
	end
	return {
		wet = mix(OPEN_WET, STREET_WET, closed),
		decay = mix(0.8, 1.5, closed),
		density = 0.4,
	}
end

return Acoustics
