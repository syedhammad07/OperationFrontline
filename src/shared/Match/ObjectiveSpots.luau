--!strict
-- Where the zones and flags go on a map. Nothing is marked by hand: from every
-- open place on the map (WalkGrid.survey) it picks three zones at a quarter,
-- half and three quarters of the way between the two bases, as people walk it,
-- and a flag stand just outside each base, so that neither team is nearer.
-- Pure, so the tests run it on all the maps.

local ObjectiveSpots = {}

export type Place = {
	read position: Vector3,
	read room: number, -- 0 to 1: how much of the ground around it is open
	read steps: { [string]: number }, -- walking distance from each team's base
}
export type Spots = {
	read zones: { Vector3 }, -- A, B, C: A nearest the first team
	read flags: { [string]: Vector3 },
}

local ZONE_SHARES = { 0.27, 0.5, 0.73 } -- of the way from the first team's base
local FLAG_SHARE = 0.13
local ZONE_GAP = 40 -- studs between zones at the least
local OFF_SHARE, OFF_BALANCE = 400, 500 -- weights: the wrong part of the way, unequal pairs
local CRAMPED, DETOUR = 45, 0.9

type Rated = { place: Place, share: number, cost: number }

local function rate(places: { Place }, first: string, second: string): { Rated }
	local shortest = math.huge
	for _, place in places do
		shortest = math.min(shortest, place.steps[first] + place.steps[second])
	end
	local rated: { Rated } = {}
	for _, place in places do
		local a, b = place.steps[first], place.steps[second]
		table.insert(rated, {
			place = place,
			share = a / math.max(1, a + b),
			cost = (1 - place.room) * CRAMPED + (a + b - shortest) * DETOUR,
		})
	end
	return rated
end

local function apart(a: Vector3, b: Vector3): boolean
	return (a - b).Magnitude >= ZONE_GAP
end

-- The two places that suit `share` of the way and its mirror image best,
-- together: each side must have as far to go as the other.
local function pair(rated: { Rated }, share: number, middle: Vector3?): (Place?, Place?)
	local bestA: Place?, bestB: Place? = nil, nil
	local bestCost = math.huge
	for _, a in rated do
		local costA = a.cost + math.abs(a.share - share) * OFF_SHARE
		if costA >= bestCost or a.share >= 0.5 or (middle and not apart(a.place.position, middle)) then
			continue
		end
		for _, b in rated do
			local cost = costA
				+ b.cost
				+ math.abs(b.share - (1 - share)) * OFF_SHARE
				+ math.abs(a.share + b.share - 1) * OFF_BALANCE
			if
				cost < bestCost
				and b.share > 0.5
				and apart(a.place.position, b.place.position)
				and not (middle and not apart(b.place.position, middle))
			then
				bestA, bestB, bestCost = a.place, b.place, cost
			end
		end
	end
	return bestA, bestB
end

local function central(rated: { Rated }): Place?
	local best: Place?, bestCost = nil, math.huge
	for _, item in rated do
		local cost = item.cost + math.abs(item.share - ZONE_SHARES[2]) * 2 * OFF_SHARE
		if cost < bestCost then
			best, bestCost = item.place, cost
		end
	end
	return best
end

-- nil if the map has no suitable places (the mode then falls back to kills).
function ObjectiveSpots.find(places: { Place }, first: string, second: string): Spots?
	local rated = rate(places, first, second)
	local middle = central(rated)
	if not middle then
		return nil
	end
	local a, c = pair(rated, ZONE_SHARES[1], middle.position)
	local home, away = pair(rated, FLAG_SHARE, nil)
	if not a or not c or not home or not away then
		return nil
	end
	return {
		zones = { a.position, middle.position, c.position },
		flags = { [first] = home.position, [second] = away.position },
	}
end

-- More places for a team to appear: open ground well on its own side.
ObjectiveSpots.OWN_SIDE = 0.2
function ObjectiveSpots.sideOf(place: Place, first: string, second: string): string?
	local a, b = place.steps[first], place.steps[second]
	local share = a / math.max(1, a + b)
	if share <= ObjectiveSpots.OWN_SIDE then
		return first
	end
	return if share >= 1 - ObjectiveSpots.OWN_SIDE then second else nil
end

return ObjectiveSpots
