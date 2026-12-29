--!strict
-- End-of-match maths (GDD, One match: results screen with the winner, the
-- top three and XP earned). Pure, so the results screen and the saved match
-- summary can be tested without a server.

local Xp = require("../Progression/Xp")

local Results = {}

export type Row = {
	read name: string,
	read team: string?,
	read score: number,
	read kills: number,
	read deaths: number,
}

export type Outcome = "Win" | "Loss" | "Draw"

export type XpParts = {
	kills: number,
	assists: number,
	headshots: number,
	objectives: number,
	win: number,
	time: number,
	total: number,
}

-- Scoreboard score uses the XP values, so the two never disagree.
function Results.score(kills: number, assists: number, headshots: number, objectives: number?): number
	return (objectives or 0)
		+ kills * Xp.RULES.kill
		+ assists * Xp.RULES.assist
		+ headshots * Xp.RULES.headshot
end

local function ranksAbove(a: Row, b: Row): boolean
	if a.score ~= b.score then
		return a.score > b.score
	elseif a.kills ~= b.kills then
		return a.kills > b.kills
	end
	return a.deaths < b.deaths
end

function Results.topThree(rows: { Row }): { Row }
	local sorted = table.clone(rows)
	table.sort(sorted, ranksAbove)
	return { table.unpack(sorted, 1, math.min(3, #sorted)) }
end

-- `side` is a team name in team modes, or a participant id in free-for-all.
function Results.outcome(side: string?, winner: string?): Outcome
	if winner == nil then
		return "Draw"
	end
	return if side == winner then "Win" else "Loss"
end

-- Whether someone played enough of a match to share in the win: at least half
-- of the time they were in it. Standing still in a corner earns nothing.
function Results.tookPart(activeSeconds: number, presentSeconds: number): boolean
	return activeSeconds > 0 and activeSeconds >= presentSeconds / 2
end

-- Whether a match belongs on someone's record. One spent in the lobby from start
-- to end does not: it would be a loss they never played.
function Results.played(activeSeconds: number, kills: number, deaths: number): boolean
	return activeSeconds > 0 or kills > 0 or deaths > 0
end

function Results.xpBreakdown(stats: Xp.MatchStats): XpParts
	local rules = Xp.RULES
	local parts: XpParts = {
		kills = stats.kills * rules.kill,
		assists = stats.assists * rules.assist,
		headshots = stats.headshots * rules.headshot,
		objectives = stats.objectives or 0,
		win = if stats.won then rules.win else 0,
		time = math.floor(math.max(0, stats.secondsPlayed) / 60) * rules.perMinute,
		total = 0,
	}
	parts.total = parts.kills + parts.assists + parts.headshots + parts.objectives + parts.win + parts.time
	return parts
end

return Results
