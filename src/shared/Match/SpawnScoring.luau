--!strict
-- Spawn choice (GDD, Shared match system > Spawning): every spawn point is
-- scored by distance from enemies, whether an enemy can see it and recent
-- deaths nearby; the best one wins. A team only ever appears on its own side:
-- when all its spawns are watched it gets the least bad of them.
-- Line of sight is passed in (the server raycasts), so this stays pure.

local SpawnScoring = {}

export type Candidate = {
	read position: Vector3,
	read team: string?, -- the side this spawn belongs to; nil for neutral
}

export type CanSee = (spawnPosition: Vector3, enemyPosition: Vector3) -> boolean

export type Tuning = {
	read distanceCap: number, -- enemies further than this add nothing
	read seenPenalty: number, -- per enemy with line of sight
	read deathRadius: number,
	read deathPenalty: number, -- per recent death within deathRadius
}

-- Placeholder weights; tune in play tests.
SpawnScoring.DEFAULT_TUNING = table.freeze({
	distanceCap = 150,
	seenPenalty = 200,
	deathRadius = 30,
	deathPenalty = 60,
}) :: Tuning

function SpawnScoring.score(
	candidate: Candidate,
	enemies: { Vector3 },
	recentDeaths: { Vector3 },
	canSee: CanSee,
	tuning: Tuning
): number
	local nearest = tuning.distanceCap
	local seen = 0
	for _, enemy in enemies do
		nearest = math.min(nearest, (enemy - candidate.position).Magnitude)
		if canSee(candidate.position, enemy) then
			seen += 1
		end
	end
	local deaths = 0
	for _, death in recentDeaths do
		if (death - candidate.position).Magnitude <= tuning.deathRadius then
			deaths += 1
		end
	end
	return nearest - seen * tuning.seenPenalty - deaths * tuning.deathPenalty
end

-- Whether a member of `team` may appear here: on their own side, or anywhere
-- that belongs to nobody.
local function allowed(candidate: Candidate, team: string?): boolean
	return team == nil or candidate.team == nil or candidate.team == team
end

-- Index of the best spawn, or nil when there are none. Earliest wins ties.
function SpawnScoring.choose(
	candidates: { Candidate },
	team: string?,
	enemies: { Vector3 },
	recentDeaths: { Vector3 },
	canSee: CanSee,
	tuning: Tuning?
): number?
	local weights = tuning or SpawnScoring.DEFAULT_TUNING
	local best: number? = nil
	local bestScore = -math.huge
	for index, candidate in candidates do
		if not allowed(candidate, team) then
			continue
		end
		local score = SpawnScoring.score(candidate, enemies, recentDeaths, canSee, weights)
		if score > bestScore then
			best, bestScore = index, score
		end
	end
	return best
end

return SpawnScoring
