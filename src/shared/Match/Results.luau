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
	win: number,
	time: number,
	total: number,
}

-- Scoreboard score uses the XP values, so the two never disagree.
function Results.score(kills: number, assists: number, headshots: number): number
	return kills * Xp.RULES.kill + assists * Xp.RULES.assist + headshots * Xp.RULES.headshot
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

function Results.xpBreakdown(stats: Xp.MatchStats): XpParts
	local rules = Xp.RULES
	local parts: XpParts = {
		kills = stats.kills * rules.kill,
		assists = stats.assists * rules.assist,
		headshots = stats.headshots * rules.headshot,
		win = if stats.won then rules.win else 0,
		time = math.floor(math.max(0, stats.secondsPlayed) / 60) * rules.perMinute,
		total = 0,
	}
	parts.total = parts.kills + parts.assists + parts.headshots + parts.win + parts.time
	return parts
end

return Results
