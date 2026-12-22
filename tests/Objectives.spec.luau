--!strict
-- The rules of Domination and Capture the Flag: how zones and flags change
-- hands, what they score, where they are put, and which one a bot goes for.

local roblox = require("@lune/roblox")
local BotGoals = require("../src/shared/Match/BotGoals")
local CaptureTheFlag = require("../src/shared/Match/Modes/CaptureTheFlag")
local Domination = require("../src/shared/Match/Modes/Domination")
local Flags = require("../src/shared/Match/Flags")
local MatchState = require("../src/shared/Match/MatchState")
local ObjectiveSpots = require("../src/shared/Match/ObjectiveSpots")
local Zones = require("../src/shared/Match/Zones")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new
local timing = MatchState.DEFAULT_TIMING

-- Steps a zone for `seconds`, and lists what happened to it.
local function hold(zone: Zones.Zone, inside: { [string]: number }, seconds: number): (Zones.Zone, { string })
	local events = {}
	for _ = 1, math.round(seconds / 0.2) do
		local event
		zone, event = Zones.step(zone, inside, 0.2)
		if event then
			table.insert(events, event)
		end
	end
	return zone, events
end

local function live(mode: MatchState.Mode): MatchState.State
	local state = MatchState.update(MatchState.new(), mode, timing, 0, 1)
	return MatchState.update(state, mode, timing, timing.warmUpSeconds, 1)
end

