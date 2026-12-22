--!strict
-- Free For All (GDD, Game modes): everyone for themselves, ten soldiers, first
-- to 25 kills or the most after 7 minutes, 3 s respawn. Scores are kept per
-- participant id, not per team. A tie at the top is a draw.

local MatchState = require("../MatchState")

local function scoreKill(scores: { [string]: number }, event: MatchState.KillEvent): { [string]: number }
	local copy = table.clone(scores)
	local killerId = event.killerId
	if killerId and killerId ~= event.victimId then
		copy[killerId] = (copy[killerId] or 0) + 1
	end
	return copy
end

local function leader(scores: { [string]: number }): string?
	local best: string? = nil
	local bestScore = 0
	local tied = false
	for id, score in scores do
		if score > bestScore then
			best, bestScore, tied = id, score, false
		elseif score == bestScore then
			tied = true
		end
	end
	return if tied then nil else best
end

local NO_TEAMS: { string } = table.freeze({} :: { string })

local mode: MatchState.Mode = {
	id = "FreeForAll",
	displayName = "Free For All",
	goal = "Everyone is an enemy. First to 25 kills wins",
	teams = NO_TEAMS,
	teamSize = 10,
	scoreLimit = 25,
	timeLimitSeconds = 420,
	respawnSeconds = 3,
	scoreKill = scoreKill,
	leader = leader,
}

return table.freeze(mode)
