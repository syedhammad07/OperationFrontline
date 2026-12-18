--!strict
-- Team Deathmatch (GDD, Game modes): 6v6, first team to 75 kills, 10-minute
-- limit, 5 s respawn. Only enemy kills score; team kills, falls and resets
-- score nothing. A tie at the time limit is a draw.

local MatchState = require("../MatchState")

local TEAMS: { string } = table.freeze({ "Alpha", "Bravo" })

local function scoreKill(scores: { [string]: number }, event: MatchState.KillEvent): { [string]: number }
	local copy = table.clone(scores)
	local killerTeam, victimTeam = event.killerTeam, event.victimTeam
	if killerTeam and victimTeam and killerTeam ~= victimTeam then
		copy[killerTeam] = (copy[killerTeam] or 0) + 1
	end
	return copy
end

local function leader(scores: { [string]: number }): string?
	local best: string? = nil
	local bestScore = -math.huge
	local tied = false
	for _, team in TEAMS do
		local score = scores[team] or 0
		if score > bestScore then
			best, bestScore, tied = team, score, false
		elseif score == bestScore then
			tied = true
		end
	end
	return if tied then nil else best
end

local mode: MatchState.Mode = {
	id = "TeamDeathmatch",
	displayName = "Team Deathmatch",
	teams = TEAMS,
	teamSize = 6,
	scoreLimit = 75,
	timeLimitSeconds = 600,
	respawnSeconds = 5,
	scoreKill = scoreKill,
	leader = leader,
}

return table.freeze(mode)