T.describe("Domination zones", function()
	T.it("are taken by standing in them alone, faster together", function()
		local zone, events = hold(Zones.new(), { Alpha = 1 }, 5)
		T.equal(zone.owner, nil)
		T.equal(#events, 0)
		zone, events = hold(zone, { Alpha = 1 }, 1.4)
		T.equal(zone.owner, "Alpha")
		T.equal(events[1], "Captured")
		T.equal(#events, 1)
		T.equal(hold(Zones.new(), { Alpha = 3 }, 3.4).owner, "Alpha")
		T.equal(hold(Zones.new(), { Alpha = 6 }, 2.6).owner, nil) -- three is the most that helps
	end)

	T.it("do not move while both teams are inside", function()
		local start = hold(Zones.new(), { Alpha = 1 }, 3)
		local zone = hold(start, { Alpha = 4, Bravo = 1 }, 10)
		T.equal(zone.progress, start.progress)
		T.equal(zone.contested, true)
		T.equal(hold(zone, { Alpha = 0, Bravo = 1 }, 0.2).contested, false)
	end)

	T.it("are lost first and then taken by the other side", function()
		local held = hold(Zones.new(), { Alpha = 1 }, 7)
		local half, first = hold(held, { Bravo = 1 }, 6.4)
		T.equal(first[1], "Lost")
		T.equal(half.owner, nil)
		local taken, second = hold(half, { Bravo = 1 }, 6.4)
		T.equal(second[1], "Captured")
		T.equal(taken.owner, "Bravo")
	end)

	T.it("settle back when left alone", function()
		local held = hold(Zones.new(), { Alpha = 1 }, 7)
		local worn = hold(held, { Bravo = 1 }, 3)
		T.equal(worn.owner, "Alpha")
		T.equal(hold(worn, {}, 11).progress, 1)
		T.equal(hold(hold(Zones.new(), { Bravo = 1 }, 3), {}, 11).side, nil)
	end)

	T.it("pay their owners", function()
		local mine = hold(Zones.new(), { Alpha = 1 }, 7)
		local held = Zones.held({ mine, mine, Zones.new() })
		T.equal(held.Alpha, 2)
		T.equal(held.Bravo, nil)
	end)
end)

T.describe("Flags", function()
	local start = Flags.new({ "Alpha", "Bravo" })

	T.it("are taken by an enemy, carried home and scored", function()
		local set, event = Flags.touch(start, "Bravo", "p1", "Alpha")
		T.equal(event, "Taken")
		T.equal(set.Bravo.carrier, "p1")
		set, event = Flags.touch(set, "Alpha", "p1", "Alpha")
		T.equal(event, "Captured")
		T.equal(set.Bravo.place, "Home")
		T.equal(set.Bravo.carrier, nil)
	end)

	T.it("stay put when their own team touches them at home", function()
		local set, event = Flags.touch(start, "Alpha", "p1", "Alpha")
		T.equal(event, nil)
		T.equal(set, start)
	end)

	T.it("cannot be scored while your own is away", function()
		local set = Flags.touch(start, "Bravo", "p1", "Alpha")
		set = Flags.touch(set, "Alpha", "b1", "Bravo")
		local after, event = Flags.touch(set, "Alpha", "p1", "Alpha")
		T.equal(event, nil)
		T.equal(after.Bravo.carrier, "p1")
	end)

	T.it("are dropped by a fallen carrier, then returned or picked up", function()
		local carried = Flags.touch(start, "Bravo", "p1", "Alpha")
		local set, dropped = Flags.drop(carried, "p1", V(5, 0, 5), 100)
		T.equal(dropped and dropped.team, "Bravo")
		T.equal(set.Bravo.place, "Dropped")
		local _, returned = Flags.touch(set, "Bravo", "b1", "Bravo")
		T.equal(returned, "Returned")
		local again, taken = Flags.touch(set, "Bravo", "p2", "Alpha")
		T.equal(taken, "Taken")
		T.equal(again.Bravo.carrier, "p2")
		local same, nothing = Flags.drop(set, "p9", V(0, 0, 0), 100)
		T.equal(same, set)
		T.equal(nothing, nil)
	end)

	T.it("go home by themselves in the end", function()
		local set = Flags.drop(Flags.touch(start, "Bravo", "p1", "Alpha"), "p1", V(5, 0, 5), 100)
		local waiting, none = Flags.expire(set, 100 + Flags.RETURN_SECONDS - 1)
		T.equal(none, nil)
		local back, team = Flags.expire(waiting, 100 + Flags.RETURN_SECONDS)
		T.equal(team, "Bravo")
		T.equal(back.Bravo.place, "Home")
	end)

	T.it("allow one flag per soldier", function()
		local three = Flags.new({ "Alpha", "Bravo", "Charlie" })
		local set = Flags.touch(three, "Bravo", "p1", "Alpha")
		local _, event = Flags.touch(set, "Charlie", "p1", "Alpha")
		T.equal(event, nil)
	end)
end)

T.describe("Scoring with objectives", function()
	T.it("gives a team nothing for kills", function()
		for _, mode in { Domination, CaptureTheFlag } do
			local state = MatchState.recordKill(
				live(mode),
				mode,
				timing,
				{ killerId = "a", killerTeam = "Alpha", victimId = "b", victimTeam = "Bravo" },
				20
			)
			T.equal(state.scores.Alpha, 0)
			T.equal(state.phase, "Live")
		end
	end)

	T.it("ends Capture the Flag at the last capture it takes to win", function()
		local state = live(CaptureTheFlag)
		for index = 1, CaptureTheFlag.scoreLimit do
			T.equal(state.phase, "Live")
			state = MatchState.addScores(state, CaptureTheFlag, timing, { Bravo = 1 }, 20 + index)
		end
		T.equal(state.phase, "Results")
		T.equal(state.winner, "Bravo")
	end)

	T.it("lets the higher score win when both teams pass the limit at once", function()
		local state =
			MatchState.addScores(live(Domination), Domination, timing, { Alpha = 149, Bravo = 148 }, 20)
		local over = MatchState.addScores(state, Domination, timing, { Alpha = 1, Bravo = 2 }, 23)
		T.equal(over.phase, "Results")
		T.equal(over.winner, nil) -- 150 all
		local won = MatchState.addScores(state, Domination, timing, { Alpha = 2, Bravo = 2 }, 23)
		T.equal(won.winner, "Alpha")
	end)

	T.it("scores nothing outside a live match", function()
		local waiting = MatchState.new()
		T.equal(MatchState.addScores(waiting, Domination, timing, { Alpha = 5 }, 1), waiting)
	end)
end)

T.describe("Where zones and flags go", function()
	-- A straight street, 300 studs long, with a base at each end.
	local places: { ObjectiveSpots.Place } = {}
	for step = 0, 20 do
		for _, side in { -30, 0, 30 } do
			table.insert(places, {
				position = V(step * 15 - 150, 0, side),
				room = if side == 0 then 1 else 0.4,
				steps = {
					Alpha = step * 5 + math.abs(side) / 3,
					Bravo = (20 - step) * 5 + math.abs(side) / 3,
				},
			})
		end
	end

	T.it("spreads them evenly between the bases", function()
		local spots = ObjectiveSpots.find(places, "Alpha", "Bravo")
		if not spots then
			error("nothing found")
		end
		T.equal(math.abs(spots.zones[2].X) <= 15, true)
		T.equal(math.abs(spots.zones[1].X + spots.zones[3].X) <= 15, true)
		T.equal(spots.zones[1].X < -40, true)
		T.equal(spots.flags.Alpha.X < spots.zones[1].X, true)
		T.equal(spots.flags.Bravo.X > spots.zones[3].X, true)
		T.equal(spots.zones[2].Z, 0) -- the open middle of the street
	end)

	T.it("knows which side a place is on", function()
		T.equal(ObjectiveSpots.sideOf(places[2], "Alpha", "Bravo"), "Alpha")
		T.equal(ObjectiveSpots.sideOf(places[#places - 1], "Alpha", "Bravo"), "Bravo")
		T.equal(ObjectiveSpots.sideOf(places[32], "Alpha", "Bravo"), nil)
	end)

	T.it("finds nothing on a map with no room", function()
		T.equal(ObjectiveSpots.find({}, "Alpha", "Bravo"), nil)
		T.equal(ObjectiveSpots.find({ places[1] }, "Alpha", "Bravo"), nil)
	end)
end)

T.describe("What bots go for", function()
	local spots = { V(-100, 0, 0), V(0, 0, 0), V(100, 0, 0) }
	local mine = hold(Zones.new(), { Alpha = 1 }, 7)

	T.it("go to a zone they do not hold rather than a safe one", function()
		local goal = BotGoals.zone({ mine, Zones.new(), Zones.new() }, spots, "Alpha", V(-100, 0, 0), 0)
		T.equal(goal and goal.position.X ~= -100, true)
	end)

	T.it("spread over the zones", function()
		local seen: { [number]: boolean } = {}
		for index = 0, 20 do
			local goal = BotGoals.zone(
				{ Zones.new(), Zones.new(), Zones.new() },
				spots,
				"Alpha",
				V(0, 0, 60),
				index / 21
			)
			if goal then
				seen[goal.position.X] = true
			end
		end
		T.equal(seen[-100] and seen[0] and seen[100], true)
	end)

	local homes = { Alpha = V(-150, 0, 0), Bravo = V(150, 0, 0) }
	local function flagGoal(set: Flags.Set, id: string, seed: number): BotGoals.Goal?
		return BotGoals.flag(set, homes, id, "Alpha", "Bravo", function()
			return V(7, 0, 7)
		end, seed)
	end

	T.it("fetch the flag, or some of them guard their own", function()
		local set = Flags.new({ "Alpha", "Bravo" })
		local far, near = flagGoal(set, "a", 0.9), flagGoal(set, "a", 0.1)
		T.equal(far and far.position.X, 150)
		T.equal(near and near.position.X, -150)
	end)

	T.it("run home with it", function()
		local set = Flags.touch(Flags.new({ "Alpha", "Bravo" }), "Bravo", "a", "Alpha")
		local goal = flagGoal(set, "a", 0.9)
		T.equal(goal and goal.position.X, -150)
		T.equal(goal and goal.urgent, true)
	end)

	T.it("chase a thief and pick up what was dropped", function()
		local stolen = Flags.touch(Flags.new({ "Alpha", "Bravo" }), "Alpha", "b", "Bravo")
		local chase = flagGoal(stolen, "a", 0.1)
		T.equal(chase and chase.position.X, 7)
		local lying = Flags.drop(stolen, "b", V(20, 0, 0), 5)
		local fetch = flagGoal(lying, "a", 0.9)
		T.equal(fetch and fetch.position.X, 20)
	end)
end)

return T.finish()
