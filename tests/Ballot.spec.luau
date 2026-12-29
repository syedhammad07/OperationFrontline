--!strict
-- The group vote for the next map: many voters, changed minds, leavers, ties.

local Ballot = require("../src/shared/Match/Ballot")
local MapChecks = require("./lib/MapChecks")
local MatchState = require("../src/shared/Match/MatchState")
local T = require("./lib/TestKit")
local TeamDeathmatch = require("../src/shared/Match/Modes/TeamDeathmatch")
local Validate = require("../src/shared/Net/Validate")

T.describe("Ballot", function()
	T.it("gives the map to the option most of the group picked", function()
		local votes: { [string]: number } = { ana = 3, ben = 3, cal = 1, dee = 3, eli = 5 }
		local counts = Ballot.tally(5, votes)
		T.equal(table.concat(counts, " "), "1 0 3 0 1")
		for _, roll in { 0, 0.5, 0.999 } do
			T.equal(Ballot.winner(counts, roll, 3), 3) -- even the map just played
		end
	end)

	T.it("moves a changed vote and drops a leaver's", function()
		local votes: { [string]: number } = { ana = 1, ben = 1, cal = 2 }
		votes.ben = 2
		T.equal(Ballot.winner(Ballot.tally(2, votes), 0), 2)
		votes.ben, votes.cal = nil :: any, nil :: any
		T.equal(Ballot.winner(Ballot.tally(2, votes), 0), 1)
	end)

	T.it("settles a tie only between those tied", function()
		local counts = Ballot.tally(4, { ana = 2, ben = 4 } :: { [string]: number })
		T.equal(Ballot.winner(counts, 0), 2)
		T.equal(Ballot.winner(counts, 0.999), 4)
	end)

	T.it("picks another map than the last when nobody votes", function()
		local counts = Ballot.tally(3, {})
		local seen: { [number]: boolean } = {}
		for step = 0, 9 do
			seen[Ballot.winner(counts, step / 10, 2)] = true
		end
		T.equal(seen[1] and seen[3], true)
		T.equal(seen[2], nil)
		T.equal(Ballot.winner({ 0 }, 0, 1), 1)
	end)

	T.it("is complete once everyone here has voted", function()
		local votes: { [string]: number } = { ana = 1, ben = 2 }
		T.equal(Ballot.complete(votes, 3), false)
		T.equal(Ballot.complete(votes, 2), true)
		T.equal(Ballot.complete({}, 0), false)
	end)

	T.it("has room for every map", function()
		T.equal(Validate.MAX_VOTE_CHOICES >= #MapChecks.PATHS, true)
	end)
end)

T.describe("Hurrying a phase", function()
	T.it("shortens the wait, never lengthens it, and moves on to the next match", function()
		local timing = MatchState.DEFAULT_TIMING
		local vote: any = table.clone(MatchState.new() :: any)
		vote.phase, vote.phaseEndsAt = "Vote", 120
		local hurried = MatchState.hurry(vote, 100, 3)
		T.equal(hurried.phaseEndsAt, 103)
		T.equal(MatchState.hurry(hurried, 101, 3), hurried)
		T.equal(MatchState.update(hurried, TeamDeathmatch, timing, 102, 1).phase, "Vote")
		T.equal(MatchState.update(hurried, TeamDeathmatch, timing, 103, 1).phase, "WarmUp")
	end)
end)

return T.finish()
