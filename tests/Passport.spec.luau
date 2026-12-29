--!strict
-- The city passport: what earns a stamp, what is saved, and the reward for all
-- the cities.

local Career = require("../src/shared/Progression/Career")
local MapChecks = require("./lib/MapChecks")
local Passport = require("../src/shared/Progression/Passport")
local Profile = require("../src/shared/Progression/Profile")
local T = require("./lib/TestKit")

local function match(overrides: { [string]: any }?): Profile.MatchSummary
	local summary: { [string]: any } = {
		mode = "Domination",
		map = "BabAlNahas",
		result = "Win",
		score = 900,
		kills = 6,
		deaths = 5,
		assists = 2,
		headshots = 1,
		secondsPlayed = 300,
		xp = 100,
		at = 1.8e9,
	}
	for key, value in overrides or {} do
		summary[key] = value
	end
	return summary :: any
end

T.describe("Passport cities", function()
	T.it("are every map but the training hall, under the maps' own names", function()
		local listed = 0
		for _, path in MapChecks.PATHS do
			local map = MapChecks.loadMap(path)
			local city = Passport.get(map.id)
			if map.id == "KillHouse" then
				T.equal(city, nil)
			else
				assert(city, `{map.id} has no passport page`)
				T.equal(city.map, map.displayName)
				listed += 1
			end
		end
		T.equal(listed, #Passport.CITIES)
	end)
end)

T.describe("Passport stamps", function()
	T.it("come from winning on a city map, and say which number this is", function()
		local once, first = Career.finishMatch(Profile.default(), match())
		assert(first.stamp)
		T.equal(first.stamp.map, "BabAlNahas")
		T.equal(first.stamp.count, 1)
		local twice, second = Career.finishMatch(once, match())
		assert(second.stamp)
		T.equal(second.stamp.count, 2)
		T.equal(twice.stamps.BabAlNahas, 2)
		T.equal(Passport.cities(twice.stamps), 1)
		T.equal(Passport.total(twice.stamps), 2)
	end)

	T.it("are not given for a loss, a draw, an idle win or the Kill House", function()
		for _, overrides in
			{ { result = "Loss" }, { result = "Draw" }, { idle = true }, { map = "KillHouse" } } :: { any }
		do
			local after, grants = Career.finishMatch(Profile.default(), match(overrides))
			T.equal(grants.stamp, nil)
			T.equal(next(after.stamps), nil)
		end
	end)

	T.it("are saved and come back", function()
		local profile = Career.finishMatch(Profile.default(), match())
		local loaded = Profile.fromStored(Profile.toStored(profile))
		assert(loaded)
		T.equal(loaded.stamps.BabAlNahas, 1)
	end)

	T.it("start empty on a save from before the passport, which keeps the rest", function()
		local old: any = Profile.toStored((Career.finishMatch(Profile.default(), match())))
		old.schema = 4
		old.stamps = nil
		local loaded, reason = Profile.fromStored(old)
		T.equal(reason, nil)
		assert(loaded)
		T.equal(next(loaded.stamps), nil)
		T.equal(loaded.wins, 1)
		T.equal(loaded.schema, Profile.SCHEMA_VERSION)
	end)

	T.it("are refused when corrupt, and kept for a map that is gone", function()
		for _, bad in { "many", { IronLoop = -1 }, { IronLoop = 1.5 }, { [1] = 2 } } :: { any } do
			local stored: any = Profile.toStored(Profile.default())
			stored.stamps = bad
			T.equal(Profile.fromStored(stored), nil)
		end
		local stored: any = Profile.toStored(Profile.default())
		stored.stamps = { OldMap = 3 }
		local loaded = Profile.fromStored(stored)
		assert(loaded)
		T.equal(loaded.stamps.OldMap, 3)
		T.equal(Passport.total(loaded.stamps), 0)
	end)
end)

T.describe("A full passport", function()
	T.it("gives the Grand Tour skin with the last city, not with repeats", function()
		local profile = Profile.default()
		for index, city in Passport.CITIES do
			if index < #Passport.CITIES then
				profile = Career.finishMatch(profile, match({ map = city.id }))
				profile = Career.finishMatch(profile, match({ map = city.id }))
			end
		end
		T.equal(Career.ownsSkin(profile, "KR7", "GrandTour"), false)
		local last = Passport.CITIES[#Passport.CITIES]
		local full, grants = Career.finishMatch(profile, match({ map = last.id }))
		T.equal(Career.ownsSkin(full, "KR7", "GrandTour"), true)
		T.equal(table.find(grants.items, "Skin:GrandTour") ~= nil, true)
	end)
end)

return T.finish()
