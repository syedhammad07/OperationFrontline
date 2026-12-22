--!strict
-- What every mode with two teams shares: the teams, and who is ahead.

local TeamScores = {}

TeamScores.TEAMS = table.freeze({ "Alpha", "Bravo" }) :: { string }

-- The team in front, or nil on a tie.
function TeamScores.leader(scores: { [string]: number }): string?
	local best: string? = nil
	local bestScore = -math.huge
	local tied = false
	for _, team in TeamScores.TEAMS do
		local score = scores[team] or 0
		if score > bestScore then
			best, bestScore, tied = team, score, false
		elseif score == bestScore then
			tied = true
		end
	end
	return if tied then nil else best
end

-- For modes won with zones or flags: a kill is worth nothing to the team.
function TeamScores.killsDoNotCount(scores: { [string]: number }): { [string]: number }
	return scores
end

return TeamScores
