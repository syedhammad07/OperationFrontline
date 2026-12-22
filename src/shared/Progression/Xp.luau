--!strict
-- XP and player levels (GDD, Progression). Match XP: kills 100, assists 50,
-- headshots +25, match win 500, plus 50 per whole minute played, and in the
-- modes with zones and flags what OBJECTIVES says. Levels run
-- 1–100 and each needs about 5% more XP than the one before.
-- The level-1 cost (1000 XP) is a placeholder: the GDD gives the growth rate
-- but not the starting cost. Tune it with real match data.

local Xp = {}

export type MatchStats = {
	read kills: number,
	read assists: number,
	read headshots: number,
	read objectives: number?, -- XP earned with zones and flags
	read won: boolean,
	read secondsPlayed: number,
}

Xp.RULES = table.freeze({
	kill = 100,
	assist = 50,
	headshot = 25,
	win = 500,
	perMinute = 50,
})

Xp.OBJECTIVES = table.freeze({
	ZoneCaptured = 75, -- for everyone standing in it
	ZoneLost = 25, -- wearing down the enemy's hold
	FlagTaken = 50,
	FlagReturned = 50,
	FlagCaptured = 250,
})

Xp.MAX_LEVEL = 100
local FIRST_LEVEL_XP = 1000
local GROWTH = 1.05

function Xp.forMatch(stats: MatchStats): number
	local rules = Xp.RULES
	local minutes = math.floor(math.max(0, stats.secondsPlayed) / 60)
	return stats.kills * rules.kill
		+ stats.assists * rules.assist
		+ stats.headshots * rules.headshot
		+ (stats.objectives or 0)
		+ (if stats.won then rules.win else 0)
		+ minutes * rules.perMinute
end

-- XP needed to go from `level` to the next one.
function Xp.requiredForLevel(level: number): number
	return math.floor(FIRST_LEVEL_XP * GROWTH ^ (level - 1) + 0.5)
end

-- Level for a total, the XP earned into that level, and the XP it needs.
-- At the cap both progress numbers are 0.
function Xp.levelFor(totalXp: number): (number, number, number)
	local level = 1
	local remaining = math.max(0, totalXp)
	while level < Xp.MAX_LEVEL do
		local needed = Xp.requiredForLevel(level)
		if remaining < needed then
			return level, remaining, needed
		end
		remaining -= needed
		level += 1
	end
	return Xp.MAX_LEVEL, 0, 0
end

return Xp
