--!strict
-- Career record, sight colours, the two-match gift and level skips: what is
-- saved, what is paid, and what an older save or a leaver keeps.

local Career = require("../src/shared/Progression/Career")
local CareerStats = require("../src/shared/Progression/CareerStats")
local Catalog = require("../src/shared/Cosmetics/Catalog")
local LevelSkips = require("../src/shared/Progression/LevelSkips")
local Profile = require("../src/shared/Progression/Profile")
local Rewards = require("../src/shared/Progression/Rewards")
local T = require("./lib/TestKit")
local Validate = require("../src/shared/Net/Validate")
local Xp = require("../src/shared/Progression/Xp")

local function match(overrides: { [string]: any }?): Profile.MatchSummary
	local summary: { [string]: any } = {
		mode = "TeamDeathmatch",
		map = "ShahiChowk",
		result = "Win",
		score = 1200,
		kills = 9,
		deaths = 4,
		assists = 3,
		headshots = 2,
		secondsPlayed = 300,
		xp = 100,
		at = 1.8e9,
		share = 31,
	}
	for key, value in overrides or {} do
		summary[key] = value
	end
	return summary :: any
end

local function atLevel(level: number, extraXp: number?): Profile.Profile
	return Profile.edit(Profile.default(), function(u)
		for step = 1, level - 1 do
			u.xp += Xp.requiredForLevel(step)
		end
		u.xp += extraXp or 0
		u.rewardedLevel = level
	end)
end

T.describe("Kill/death ratio", function()
	T.it("divides kills by deaths to two places", function()
		T.equal(CareerStats.ratioText(9, 4), "2.25")
		T.equal(CareerStats.ratioText(1, 3), "0.33")
	end)

	T.it("counts no deaths as one, and shows a dash before the first fight", function()
		T.equal(CareerStats.ratioText(7, 0), "7.00")
		T.equal(CareerStats.ratioText(0, 0), "–")
	end)

	T.it("works out a share of the team's score as a whole percent", function()
		T.equal(CareerStats.share(300, 1000), 30)
		T.equal(CareerStats.share(0, 0), 0)
	end)
end)

