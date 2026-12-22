--!strict
-- Which zone or flag a bot goes for. Bots differ by `seed` (0 to 1, a new one
-- every so often), so a team spreads out: some take, some guard. Pure.

local Flags = require("./Flags")
local Zones = require("./Zones")

local BotGoals = {}

export type Goal = {
	read position: Vector3,
	read radius: number, -- close enough
	read urgent: boolean, -- keep going, fight only what is in the way
}

local HELD_PENALTY = 160 -- studs: a zone that is safely ours is worth a visit only if near
local TASTE = 90 -- studs of difference between bots
local GUARDS = 0.35 -- of a team stay by their own flag
local CHASERS = 0.6 -- of a team go after a stolen flag
local GUARD_RADIUS = 16
local TOUCH_RADIUS = 2
local STAND_RADIUS = 5

-- A number from 0 to 1 that differs per seed and zone but never changes.
local function taste(seed: number, index: number): number
	return (seed * (7.13 + 3.71 * index) + index * 0.618) % 1
end

function BotGoals.zone(
	zones: { Zones.Zone },
	places: { Vector3 },
	team: string,
	from: Vector3,
	seed: number
): Goal?
	local best: Vector3?, bestCost = nil, math.huge
	for index, zone in zones do
		local safe = zone.owner == team and zone.progress >= 1 and not zone.contested
		local cost = (places[index] - from).Magnitude
			+ taste(seed, index) * TASTE
			+ (if safe then HELD_PENALTY else 0)
		if cost < bestCost then
			best, bestCost = places[index], cost
		end
	end
	return if best then { position = best, radius = STAND_RADIUS, urgent = false } else nil
end

-- `homes` is where each flag stands; `carrierAt` finds a carrier by id.
function BotGoals.flag(
	flags: Flags.Set,
	homes: { [string]: Vector3 },
	id: string,
	team: string,
	enemy: string,
	carrierAt: (id: string) -> Vector3?,
	seed: number
): Goal?
	local ours, theirs = flags[team], flags[enemy]
	if not ours or not theirs then
		return nil
	end
	if theirs.carrier == id then
		return { position = homes[team], radius = TOUCH_RADIUS, urgent = true }
	end
	if ours.place == "Dropped" and ours.position then
		return { position = ours.position, radius = TOUCH_RADIUS, urgent = false }
	end
	local thief = ours.carrier
	if thief and seed < CHASERS then
		local at = carrierAt(thief)
		if at then
			return { position = at, radius = STAND_RADIUS, urgent = false }
		end
	end
	if theirs.place == "Carried" and theirs.carrier then
		local friend = carrierAt(theirs.carrier) -- walk our carrier home
		return if friend then { position = friend, radius = GUARD_RADIUS, urgent = false } else nil
	end
	if ours.place == "Home" and seed < GUARDS then
		return { position = homes[team], radius = GUARD_RADIUS, urgent = false }
	end
	local target = if theirs.place == "Dropped" and theirs.position then theirs.position else homes[enemy]
	return { position = target, radius = TOUCH_RADIUS, urgent = false }
end

return BotGoals
