--!strict
-- Match rules (GDD, Game modes > Shared match system): states, Team
-- Deathmatch scoring, team balance, bot fill and spawn choice. These are pure,
-- so a whole match runs here from start to finish without Studio.

local roblox = require("@lune/roblox")
local FreeForAll = require("../src/shared/Match/Modes/FreeForAll")
local MatchState = require("../src/shared/Match/MatchState")
local ModeList = require("../src/shared/Match/ModeList")
local Results = require("../src/shared/Match/Results")
local Xp = require("../src/shared/Progression/Xp")
local SpawnScoring = require("../src/shared/Match/SpawnScoring")
local TeamBalance = require("../src/shared/Match/TeamBalance")
local TeamDeathmatch = require("../src/shared/Match/Modes/TeamDeathmatch")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new
local mode = TeamDeathmatch
local timing = MatchState.DEFAULT_TIMING

local function kill(killerTeam: string?, victimTeam: string?): MatchState.KillEvent
	return {
		killerId = if killerTeam then "k" else nil,
		killerTeam = killerTeam,
		victimId = "v",
		victimTeam = victimTeam,
	}
end

local function live(now: number): MatchState.State
	local state = MatchState.update(MatchState.new(), mode, timing, now, 1)
	return MatchState.update(state, mode, timing, now + timing.warmUpSeconds, 1)
end