T.describe("Saved record", function()
	T.it("keeps the last match's result, assists and share through a save", function()
		local saved = Profile.toStored((Career.finishMatch(Profile.default(), match())))
		local loaded = Profile.fromStored(saved) :: Profile.Profile
		local last = loaded.history[1]
		T.equal(last.result, "Win")
		T.equal(last.kills, 9)
		T.equal(last.deaths, 4)
		T.equal(last.assists, 3)
		T.equal(last.headshots, 2)
		T.equal(last.share, 31)
		T.equal(loaded.kills, 9)
	end)

	T.it("still loads a match saved before assists and share were kept", function()
		local saved = Profile.toStored((Career.finishMatch(Profile.default(), match())))
		saved.history[1].assists = nil
		saved.history[1].headshots = nil
		saved.history[1].share = nil
		local loaded, reason = Profile.fromStored(saved)
		T.equal(reason, nil)
		T.equal((loaded :: Profile.Profile).history[1].share, nil)
	end)

	T.it("drops a bad extra field rather than refusing the save", function()
		local saved = Profile.toStored((Career.finishMatch(Profile.default(), match())))
		saved.history[1].share = "lots"
		local loaded, reason = Profile.fromStored(saved)
		T.equal(reason, nil)
		T.equal((loaded :: Profile.Profile).history[1].share, nil)
	end)

	T.it("keeps a leaver's kills and deaths but gives no match, win or XP", function()
		local before = (Career.finishMatch(Profile.default(), match()))
		local after = Profile.bankStats(before, {
			kills = 5,
			deaths = 6,
			assists = 1,
			headshots = 2,
			secondsPlayed = 90,
			weapons = { KR7 = { kills = 5, headshots = 2, shotsFired = 40, shotsHit = 12 } },
		})
		T.equal(after.kills, 14)
		T.equal(after.deaths, 10)
		T.equal(after.weapons.KR7.kills, 5)
		T.equal(after.matches, before.matches)
		T.equal(after.wins, before.wins)
		T.equal(after.xp, before.xp)
		T.equal(#after.history, #before.history)
	end)
end)

T.describe("Two-match gift", function()
	T.it("comes with the second finished match, once, win or lose", function()
		local one, first = Career.finishMatch(Profile.default(), match({ result = "Loss" }))
		T.equal(table.find(first.items, Rewards.THANKS_KEY), nil)
		local two, second = Career.finishMatch(one, match({ result = "Loss" }))
		T.equal(table.find(second.items, Rewards.THANKS_KEY) ~= nil, true)
		local _, third = Career.finishMatch(two, match())
		T.equal(table.find(third.items, Rewards.THANKS_KEY), nil)
		T.equal(Career.equipSkin(two, "KR7", "FirstTour") ~= nil, true)
	end)
end)

T.describe("Sight colours", function()
	T.it("starts red, with every free colour ready to use", function()
		local fresh = Profile.default()
		T.equal(fresh.equipped.sight, "Red")
		local free, paid = 0, 0
		for _, item in Catalog.all() do
			if item.kind == "Sight" then
				if item.source == "Default" then
					free += 1
					T.equal(Career.equipItem(fresh, "Sight", item.id) ~= nil, true)
				else
					paid += 1
					T.equal(item.source, "Shop")
					T.equal((item.price or 0) > 0, true)
					T.equal(Career.equipItem(fresh, "Sight", item.id), nil)
				end
			end
		end
		T.equal(free >= 4, true)
		T.equal(paid, 2)
	end)

	T.it("reads a save from before sight colours as red", function()
		local saved = Profile.toStored(Profile.default())
		saved.equipped.sight = nil
		T.equal((Profile.fromStored(saved) :: Profile.Profile).equipped.sight, "Red")
	end)

	T.it("sells a paid colour once, for its price, and puts it on", function()
		local item = Catalog.get("Sight", "Violet") :: Catalog.Item
		local price = item.price :: number
		local poor = Profile.edit(Profile.default(), function(u)
			u.merits = price - 1
		end)
		T.equal(Career.buyItem(poor, "Sight", "Violet"), nil)
		local rich = Profile.edit(poor, function(u)
			u.merits = price + 5
		end)
		local bought = Career.buyItem(rich, "Sight", "Violet") :: Profile.Profile
		T.equal(bought.merits, 5)
		T.equal(bought.equipped.sight, "Violet")
		T.equal(Career.buyItem(bought, "Sight", "Violet"), nil)
		local loaded = Profile.fromStored(Profile.toStored(bought)) :: Profile.Profile
		T.equal(loaded.equipped.sight, "Violet")
	end)

	T.it("never sells anything that has no price", function()
		local rich = Profile.edit(Profile.default(), function(u)
			u.merits = 1e6
		end)
		T.equal(Career.buyItem(rich, "Skin", "Diamond"), nil)
		T.equal(Career.buyItem(rich, "Sight", "Red"), nil)
		T.equal(Career.buyItem(rich, "Sight", "Nope"), nil)
	end)

	T.it("checks the shape of equip and buy requests", function()
		T.equal(Validate.equipCosmetic("Sight", "Green"), "Sight")
		T.equal(Validate.equipCosmetic("Sight", ""), nil)
		T.equal(Validate.buyCosmetic("Sight", "Violet"), "Sight")
		T.equal(Validate.buyCosmetic("Sight", "bad id!"), nil)
		T.equal(Validate.buyCosmetic(5, "Violet"), nil)
	end)
end)

T.describe("Level skips", function()
	T.it("moves up exactly that many levels and keeps progress into the level", function()
		local before = atLevel(7, 400)
		local after = Career.grantSkip(before, "r1", 5)
		local level, into = Xp.levelFor(after.xp)
		T.equal(level, 12)
		T.equal(into, 400)
	end)

	T.it("pays each level's Merits, items and guns, and never a random crate", function()
		local before = atLevel(18)
		local after, _, grants = Career.grantSkip(before, "r1", 5)
		local known = Rewards.forLevels(18, 23)
		T.equal(known.crates > 0, true)
		T.equal(after.crates, before.crates)
		T.equal(grants.crates, 0)
		T.equal(after.merits, before.merits + known.merits + known.crates * Rewards.CRATE_SWAP_MERITS)
		for _, key in known.items do
			T.equal(Career.owns(after, key), true)
		end
		T.equal(#grants.guns, 10)
		T.equal(after.rewardedLevel, 23)
	end)

	T.it("gives a repeated receipt nothing", function()
		local once = Career.grantSkip(atLevel(3), "r1", 1)
		local twice, repeated = Career.grantSkip(once, "r1", 1)
		T.equal(repeated, true)
		T.equal(twice, once)
	end)

	T.it("pays Merits for levels past the top instead of taking money for nothing", function()
		local after = Career.grantSkip(atLevel(98), "r1", 5)
		T.equal((Xp.levelFor(after.xp)), Xp.MAX_LEVEL)
		local known = Rewards.forLevels(98, 100)
		local owed = known.merits + 2 * Rewards.CRATE_SWAP_MERITS + 3 * LevelSkips.CAPPED_MERITS
		T.equal(after.merits, owed)
	end)

	T.it("says beforehand what a skip gives, and offers none past the top", function()
		local offer = LevelSkips.preview(18, 5) :: LevelSkips.Preview
		T.equal(offer.toLevel, 23)
		T.equal(#offer.guns, 10)
		T.equal(offer.merits, 5 * Rewards.MERITS_PER_LEVEL + 4 * Rewards.CRATE_SWAP_MERITS)
		T.equal(LevelSkips.preview(97, 5), nil)
	end)

	T.it("hides every skip until its product exists", function()
		for _, pack in LevelSkips.available() do
			T.equal(pack.productId ~= nil, true)
		end
		T.equal(LevelSkips.forProduct(1), nil)
	end)
end)

return T.finish()
