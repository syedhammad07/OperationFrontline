--!strict
-- Daily missions and the first-win bonus: the same three for everyone each
-- day, paid once, reset at midnight, and nothing for standing still.

local Career = require("../src/shared/Progression/Career")
local Missions = require("../src/shared/Progression/Missions")
local Profile = require("../src/shared/Progression/Profile")
local T = require("./lib/TestKit")

local DAY = 20500
local AT = DAY * 86400 + 3600

local function tally(fields: { [string]: any }?): Missions.Tally
	local base: { [string]: any } =
		{ kills = 0, headshots = 0, assists = 0, secondsPlayed = 600, won = false }
	for key, value in fields or {} do
		base[key] = value
	end
	return base :: any
end

T.describe("Daily missions", function()
	T.it("gives three a day, never two that count the same thing", function()
		for day = DAY, DAY + 60 do
			local list = Missions.forDay(day)
			T.equal(#list, Missions.PER_DAY)
			local stats = {}
			for _, item in list do
				T.equal(stats[item.stat], nil)
				stats[item.stat] = true
			end
		end
	end)

	T.it("changes from one day to the next, and uses every mission", function()
		local seen, last = {}, ""
		for day = DAY, DAY + 60 do
			local key = ""
			for _, item in Missions.forDay(day) do
				seen[item.id] = true
				key ..= item.id
			end
			T.equal(key ~= last, true)
			last = key
		end
		for _, list in Missions.TIERS do
			for _, item in list do
				T.equal(seen[item.id], true)
			end
		end
	end)

	T.it("pays each mission once, however much more is done", function()
		local huge = tally({ kills = 99, headshots = 99, assists = 99, secondsPlayed = 9000, won = true })
		local state, total, done = Missions.new(), 0, 0
		for _ = 1, 10 do
			local earned
			state, earned = Missions.advance(state, DAY, huge)
			total += earned.merits
			done += #earned.done
		end
		local expected = Missions.FIRST_WIN_MERITS
		for _, item in Missions.forDay(DAY) do
			expected += item.merits
		end
		T.equal(done, 3)
		T.equal(total, expected)
	end)

	T.it("starts again the next day, with a new first win", function()
		local state = Missions.advance(Missions.new(), DAY, tally({ won = true, kills = 3 }))
		T.equal(state.firstWinDay, DAY)
		local fresh = Missions.onDay(state, DAY + 1)
		T.equal(fresh.progress[1] + fresh.progress[2] + fresh.progress[3], 0)
		local _, earned = Missions.advance(state, DAY + 1, tally({ won = true }))
		T.equal(earned.firstWin, true)
	end)

	T.it("counts no match and no win for someone who hardly played", function()
		local _, earned = Missions.advance(Missions.new(), DAY, tally({ won = true, secondsPlayed = 30 }))
		T.equal(earned.firstWin, false)
	end)

	T.it("ignores a late result from before the reset", function()
		local state = Missions.advance(Missions.new(), DAY, tally({ kills = 5 }))
		local after, earned = Missions.advance(state, DAY - 1, tally({ kills = 99, won = true }))
		T.equal(after, state)
		T.equal(earned.merits, 0)
	end)

	T.it("knows how long is left", function()
		T.equal(Missions.dayOf(AT), DAY)
		T.equal(Missions.secondsLeft(AT), 86400 - 3600)
	end)
end)

T.describe("Missions in the profile (schema 4)", function()
	local summary = {
		mode = "FreeForAll",
		map = "JadeHarbour",
		result = "Win",
		score = 0,
		kills = 60,
		deaths = 0,
		assists = 0,
		headshots = 20,
		secondsPlayed = 1500,
		xp = 1000,
		at = AT,
	}

	T.it("pays with the match and saves", function()
		local before = Profile.default()
		local after, grants = Career.finishMatch(before, summary :: any)
		T.equal(grants.firstWin, true)
		T.equal(#grants.missions > 0, true)
		T.equal(after.merits - before.merits, grants.merits)
		local loaded, reason = Profile.fromStored(Profile.toStored(after))
		T.equal(reason, nil)
		T.equal((loaded :: Profile.Profile).missions.firstWinDay, DAY)
	end)

	T.it("upgrades a schema-3 save, keeping everything in it", function()
		local v3 = Profile.toStored(Profile.edit(Profile.default(), function(u)
			u.xp = 12345
			u.merits = 678
			table.insert(u.purchased, "KR7")
		end))
		v3.schema = 3
		v3.missions = nil
		local loaded, reason = Profile.fromStored(v3)
		T.equal(reason, nil)
		assert(loaded)
		T.equal(loaded.schema, Profile.SCHEMA_VERSION)
		T.equal(loaded.xp, 12345)
		T.equal(loaded.merits, 678)
		T.equal(loaded.purchased[1], "KR7")
		T.equal(loaded.missions.day, 0)
	end)

	T.it("refuses corrupt mission data instead of dropping it", function()
		for _, bad in
			{ "x", { day = -1 }, { day = 1, progress = { "a" } }, { day = 1, progress = { 1, 2, 3, 4 } } } :: { any }
		do
			local stored = Profile.toStored(Profile.default())
			stored.missions = bad
			T.equal(Profile.fromStored(stored), nil)
		end
	end)
end)

return T.finish()
