--!strict
-- The match state machine (GDD, Game modes > Shared match system):
-- waiting for players → warm-up (8 s) → live → results (12 s) → map vote →
-- the next warm-up. The server owns the state; clients only display it.
--
-- Pure and immutable: every function returns a new frozen state, so a whole
-- match can be run in a unit test. A mode is a plug-in that answers a fixed
-- set of questions (how a kill scores, who leads); this module handles the
-- rest, so new modes reuse it unchanged.

local MatchState = {}

export type Phase = "Waiting" | "WarmUp" | "Live" | "Results" | "Vote"
export type EndReason = "ScoreLimit" | "TimeLimit"

export type KillEvent = {
	read killerId: string?, -- nil for falls, resets and other deaths nobody caused
	read killerTeam: string?,
	read victimId: string,
	read victimTeam: string?,
}

-- What every mode module must provide.
export type Mode = {
	read id: string,
	read displayName: string,
	read goal: string, -- what wins it, for the start of a match
	read objective: ("Zones" | "Flags")?, -- what is fought over besides kills
	read teams: { string }, -- empty for free-for-all modes
	read teamSize: number, -- players per team (or per match without teams)
	read scoreLimit: number,
	read timeLimitSeconds: number,
	read respawnSeconds: number,
	read scoreKill: (scores: { [string]: number }, event: KillEvent) -> { [string]: number },
	read leader: (scores: { [string]: number }) -> string?, -- nil on a tie
}

export type Timing = {
	read warmUpSeconds: number,
	read resultsSeconds: number,
	read voteSeconds: number,
	read joinCutoffSeconds: number, -- joining closes when this much time remains
}

export type State = {
	read phase: Phase,
	read phaseEndsAt: number?,
	read scores: { [string]: number },
	read winner: string?,
	read endReason: EndReason?,
	read matchNumber: number,
}

MatchState.DEFAULT_TIMING = table.freeze({
	-- About 23 s between fights when everyone votes at once, 40 s at the most
	-- (AUDIT_2026-12-22 measured 50 s).
	warmUpSeconds = 8,
	resultsSeconds = 12,
	voteSeconds = 20, -- every map is on offer; it closes early once all have voted
	joinCutoffSeconds = 120, -- GDD: joinable until 2 minutes remain
}) :: Timing

local EMPTY_SCORES: { [string]: number } = table.freeze({}) :: any

local function make(
	phase: Phase,
	matchNumber: number,
	phaseEndsAt: number?,
	scores: { [string]: number },
	winner: string?,
	endReason: EndReason?
): State
	return table.freeze({
		phase = phase,
		phaseEndsAt = phaseEndsAt,
		scores = if table.isfrozen(scores) then scores else table.freeze(scores),
		winner = winner,
		endReason = endReason,
		matchNumber = matchNumber,
	})
end

function MatchState.new(): State
	return make("Waiting", 1, nil, EMPTY_SCORES, nil, nil)
end

local function startWarmUp(matchNumber: number, timing: Timing, now: number): State
	return make("WarmUp", matchNumber, now + timing.warmUpSeconds, EMPTY_SCORES, nil, nil)
end

local function startLive(state: State, mode: Mode, now: number): State
	local scores: { [string]: number } = {}
	for _, team in mode.teams do
		scores[team] = 0
	end
	return make("Live", state.matchNumber, now + mode.timeLimitSeconds, scores, nil, nil)
end

local function finish(
	state: State,
	scores: { [string]: number },
	winner: string?,
	reason: EndReason,
	timing: Timing,
	now: number
): State
	return make("Results", state.matchNumber, now + timing.resultsSeconds, scores, winner, reason)
end

local function phaseOver(state: State, now: number): boolean
	local endsAt = state.phaseEndsAt
	return endsAt ~= nil and now >= endsAt
end

-- Advances the clock. `realPlayers` counts people, not bots: a match never
-- runs for bots alone.
function MatchState.update(state: State, mode: Mode, timing: Timing, now: number, realPlayers: number): State
	if realPlayers <= 0 then
		if state.phase == "Waiting" then
			return state
		end
		return make("Waiting", state.matchNumber, nil, EMPTY_SCORES, nil, nil)
	end
	local phase = state.phase
	if phase == "Waiting" then
		return startWarmUp(state.matchNumber, timing, now)
	end
	if not phaseOver(state, now) then
		return state
	end
	if phase == "WarmUp" then
		return startLive(state, mode, now)
	elseif phase == "Live" then
		return finish(state, state.scores, mode.leader(state.scores), "TimeLimit", timing, now)
	elseif phase == "Results" then
		return make(
			"Vote",
			state.matchNumber,
			now + timing.voteSeconds,
			state.scores,
			state.winner,
			state.endReason
		)
	end
	return startWarmUp(state.matchNumber + 1, timing, now) -- after the vote
end

-- Ends the current phase within `seconds` if it would have run longer.
function MatchState.hurry(state: State, now: number, seconds: number): State
	local endsAt = state.phaseEndsAt
	if not endsAt or endsAt <= now + seconds then
		return state
	end
	return make(state.phase, state.matchNumber, now + seconds, state.scores, state.winner, state.endReason)
end

-- Takes new scores into a live match; the score limit ends it.
local function withScores(
	state: State,
	mode: Mode,
	timing: Timing,
	scores: { [string]: number },
	now: number
): State
	for id, score in scores do
		if score >= mode.scoreLimit then
			return finish(state, scores, id, "ScoreLimit", timing, now)
		end
	end
	return make("Live", state.matchNumber, state.phaseEndsAt, scores, nil, nil)
end

-- Scores a kill. Only live kills count.
function MatchState.recordKill(state: State, mode: Mode, timing: Timing, event: KillEvent, now: number): State
	if state.phase ~= "Live" then
		return state
	end
	return withScores(state, mode, timing, mode.scoreKill(state.scores, event), now)
end

-- Points for zones held or a flag brought home, for one or both teams at once.
-- If both reach the limit together, the one with more wins; level is a draw.
function MatchState.addScores(
	state: State,
	mode: Mode,
	timing: Timing,
	points: { [string]: number },
	now: number
): State
	if state.phase ~= "Live" then
		return state
	end
	local scores = table.clone(state.scores)
	local reached = 0
	for id, amount in points do
		scores[id] = (scores[id] or 0) + amount
		if scores[id] >= mode.scoreLimit then
			reached += 1
		end
	end
	if reached > 1 then
		return finish(state, scores, mode.leader(scores), "ScoreLimit", timing, now)
	end
	return withScores(state, mode, timing, scores, now)
end

-- Whether a new player may join this match now.
function MatchState.canJoin(state: State, now: number, timing: Timing?): boolean
	local cutoff = (timing or MatchState.DEFAULT_TIMING).joinCutoffSeconds
	local endsAt = state.phaseEndsAt
	if state.phase == "Live" and endsAt then
		return endsAt - now >= cutoff
	end
	return true
end

return MatchState
