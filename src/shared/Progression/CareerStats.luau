--!strict
-- The numbers people compare: the kill/death ratio and a player's share of the
-- team's score. One place for the rules, so the home screen, the Stats page and
-- the scoreboard can never disagree. Pure.

local CareerStats = {}

CareerStats.NONE = "–" -- before the first kill or death

-- No deaths counts as one, so the ratio is always a number.
function CareerStats.ratio(kills: number, deaths: number): number
	return kills / math.max(deaths, 1)
end

function CareerStats.ratioText(kills: number, deaths: number): string
	if kills <= 0 and deaths <= 0 then
		return CareerStats.NONE
	end
	return string.format("%.2f", CareerStats.ratio(kills, deaths))
end

-- `part` of `whole` as a whole percent.
function CareerStats.share(part: number, whole: number): number
	return if whole > 0 then math.clamp(math.floor(part / whole * 100 + 0.5), 0, 100) else 0
end

return CareerStats
