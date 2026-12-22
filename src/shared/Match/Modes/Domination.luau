--!strict
-- Domination: 6v6 over three zones. Every zone a team holds pays it a point
-- every three seconds; first to 150 points, or the most after 10 minutes.
-- Kills score nothing for the team. Zones.luau has the capture rules.

local MatchState = require("../MatchState")
local TeamScores = require("./TeamScores")

local mode: MatchState.Mode = {
	id = "Domination",
	displayName = "Domination",
	goal = "Stand in zones A, B and C to take them. First team to 150 points wins",
	objective = "Zones",
	teams = TeamScores.TEAMS,
	teamSize = 6,
	scoreLimit = 150,
	timeLimitSeconds = 600,
	respawnSeconds = 5,
	scoreKill = TeamScores.killsDoNotCount,
	leader = TeamScores.leader,
}

return table.freeze(mode)
