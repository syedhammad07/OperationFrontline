--!strict
-- Capture the Flag: 6v6. Take the enemy's flag and bring it to your own, which
-- must be at home; first to 5 captures, or the most after 8 minutes. Kills
-- score nothing for the team. Flags.luau has the rules of the flags.

local MatchState = require("../MatchState")
local TeamScores = require("./TeamScores")

local mode: MatchState.Mode = {
	id = "CaptureTheFlag",
	displayName = "Capture the Flag",
	goal = "Bring the enemy flag back to yours. First team to 5 captures wins",
	objective = "Flags",
	teams = TeamScores.TEAMS,
	teamSize = 6,
	scoreLimit = 5, -- 3 ended a match against bots in under three minutes
	timeLimitSeconds = 480,
	respawnSeconds = 5,
	scoreKill = TeamScores.killsDoNotCount,
	leader = TeamScores.leader,
}

return table.freeze(mode)