T.describe("Team Deathmatch rules (GDD: 6v6, first to 75, 10 min, 5 s respawn)", function()
	T.it("matches the GDD numbers", function()
		T.equal(mode.teamSize, 6)
		T.equal(mode.scoreLimit, 75)
		T.equal(mode.timeLimitSeconds, 600)
		T.equal(mode.respawnSeconds, 5)
		T.equal(#mode.teams, 2)
	end)

	T.it("scores a kill for the killer's team only when it is an enemy kill", function()
		local a, b = mode.teams[1], mode.teams[2]
		local scores = mode.scoreKill({ [a] = 0, [b] = 0 }, kill(a, b))
		T.equal(scores[a], 1)
		T.equal(scores[b], 0)
		local teamKill = mode.scoreKill(scores, kill(a, a))
		T.equal(teamKill[a], 1)
		local suicide = mode.scoreKill(scores, kill(nil, b))
		T.equal(suicide[a], 1)
		T.equal(suicide[b], 0)
	end)

	T.it("names the leading team, or nobody on a tie", function()
		local a, b = mode.teams[1], mode.teams[2]
		T.equal(mode.leader({ [a] = 5, [b] = 3 }), a)
		T.equal(mode.leader({ [a] = 4, [b] = 4 }), nil)
	end)
end)

T.describe("Match states", function()
	T.it("waits until a real player is present", function()
		local state = MatchState.update(MatchState.new(), mode, timing, 0, 0)
		T.equal(state.phase, "Waiting")
		state = MatchState.update(state, mode, timing, 1, 1)
		T.equal(state.phase, "WarmUp")
		T.equal(state.phaseEndsAt, 1 + timing.warmUpSeconds)
	end)

	T.it("goes live after the warm-up with scores at zero", function()
		local state = live(10)
		T.equal(state.phase, "Live")
		T.equal(state.phaseEndsAt, 10 + timing.warmUpSeconds + 600)
		for _, team in mode.teams do
			T.equal(state.scores[team], 0)
		end
	end)

	T.it("ignores kills outside the live phase", function()
		local warm = MatchState.update(MatchState.new(), mode, timing, 0, 1)
		local after = MatchState.recordKill(warm, mode, timing, kill(mode.teams[1], mode.teams[2]), 1)
		T.equal(after.scores[mode.teams[1]] or 0, 0)
	end)

	T.it("ends on the score limit with the winner and shows the results", function()
		local a, b = mode.teams[1], mode.teams[2]
		local state = live(0)
		for index = 1, 75 do
			state = MatchState.recordKill(state, mode, timing, kill(a, b), 20 + index)
		end
		T.equal(state.phase, "Results")
		T.equal(state.winner, a)
		T.equal(state.endReason, "ScoreLimit")
		T.equal(state.phaseEndsAt, 20 + 75 + timing.resultsSeconds)
		-- One more kill after the end changes nothing.
		local later = MatchState.recordKill(state, mode, timing, kill(a, b), 100)
		T.equal(later.scores[a], 75)
	end)

	T.it("ends on the timer; a tie is a draw", function()
		local state = live(0)
		state = MatchState.update(state, mode, timing, 15 + 600, 1)
		T.equal(state.phase, "Results")
		T.equal(state.endReason, "TimeLimit")
		T.equal(state.winner, nil)
	end)

	T.it("runs a whole match: warm-up, live, results, vote, then the next warm-up", function()
		local state = live(0)
		state = MatchState.update(state, mode, timing, 615, 1) -- time up
		T.equal(state.phase, "Results")
		state = MatchState.update(state, mode, timing, 635, 1)
		T.equal(state.phase, "Vote")
		T.equal(state.phaseEndsAt, 635 + timing.voteSeconds)
		state = MatchState.update(state, mode, timing, 635 + timing.voteSeconds, 1)
		T.equal(state.phase, "WarmUp")
		T.equal(state.matchNumber, 2)
		T.equal(state.winner, nil)
	end)

	T.it("returns to waiting when every real player leaves mid-match", function()
		local state = MatchState.update(live(0), mode, timing, 100, 0)
		T.equal(state.phase, "Waiting")
	end)

	T.it("closes joining when 2 minutes remain (GDD, One match)", function()
		local state = live(0)
		T.equal(MatchState.canJoin(state, 15 + 400), true)
		T.equal(MatchState.canJoin(state, 15 + 481), false)
		T.equal(MatchState.canJoin(MatchState.new(), 0), true)
	end)

	T.it("never changes the state it was given", function()
		local state = live(0)
		local before = state.scores[mode.teams[1]]
		MatchState.recordKill(state, mode, timing, kill(mode.teams[1], mode.teams[2]), 30)
		T.equal(state.scores[mode.teams[1]], before)
	end)

	T.it("accepts any mode that answers the same questions (plug-in check)", function()
		-- A stub free-for-all: scores by killer id, first to 3.
		local stub: MatchState.Mode = {
			id = "StubFFA",
			displayName = "Stub",
			goal = "",
			teams = {},
			teamSize = 8,
			scoreLimit = 3,
			timeLimitSeconds = 60,
			respawnSeconds = 3,
			scoreKill = function(scores: { [string]: number }, event: MatchState.KillEvent)
				local copy = table.clone(scores)
				local killer = event.killerId
				if killer and killer ~= event.victimId then
					copy[killer] = (copy[killer] or 0) + 1
				end
				return copy
			end,
			leader = function(scores: { [string]: number }): string?
				local best: string?, bestScore, tied = nil, -1, false
				for id, score in scores do
					if score > bestScore then
						best, bestScore, tied = id, score, false
					elseif score == bestScore then
						tied = true
					end
				end
				return if tied then nil else best
			end,
		}
		local state = MatchState.update(MatchState.new(), stub, timing, 0, 1)
		state = MatchState.update(state, stub, timing, 15, 1)
		for index = 1, 3 do
			state =
				MatchState.recordKill(state, stub, timing, { killerId = "p1", victimId = "p2" }, 15 + index)
		end
		T.equal(state.phase, "Results")
		T.equal(state.winner, "p1")
	end)
end)

T.describe("Team balance and bots", function()
	T.it("puts a new player on the smaller team", function()
		T.equal(TeamBalance.pickTeam({ "A", "B" }, { A = 3, B = 2 }), "B")
		T.equal(TeamBalance.pickTeam({ "A", "B" }, { A = 2, B = 2 }), "A")
		T.equal(TeamBalance.pickTeam({ "A", "B" }, {}), "A")
	end)

	T.it("fills each team to its size with bots, and bots leave as players join", function()
		local wanted = TeamBalance.botsWanted({ "A", "B" }, 6, { A = 1, B = 0 })
		T.equal(wanted.A, 5)
		T.equal(wanted.B, 6)
		local full = TeamBalance.botsWanted({ "A", "B" }, 6, { A = 6, B = 7 })
		T.equal(full.A, 0)
		T.equal(full.B, 0)
	end)

	T.it("fills no bots when there are no real players", function()
		local wanted = TeamBalance.botsWanted({ "A", "B" }, 6, {})
		T.equal(wanted.A, 0)
		T.equal(wanted.B, 0)
	end)
end)

T.describe("Spawn choice (GDD: distance from enemies, their sight, recent deaths)", function()
	local never = function(_: Vector3, _: Vector3): boolean
		return false
	end
	local spawns: { SpawnScoring.Candidate } = {
		{ position = V(0, 0, 0), team = "A" },
		{ position = V(100, 0, 0), team = "A" },
		{ position = V(200, 0, 0), team = "B" },
	}

	T.it("picks the own-side spawn furthest from enemies", function()
		local pick = SpawnScoring.choose(spawns, "A", { V(10, 0, 0) }, {}, never)
		T.equal(pick, 2)
	end)

	T.it("avoids a spawn an enemy can see", function()
		local sees = function(from: Vector3, _: Vector3): boolean
			return from.X == 100
		end
		local pick = SpawnScoring.choose(spawns, "A", { V(-150, 0, 0) }, {}, sees)
		T.equal(pick, 1)
	end)

	T.it("avoids a spawn where players died recently", function()
		local pick = SpawnScoring.choose(spawns, "A", {}, { V(1, 0, 2), V(0, 0, 1) }, never)
		T.equal(pick, 2)
	end)

	T.it("prefers its own team's spawns when nothing else differs", function()
		local pick = SpawnScoring.choose(spawns, "B", {}, {}, never)
		T.equal(pick, 3)
	end)

	T.it("never uses the other team's side, even when every own spawn is watched", function()
		local sees = function(from: Vector3, _: Vector3): boolean
			return from.X < 150
		end
		local pick = SpawnScoring.choose(spawns, "A", { V(-20, 0, 0) }, {}, sees)
		T.equal(pick, 2) -- the one further from the enemy
	end)

	T.it("returns nil when there are no spawns", function()
		T.equal(SpawnScoring.choose({}, "A", {}, {}, never), nil)
	end)
end)

T.describe("Match results", function()
	local function row(name: string, score: number, kills: number, deaths: number): Results.Row
		return { name = name, team = "Alpha", score = score, kills = kills, deaths = deaths }
	end

	T.it("ranks the top three by score, then kills, then fewest deaths", function()
		local top = Results.topThree({
			row("d", 100, 1, 0),
			row("a", 900, 9, 2),
			row("c", 500, 5, 5),
			row("b", 500, 5, 3),
		})
		T.equal(#top, 3)
		T.equal(top[1].name, "a")
		T.equal(top[2].name, "b")
		T.equal(top[3].name, "c")
	end)

	T.it("names the outcome for a team", function()
		T.equal(Results.outcome("Alpha", "Alpha"), "Win")
		T.equal(Results.outcome("Bravo", "Alpha"), "Loss")
		T.equal(Results.outcome("Alpha", nil), "Draw")
		T.equal(Results.outcome(nil, "p1"), "Loss")
	end)

	T.it("breaks XP into parts that add up to the match total", function()
		local stats = { kills = 7, assists = 3, headshots = 2, won = true, secondsPlayed = 425 }
		local parts = Results.xpBreakdown(stats)
		T.equal(parts.kills, 700)
		T.equal(parts.assists, 150)
		T.equal(parts.headshots, 50)
		T.equal(parts.win, 500)
		T.equal(parts.time, 7 * 50)
		T.equal(parts.total, Xp.forMatch(stats))
	end)

	T.it("scores a scoreboard row like XP: kills 100, assists 50, headshots 25", function()
		T.equal(Results.score(3, 2, 1), 300 + 100 + 25)
	end)
end)

T.describe("Free For All (GDD: 10 players, first to 25, 7 min, 3 s respawn)", function()
	local function by(killerId: string?, victimId: string): MatchState.KillEvent
		return { killerId = killerId, killerTeam = nil, victimId = victimId, victimTeam = nil }
	end

	T.it("matches the GDD numbers and has no teams", function()
		T.equal(FreeForAll.teamSize, 10)
		T.equal(FreeForAll.scoreLimit, 25)
		T.equal(FreeForAll.timeLimitSeconds, 420)
		T.equal(FreeForAll.respawnSeconds, 3)
		T.equal(#FreeForAll.teams, 0)
	end)

	T.it("scores each killer, but not falls or suicides", function()
		local scores = FreeForAll.scoreKill({}, by("a", "b"))
		scores = FreeForAll.scoreKill(scores, by("a", "a"))
		scores = FreeForAll.scoreKill(scores, by(nil, "a"))
		T.equal(scores.a, 1)
		T.equal(scores.b, nil)
	end)

	T.it("is led by whoever has the most, and nobody on a tie", function()
		T.equal(FreeForAll.leader({ a = 3, b = 5 }), "b")
		T.equal(FreeForAll.leader({ a = 5, b = 5, c = 1 }), nil)
		T.equal(FreeForAll.leader({}), nil)
	end)

	T.it("runs to the score limit and names the winner", function()
		local state = MatchState.update(MatchState.new(), FreeForAll, timing, 0, 1)
		state = MatchState.update(state, FreeForAll, timing, timing.warmUpSeconds, 1)
		for index = 1, 25 do
			state = MatchState.recordKill(state, FreeForAll, timing, by("a", "b"), 20 + index)
		end
		T.equal(state.phase, "Results")
		T.equal(state.winner, "a")
	end)
end)

T.describe("Choosing the mode", function()
	T.it("offers three different modes in a vote, and all of them in time", function()
		local seen: { [string]: boolean } = {}
		for _ = 1, 60 do
			local vote: { [string]: boolean } = {}
			for _, picked in ModeList.forVote(3, math.random :: any) do
				T.equal(vote[picked.id], nil)
				vote[picked.id] = true
				seen[picked.id] = true
			end
		end
		for _, each in ModeList.ALL do
			T.equal(seen[each.id], true)
		end
	end)

	T.it("goes round again when there are more choices than modes", function()
		T.equal(#ModeList.forVote(9, function()
			return 1
		end), 9)
	end)
end)

T.describe("Idle players", function()
	T.it("share in a win only after playing half of their time", function()
		T.equal(Results.tookPart(150, 300), true)
		T.equal(Results.tookPart(100, 300), false)
		T.equal(Results.tookPart(0, 0), false)
	end)

	T.it("get no match on their record for one spent in the lobby", function()
		T.equal(Results.played(0, 0, 0), false)
		T.equal(Results.played(12, 0, 0), true)
		T.equal(Results.played(0, 0, 1), true)
	end)
end)

return T.finish()
