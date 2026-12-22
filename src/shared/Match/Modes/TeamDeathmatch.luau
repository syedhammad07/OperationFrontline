--!strict
-- Team Deathmatch (GDD, Game modes): 6v6, first team to 75 kills, 10-minute
-- limit, 5 s respawn. Only enemy kills score; team kills, falls and resets
-- score nothing. A tie at the time limit is a draw.

local MatchState = require("../MatchState")
local TeamScores = require("./TeamScores")

local function scoreKill(scores: { [string]: number }, event: MatchState.KillEvent): { [string]: number }
	local copy = table.clone(scores)
	local killerTeam, victimTeam = event.killerTeam, event.victimTeam
	if killerTeam and victimTeam and killerTeam ~= victimTeam then
		copy[killerTeam] = (copy[killerTeam] or 0) + 1
	end
	return copy
end

local mode: MatchState.Mode = {
	id = "TeamDeathmatch",
	displayName = "Team Deathmatch",
	goal = "First team to 75 kills wins",
	teams = TeamScores.TEAMS,
	teamSize = 6,
	scoreLimit = 75,
	timeLimitSeconds = 600,
	respawnSeconds = 5,
	scoreKill = scoreKill,
	leader = TeamScores.leader,
}

return table.freeze(mode)
