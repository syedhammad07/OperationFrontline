--!strict
-- How a Domination zone changes hands. Whoever stands in it alone (one team
-- only) works on it: first the other side's hold is worn down to nothing, then
-- their own is built up, and the zone is theirs once it is full. With both
-- teams inside nothing moves. Pure: every step returns a new zone.

local Zones = {}

export type Zone = {
	read owner: string?, -- the team it pays; nil while nobody holds it
	read side: string?, -- whose hold `progress` measures
	read progress: number, -- 0 to 1
	read contested: boolean,
}
export type Event = "Captured" | "Lost"

Zones.LETTERS = table.freeze({ "A", "B", "C" }) :: { string }
Zones.RADIUS = 13 -- studs from the middle
Zones.HEIGHT = 9 -- studs above and below: upstairs does not count
Zones.PAY_SECONDS = 3 -- each held zone pays one point this often
local FILL_SECONDS = 6 -- for one soldier, from empty to full
local EXTRA_HELP = 0.5 -- each further soldier adds this much speed
local MOST_HELPERS = 3 -- counted
local SETTLE_SECONDS = 10 -- an empty zone goes back to how it was

function Zones.new(): Zone
	return table.freeze({ owner = nil, side = nil, progress = 0, contested = false }) :: Zone
end

local function make(owner: string?, side: string?, progress: number, contested: boolean): Zone
	return table.freeze({ owner = owner, side = side, progress = progress, contested = contested }) :: Zone
end

-- The only team inside with its head count, and whether both are.
local function presence(inside: { [string]: number }): (string?, number, boolean)
	local only: string? = nil
	local count = 0
	for team, soldiers in inside do
		if soldiers > 0 then
			if only then
				return nil, 0, true
			end
			only, count = team, soldiers
		end
	end
	return only, count, false
end

-- `inside` counts the living soldiers of each team in the zone.
function Zones.step(zone: Zone, inside: { [string]: number }, seconds: number): (Zone, Event?)
	local team, count, both = presence(inside)
	if both then
		return make(zone.owner, zone.side, zone.progress, true), nil
	end
	if not team then
		local change = seconds / SETTLE_SECONDS
		local progress = if zone.owner
			then math.min(1, zone.progress + change)
			else math.max(0, zone.progress - change)
		return make(zone.owner, if progress > 0 then zone.side else nil, progress, false), nil
	end
	local change = seconds / FILL_SECONDS * (1 + EXTRA_HELP * (math.min(count, MOST_HELPERS) - 1))
	if zone.side ~= nil and zone.side ~= team then
		local progress = zone.progress - change
		if progress > 0 then
			return make(zone.owner, zone.side, progress, false), nil
		end
		return make(nil, team, 0, false), if zone.owner then "Lost" else nil
	end
	local progress = math.min(1, zone.progress + change)
	if progress >= 1 and zone.owner ~= team then
		return make(team, team, 1, false), "Captured"
	end
	return make(zone.owner, team, progress, false), nil
end

-- How many zones each team holds: the points a payday brings.
function Zones.held(zones: { Zone }): { [string]: number }
	local counts: { [string]: number } = {}
	for _, zone in zones do
		local owner = zone.owner
		if owner then
			counts[owner] = (counts[owner] or 0) + 1
		end
	end
	return counts
end

return Zones
