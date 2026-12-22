--!strict
-- The rules of the flags. Each team has one. An enemy who touches it carries
-- it off; if they fall it lies there, where another enemy can pick it up, its
-- own team sends it home by touching it, and it goes home by itself after a
-- while. Bringing the enemy's flag to your own scores, but only while your own
-- is at home. Pure: every step returns new flags.

local Flags = {}

export type Place = "Home" | "Carried" | "Dropped"
export type Flag = {
	read team: string,
	read place: Place,
	read carrier: string?, -- id of who has it
	read position: Vector3?, -- where it lies when dropped
	read droppedAt: number?,
}
export type Set = { [string]: Flag }
export type Event = "Taken" | "Dropped" | "Returned" | "Captured"

Flags.TOUCH_STUDS = 6
Flags.TOUCH_HEIGHT = 8
Flags.RETURN_SECONDS = 25 -- lying about, untouched

local function home(team: string): Flag
	return table.freeze({
		team = team,
		place = "Home" :: Place,
		carrier = nil,
		position = nil,
		droppedAt = nil,
	}) :: Flag
end

function Flags.new(teams: { string }): Set
	local set: Set = {}
	for _, team in teams do
		set[team] = home(team)
	end
	return table.freeze(set)
end

local function with(set: Set, flag: Flag): Set
	local copy = table.clone(set)
	copy[flag.team] = flag
	return table.freeze(copy)
end

-- The flag this soldier carries, if any.
function Flags.carriedBy(set: Set, id: string): Flag?
	for _, flag in set do
		if flag.carrier == id then
			return flag
		end
	end
	return nil
end

-- A living soldier of `team` stands at the flag of `flagTeam`.
function Flags.touch(set: Set, flagTeam: string, id: string, team: string): (Set, Event?)
	local flag = set[flagTeam]
	if not flag or flag.place == "Carried" then
		return set, nil
	end
	local carried = Flags.carriedBy(set, id)
	if flagTeam ~= team then
		if carried then
			return set, nil
		end
		return with(
			set,
			table.freeze({
				team = flagTeam,
				place = "Carried" :: Place,
				carrier = id,
				position = nil,
				droppedAt = nil,
			}) :: Flag
		),
			"Taken"
	end
	if flag.place == "Dropped" then
		return with(set, home(team)), "Returned"
	end
	if carried then
		return with(set, home(carried.team)), "Captured"
	end
	return set, nil
end

-- The carrier fell, left, or dropped out of the world.
function Flags.drop(set: Set, id: string, position: Vector3, now: number): (Set, Flag?)
	local carried = Flags.carriedBy(set, id)
	if not carried then
		return set, nil
	end
	local dropped = table.freeze({
		team = carried.team,
		place = "Dropped" :: Place,
		carrier = nil,
		position = position,
		droppedAt = now,
	}) :: Flag
	return with(set, dropped), dropped
end

-- Sends home a flag that has lain untouched long enough; names its team.
function Flags.expire(set: Set, now: number): (Set, string?)
	for team, flag in set do
		local since = flag.droppedAt
		if flag.place == "Dropped" and since and now - since >= Flags.RETURN_SECONDS then
			return with(set, home(team)), team
		end
	end
	return set, nil
end

return Flags
