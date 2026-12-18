--!strict
-- Team assignment and bot fill (GDD, Shared match system and Retention).
-- New joiners fill the smaller team. Labelled bots top each team up to its
-- size while at least one real player is present, and leave as people join.
-- Party grouping and the hidden skill rating come later (see known issues).

local TeamBalance = {}

-- The team a new player joins: the one with fewest players, earliest on ties.
function TeamBalance.pickTeam(teams: { string }, counts: { [string]: number }): string
	local best = teams[1]
	local bestCount = math.huge
	for _, team in teams do
		local count = counts[team] or 0
		if count < bestCount then
			best, bestCount = team, count
		end
	end
	return best
end

-- Bots each team should have, given the real players on each team.
function TeamBalance.botsWanted(
	teams: { string },
	teamSize: number,
	realCounts: { [string]: number }
): { [string]: number }
	local total = 0
	for _, team in teams do
		total += realCounts[team] or 0
	end
	local wanted: { [string]: number } = {}
	for _, team in teams do
		wanted[team] = if total > 0 then math.max(0, teamSize - (realCounts[team] or 0)) else 0
	end
	return wanted
end

return TeamBalance
