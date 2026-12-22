--!strict
-- Three daily missions and a first-win bonus: a reason to come back tomorrow.
-- Everyone gets the same three each day (one easy, one medium, one harder),
-- chosen from the day number, and a new set at midnight UTC. They pay Merits,
-- which only bring forward what levels unlock anyway. Pure: Career applies
-- them to a finished match, the home screen draws them.

local Missions = {}

export type Tally = {
	read kills: number,
	read headshots: number,
	read assists: number,
	read secondsPlayed: number, -- seconds spent playing, not standing still
	read won: boolean,
}

export type Mission = {
	read id: string,
	read text: string,
	read stat: "kills" | "headshots" | "assists" | "matches" | "wins" | "minutes",
	read goal: number,
	read merits: number,
}

-- Saved in the profile. `progress` lines up with forDay(day).
export type State = {
	read day: number, -- days since 1970 (UTC); 0 = never
	read progress: { number },
	read firstWinDay: number,
}

export type Earned = { merits: number, done: { Mission }, firstWin: boolean }

local DAY_SECONDS = 86400
Missions.PER_DAY = 3
Missions.FIRST_WIN_MERITS = 200
Missions.TOOK_PART_SECONDS = 120 -- played this long for a match or a win to count

local function mission(id: string, text: string, stat: any, goal: number, merits: number): Mission
	return table.freeze({ id = id, text = text, stat = stat, goal = goal, merits = merits })
end

-- One mission a day comes from each row, so a day is never all grind.
Missions.TIERS = table.freeze({
	table.freeze({
		mission("Play2", "Finish 2 matches", "matches", 2, 100),
		mission("Kills10", "Get 10 kills", "kills", 10, 100),
		mission("Assists5", "Get 5 assists", "assists", 5, 100),
	}),
	table.freeze({
		mission("Kills25", "Get 25 kills", "kills", 25, 150),
		mission("Headshots5", "Get 5 headshot kills", "headshots", 5, 150),
		mission("Minutes20", "Play for 20 minutes", "minutes", 20, 150),
		mission("Win1", "Win a match", "wins", 1, 150),
	}),
	table.freeze({
		mission("Kills50", "Get 50 kills", "kills", 50, 250),
		mission("Headshots15", "Get 15 headshot kills", "headshots", 15, 250),
		mission("Win3", "Win 3 matches", "wins", 3, 250),
		mission("Play6", "Finish 6 matches", "matches", 6, 250),
	}),
})

function Missions.new(): State
	return { day = 0, progress = { 0, 0, 0 }, firstWinDay = 0 }
end

function Missions.dayOf(unixSeconds: number): number
	return math.floor(unixSeconds / DAY_SECONDS)
end

function Missions.secondsLeft(unixSeconds: number): number
	return DAY_SECONDS - unixSeconds % DAY_SECONDS
end

-- The day's missions. Each tier steps through its own list, so the same
-- three only come round again after every combination of list lengths; no two
-- of one day's missions count the same thing.
function Missions.forDay(day: number): { Mission }
	local chosen: { Mission } = {}
	local used: { [string]: boolean } = {}
	for tier, list in Missions.TIERS do
		local start = day + math.floor(day / #list) * (tier - 1)
		for step = 0, #list - 1 do
			local candidate = list[(start + step) % #list + 1]
			if not used[candidate.stat] then
				used[candidate.stat] = true
				table.insert(chosen, candidate)
				break
			end
		end
	end
	return chosen
end

-- The saved state as it stands on `day`: yesterday's progress is dropped.
function Missions.onDay(state: State, day: number): State
	if state.day >= day then
		return state
	end
	return { day = day, progress = { 0, 0, 0 }, firstWinDay = state.firstWinDay }
end

local function amount(tally: Tally, stat: string): number
	local tookPart = tally.secondsPlayed >= Missions.TOOK_PART_SECONDS
	if stat == "matches" then
		return if tookPart then 1 else 0
	elseif stat == "wins" then
		return if tookPart and tally.won then 1 else 0
	elseif stat == "minutes" then
		return tally.secondsPlayed / 60
	end
	return (tally :: any)[stat]
end

-- Adds one finished match. Each mission pays once, as it is completed.
function Missions.advance(state: State, day: number, tally: Tally): (State, Earned)
	local earned: Earned = { merits = 0, done = {}, firstWin = false }
	if day < state.day then
		return state, earned -- a late result from before the last reset
	end
	local today = Missions.onDay(state, day)
	local progress = {}
	for index, item in Missions.forDay(day) do
		local before = today.progress[index] or 0
		local after = math.min(before + amount(tally, item.stat), item.goal)
		progress[index] = after
		if before < item.goal and after >= item.goal then
			earned.merits += item.merits
			table.insert(earned.done, item)
		end
	end
	local firstWinDay = today.firstWinDay
	if firstWinDay < day and amount(tally, "wins") > 0 then
		firstWinDay = day
		earned.firstWin = true
		earned.merits += Missions.FIRST_WIN_MERITS
	end
	return { day = day, progress = progress, firstWinDay = firstWinDay }, earned
end

return Missions
