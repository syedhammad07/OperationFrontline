--!strict
-- M5 progression (docs/M5_DESIGN.md): a gun per level, weapon levels and
-- attachment unlocks, Merits, purchases granted once, free crates with
-- published odds, camo and career challenges, cosmetics, and the profile's
-- schema-2 upgrade.

local Attachments = require("../src/shared/Weapons/Attachments")
local Career = require("../src/shared/Progression/Career")
local Catalog = require("../src/shared/Cosmetics/Catalog")
local Profile = require("../src/shared/Progression/Profile")
local Registry = require("../src/shared/Weapons/Registry")
local Rewards = require("../src/shared/Progression/Rewards")
local Settings = require("../src/shared/Settings/Settings")
local Unlocks = require("../src/shared/Progression/Unlocks")
local Xp = require("../src/shared/Progression/Xp")
local T = require("./lib/TestKit")

local TYPICAL_MATCH_XP = 2000 -- about 10 kills, a few assists, half the matches won

local function summary(fields: { [string]: any }?): Profile.MatchSummary
	local base: { [string]: any } = {
		mode = "TeamDeathmatch",
		map = "ShahiChowk",
		result = "Loss",
		score = 0,
		kills = 0,
		deaths = 0,
		assists = 0,
		headshots = 0,
		secondsPlayed = 600,
		xp = 0,
		at = 1700000000,
	}
	for key, value in fields or {} do
		base[key] = value
	end
	return base :: any
end

local function xpForLevel(level: number): number
	local total = 0
	for step = 1, level - 1 do
		total += Xp.requiredForLevel(step)
	end
	return total
end

T.describe("Gun unlocks", function()
	T.it("lists every registered gun exactly once, and nothing else", function()
		local seen = 0
		for _, config in Registry.all() do
			T.equal(Unlocks.levelFor(config.id) ~= nil, true)
			seen += 1
		end
		local listed = 0
		for id in Unlocks.WEAPON_LEVELS do
			T.equal(Registry.get(id) ~= nil, true)
			listed += 1
		end
		T.equal(listed, seen)
	end)

	T.it("starts with the default rifle and pistol, then gives two guns per level to 30", function()
		T.equal(#Unlocks.gunsAt(1), 2)
		T.equal(table.find(Unlocks.gunsAt(1), "WardenM5") ~= nil, true)
		T.equal(table.find(Unlocks.gunsAt(1), "P9Service") ~= nil, true)
		for level = 2, Unlocks.LAST_GUN_LEVEL do
			T.equal(#Unlocks.gunsAt(level), 2)
		end
		T.equal(#Unlocks.gunsAt(Unlocks.LAST_GUN_LEVEL + 1), 0)
	end)

	T.it("gives every class a gun by level 9", function()
		local first: { [string]: number } = {}
		for _, config in Registry.all() do
			local level = Unlocks.levelFor(config.id) :: number
			first[config.class] = math.min(first[config.class] or math.huge, level)
		end
		for class, level in first do
			if level > 9 then
				error(`the first {class} comes at level {level}`)
			end
		end
	end)

	T.it("never moves the first twenty guns to a later level (players own them)", function()
		local launch: { [string]: number } = {
			WardenM5 = 1,
			P9Service = 1,
			Vexa9 = 2,
			Breaker12 = 3,
			Kestrel45 = 4,
			Mag44 = 5,
			RidgebackBR = 6,
			CorsairC8 = 7,
			Marshal14 = 8,
			HornetMP = 9,
			KR7 = 10,
			WispPDW = 11,
			Halberd338 = 12,
			Twinbore10 = 13,
			HammerLMG = 14,
			Drover44 = 15,
			Raptor12 = 16,
			Tribune762 = 17,
			KiteB9 = 18,
			Bastion50 = 19,
		}
		for id, level in launch do
			T.equal((Unlocks.levelFor(id) :: number) <= level, true)
		end
	end)

	T.it("keeps every price within one Merit pack", function()
		for _, config in Registry.all() do
			T.equal((Unlocks.meritPrice(config.id) or 0) <= Unlocks.MAX_MERIT_PRICE, true)
		end
		T.equal(Unlocks.meritPrice("Scythe50"), Unlocks.MAX_MERIT_PRICE)
	end)

	T.it("keeps each level to 19 between half a match and a match and a half (pacing)", function()
		for level = 2, 19 do
			local matches = Xp.requiredForLevel(level - 1) / TYPICAL_MATCH_XP
			if matches < 0.4 or matches > 1.5 then
				error(`level {level} takes {matches} matches`)
			end
		end
	end)

	T.it("prices an early unlock at 300 Merits per level and never sells a starter", function()
		T.equal(Unlocks.meritPrice("CorsairC8"), 2100)
		T.equal(Unlocks.meritPrice("Bastion50"), 5700)
		T.equal(Unlocks.meritPrice("WardenM5"), nil)
	end)
end)

T.describe("Weapon levels", function()
	T.it("reaches level 2 after 4 kills and level 30 after about 520", function()
		T.equal((Unlocks.weaponLevelFor(Unlocks.weaponXp(3, 0))), 1)
		T.equal((Unlocks.weaponLevelFor(Unlocks.weaponXp(4, 0))), 2)
		T.equal((Unlocks.weaponLevelFor(Unlocks.weaponXp(500, 0))) < 30, true)
		T.equal((Unlocks.weaponLevelFor(Unlocks.weaponXp(530, 0))), 30)
	end)

	T.it("counts a headshot kill for more", function()
		T.equal(Unlocks.weaponXp(1, 1) > Unlocks.weaponXp(1, 0), true)
	end)

	T.it("unlocks every attachment somewhere between weapon level 1 and 30", function()
		for _, attachment in Attachments.all() do
			T.equal(Unlocks.isAttachmentUnlocked(30, attachment.id), true)
		end
		T.equal(Unlocks.isAttachmentUnlocked(1, "Suppressor"), false)
		T.equal(Unlocks.isAttachmentUnlocked(15, "Suppressor"), true)
	end)

	T.it("gives every gun at least one attachment by weapon level 5", function()
		for _, base in Registry.all() do
			local early = 0
			for _, list in Attachments.allowedFor(base) do
				for _, attachment in list do
					if attachment.unlockLevel <= 5 then
						early += 1
					end
				end
			end
			if early == 0 then
				error(`{base.id} has nothing to unlock early`)
			end
		end
	end)

	T.it("filters a profile's attachment choice down to what its weapon level allows", function()
		local profile = Profile.default()
		T.equal(#Career.allowedAttachments(profile, "WardenM5", { "RedDot", "Suppressor" }), 0)
		local practised = Career.devGrant(profile, 0, 0, "WardenM5", 200)
		local allowed = Career.allowedAttachments(practised, "WardenM5", { "RedDot", "Suppressor" })
		T.equal(#allowed, 2)
	end)
end)

T.describe("Finishing a match", function()
	T.it("pays Merits from match XP and a crate every third match", function()
		local profile = Profile.default()
		local grants
		for _ = 1, 3 do
			profile, grants = Career.finishMatch(profile, summary({ xp = 500 }))
		end
		T.equal(profile.merits >= 150, true)
		T.equal(profile.crates, 1)
		T.equal(profile.crateProgress, 0)
		T.equal(grants.crates, 1)
	end)

	T.it("unlocks the next guns as levels are gained", function()
		local profile, grants = Career.finishMatch(Profile.default(), summary({ xp = xpForLevel(4) }))
		T.equal(Career.level(profile), 4)
		T.equal(#grants.guns, 6)
		T.equal(Career.canUseWeapon(profile, "Kestrel45"), true)
		T.equal(Career.canUseWeapon(profile, "Mag44"), false)
	end)

	T.it("gives a crate and the level item at level 20 but not before", function()
		local at19 = Career.finishMatch(Profile.default(), summary({ xp = xpForLevel(19) }))
		local cratesBefore = at19.crates
		local at20, grants = Career.finishMatch(at19, summary({ xp = Xp.requiredForLevel(19) }))
		T.equal(Career.level(at20), 20)
		T.equal(at20.crates > cratesBefore, true)
		T.equal(table.find(grants.items, "Skin:DesertHaze") ~= nil, true)
	end)

	T.it("adds per-gun kills and earns that gun's camo, for that gun only", function()
		local profile, grants = Career.finishMatch(
			Profile.default(),
			summary({
				kills = 12,
				weapons = { KR7 = { kills = 12, headshots = 2, shotsFired = 80, shotsHit = 30 } },
			})
		)
		T.equal(Profile.weapon(profile, "KR7").kills, 12)
		T.equal(table.find(grants.items, "Skin:Ash@KR7") ~= nil, true)
		T.equal(Career.ownsSkin(profile, "KR7", "Ash"), true)
		T.equal(Career.ownsSkin(profile, "WardenM5", "Ash"), false)
	end)

	T.it("counts an accurate match only with enough shots on target", function()
		local accurate = Career.finishMatch(Profile.default(), summary({ shotsFired = 60, shotsHit = 30 }))
		T.equal(accurate.accurateMatches, 1)
		local few = Career.finishMatch(Profile.default(), summary({ shotsFired = 10, shotsHit = 10 }))
		T.equal(few.accurateMatches, 0)
	end)

	T.it("gives the career outfit at 100 kills", function()
		local profile = Career.finishMatch(Profile.default(), summary({ kills = 100 }))
		T.equal(Career.ownsOutfit(profile, "Field"), true)
	end)

	T.it("never pays the same level twice", function()
		local first = Career.finishMatch(Profile.default(), summary({ xp = xpForLevel(5) }))
		local _, again = Career.finishMatch(first, summary({ xp = 0 }))
		T.equal(#again.guns, 0)
		T.equal(again.levelsGained, 0)
	end)
end)

T.describe("Merits and purchases", function()
	T.it("unlocks a gun early for its price and refuses without enough Merits", function()
		local poor = Profile.default()
		local refused, reason = Career.unlockWeapon(poor, "CorsairC8")
		T.equal(refused, nil)
		T.equal(reason ~= nil, true)
		local rich = Career.devGrant(poor, 0, 5000)
		local bought = Career.unlockWeapon(rich, "CorsairC8") :: Profile.Profile
		T.equal(bought.merits, 2900)
		T.equal(Career.canUseWeapon(bought, "CorsairC8"), true)
		T.equal(Career.unlockWeapon(bought, "CorsairC8"), nil) -- already unlocked
	end)

	T.it("grants a purchase once however often Roblox retries it", function()
		local first, already = Career.grantPurchase(Profile.default(), "receipt-1", 1000)
		T.equal(already, false)
		T.equal(first.merits, 1000)
		local second, again = Career.grantPurchase(first, "receipt-1", 1000)
		T.equal(again, true)
		T.equal(second.merits, 1000)
	end)

	T.it("keeps only the newest purchase ids", function()
		local profile = Profile.default()
		for index = 1, Profile.RECEIPT_LIMIT + 5 do
			profile = (Career.grantPurchase(profile, `r{index}`, 1))
		end
		T.equal(#profile.receipts, Profile.RECEIPT_LIMIT)
		T.equal(profile.receipts[#profile.receipts], `r{Profile.RECEIPT_LIMIT + 5}`)
	end)
end)

T.describe("Supply crates", function()
	T.it("publishes odds that add to 100%", function()
		local total = 0
		for _, entry in Rewards.CRATE_ODDS do
			total += entry.percent
			T.equal(#Rewards.cratePool(entry.rarity) > 0, true)
		end
		T.equal(total, 100)
	end)

	T.it("maps rolls onto rarities by the odds", function()
		T.equal(Rewards.rarityFor(0), "Common")
		T.equal(Rewards.rarityFor(0.599), "Common")
		T.equal(Rewards.rarityFor(0.6), "Rare")
		T.equal(Rewards.rarityFor(0.979), "Epic")
		T.equal(Rewards.rarityFor(0.99), "Legendary")
	end)

	T.it("needs a crate to open one", function()
		T.equal(Career.openCrate(Profile.default(), 0, 0), nil)
	end)

	T.it("gives an item, then pays Merits for the same item again", function()
		local profile = Profile.edit(Profile.default(), function(u)
			u.crates = 2
		end)
		local opened, result = Career.openCrate(profile, 0, 0)
		assert(opened and result)
		T.equal(result.duplicate, false)
		T.equal(Career.owns(opened, result.item), true)
		local again, second = Career.openCrate(opened, 0, 0)
		assert(again and second)
		T.equal(second.duplicate, true)
		T.equal(again.merits, Rewards.DUPLICATE_MERITS.Common)
		T.equal(again.crates, 0)
	end)
end)

T.describe("Cosmetics", function()
	T.it("names only cosmetics that exist in every reward table", function()
		for _, keys in Rewards.LEVEL_ITEMS do
			for _, key in keys do
				local kind, id = Catalog.parseKey(key)
				T.equal(kind ~= nil and Catalog.get(kind :: any, id :: string) ~= nil, true)
			end
		end
		for _, challenge in Rewards.CAMO do
			T.equal(Catalog.get("Skin", challenge.item) ~= nil, true)
		end
		for _, challenge in Rewards.CAREER do
			T.equal(Catalog.get(challenge.kind or "Outfit", challenge.item) ~= nil, true)
		end
	end)

	T.it("starts everyone in the default outfit", function()
		local profile = Profile.default()
		T.equal(profile.equipped.outfit, Catalog.DEFAULT_OUTFIT)
		T.equal(Career.ownsOutfit(profile, Catalog.DEFAULT_OUTFIT), true)
	end)

	T.it("refuses to equip what isn't owned", function()
		T.equal(Career.equipSkin(Profile.default(), "KR7", "Ash"), nil)
		T.equal(Career.equipOutfit(Profile.default(), "Elite"), nil)
	end)

	T.it("equips an owned camo on its gun and clears it again", function()
		local profile = Career.devGrant(Profile.default(), 0, 0, "KR7", 10)
		local skinned = Career.equipSkin(profile, "KR7", "Ash") :: Profile.Profile
		T.equal(skinned.equipped.skins.KR7, "Ash")
		T.equal(Career.equipSkin(profile, "WardenM5", "Ash"), nil)
		local plain = Career.equipSkin(skinned, "KR7", nil) :: Profile.Profile
		T.equal(plain.equipped.skins.KR7, nil)
	end)

	T.it("reads ownership keys back", function()
		local kind, id, weaponId = Catalog.parseKey("Skin:Ash@KR7")
		T.equal(kind, "Skin")
		T.equal(id, "Ash")
		T.equal(weaponId, "KR7")
		T.equal((Catalog.parseKey("Hat:Thing")), nil)
	end)
end)

T.describe("Profile schema 2", function()
	T.it("upgrades a schema-1 save without paying old levels again", function()
		local v1 = { schema = 1, xp = xpForLevel(7), kills = 40, history = {} }
		local loaded, reason = Profile.fromStored(v1)
		T.equal(reason, nil)
		assert(loaded)
		T.equal(loaded.schema, Profile.SCHEMA_VERSION)
		T.equal(loaded.kills, 40)
		T.equal(loaded.rewardedLevel, 7)
		T.equal(loaded.merits, 0)
		T.equal(Career.ownsOutfit(loaded, "Recruit"), true)
		local _, grants = Career.finishMatch(loaded, summary({ xp = 0 }))
		T.equal(#grants.guns, 0)
	end)

	T.it("round-trips every new field through the data store form", function()
		local profile = Career.finishMatch(
			Profile.default(),
			summary({
				xp = 3000,
				kills = 15,
				weapons = { KR7 = { kills = 15, headshots = 4, shotsFired = 90, shotsHit = 40 } },
			})
		)
		profile = (Career.grantPurchase(profile, "receipt-9", 500))
		profile = Career.equipSkin(profile, "KR7", "Ash") :: Profile.Profile
		profile = Career.saveLoadout(profile, "KR7", "P9Service", { KR7 = { "RedDot" } })
		local loaded, reason = Profile.fromStored(Profile.toStored(profile))
		T.equal(reason, nil)
		assert(loaded)
		T.equal(loaded.merits, profile.merits)
		T.equal(Profile.weapon(loaded, "KR7").headshots, 4)
		T.equal(loaded.equipped.skins.KR7, "Ash")
		T.equal((loaded.loadout :: Profile.SavedLoadout).attachments.KR7[1], "RedDot")
		T.equal(loaded.receipts[1], "receipt-9")
		T.equal(#loaded.owned, #profile.owned)
		T.equal(loaded.rewardedLevel, profile.rewardedLevel)
	end)

	T.it("refuses corrupt schema-2 fields instead of dropping them", function()
		local _, badWeapon = Profile.fromStored({ schema = 2, weapons = { KR7 = { kills = -1 } } })
		T.equal(badWeapon ~= nil, true)
		local _, badOwned = Profile.fromStored({ schema = 2, owned = { "not a key" } })
		T.equal(badOwned ~= nil, true)
		local _, badLoadout = Profile.fromStored({ schema = 2, loadout = { primary = 5 } })
		T.equal(badLoadout ~= nil, true)
		local _, badReceipts = Profile.fromStored({ schema = 2, receipts = "abc" })
		T.equal(badReceipts ~= nil, true)
	end)

	T.it("never changes a profile it was given", function()
		local profile = Profile.default()
		Career.finishMatch(profile, summary({ xp = 5000, kills = 3 }))
		T.equal(profile.xp, 0)
		T.equal(table.isfrozen(profile), true)
	end)
end)

T.describe("Profile schema 3 (M6)", function()
	T.it("upgrades a schema-2 save: starter card and title owned and equipped, default settings", function()
		local v2 = {
			schema = 2,
			xp = 0,
			owned = { "Outfit:Recruit", "Skin:Ash@KR7" },
			equipped = { outfit = "Recruit", skins = { KR7 = "Ash" } },
		}
		local loaded, reason = Profile.fromStored(v2)
		T.equal(reason, nil)
		assert(loaded)
		T.equal(loaded.equipped.card, Catalog.DEFAULT_CARD)
		T.equal(loaded.equipped.title, Catalog.DEFAULT_TITLE)
		T.equal(loaded.equipped.killEffect, "")
		T.equal(loaded.equipped.charm, "")
		T.equal(Career.owns(loaded, "Card:Recruit"), true)
		T.equal(Career.owns(loaded, "Title:Recruit"), true)
		T.equal(Career.owns(loaded, "Skin:Ash@KR7"), true)
		T.equal(loaded.settings.master, Settings.default().master)
	end)

	T.it("round-trips equipped items and settings", function()
		local profile = Profile.edit(Profile.default(), function(u)
			table.insert(u.owned, "KillEffect:Sparks")
			u.equipped.killEffect = "Sparks"
			u.settings = Settings.with(u.settings, "theme", "Violet")
		end)
		local loaded = Profile.fromStored(Profile.toStored(profile)) :: Profile.Profile
		T.equal(loaded.equipped.killEffect, "Sparks")
		T.equal(loaded.settings.theme, "Violet")
	end)

	T.it("keeps a profile whose settings are garbage, with default settings", function()
		local stored = Profile.toStored(Profile.default())
		stored.settings = { master = "loud", theme = "Neon", extra = true }
		local loaded, reason = Profile.fromStored(stored)
		T.equal(reason, nil)
		assert(loaded)
		T.equal(loaded.settings.master, Settings.default().master)
		T.equal(loaded.settings.theme, "Amber")
	end)

	T.it("refuses a corrupt equipped card instead of dropping it", function()
		local stored = Profile.toStored(Profile.default())
		stored.equipped.card = "bad card!"
		local loaded = Profile.fromStored(stored)
		T.equal(loaded, nil)
	end)
end)

T.describe("Cards, titles, kill effects and charms (M6)", function()
	T.it("equips only owned items, and takes off effects and charms but not cards", function()
		local profile = Profile.default()
		T.equal(Career.equipItem(profile, "Card", "Dawn"), nil)
		T.equal(Career.equipItem(profile, "Card", ""), nil)
		local owned = Profile.edit(profile, function(u)
			table.insert(u.owned, "Card:Dawn")
			table.insert(u.owned, "Charm:Die")
		end)
		local carded = Career.equipItem(owned, "Card", "Dawn") :: Profile.Profile
		T.equal(carded.equipped.card, "Dawn")
		local charmed = Career.equipItem(carded, "Charm", "Die") :: Profile.Profile
		T.equal(charmed.equipped.charm, "Die")
		local bare = Career.equipItem(charmed, "Charm", "") :: Profile.Profile
		T.equal(bare.equipped.charm, "")
		T.equal(Career.equipItem(owned, "Skin", "Ash"), nil)
	end)

	T.it("gives a new player something at most levels below 20", function()
		local rewarded = 0
		for level = 2, 19 do
			if Rewards.LEVEL_ITEMS[level] then
				rewarded += 1
			end
		end
		T.equal(rewarded >= 15, true)
		local _, grants = Career.finishMatch(Profile.default(), summary({ xp = xpForLevel(5) }))
		local got: { [string]: boolean } = {}
		for _, key in grants.items do
			got[key] = true
		end
		T.equal(got["Title:Private"] and got["Card:Dawn"] and got["KillEffect:Sparks"], true)
	end)

	T.it("gives career cards and titles from their challenges", function()
		local profile = Profile.edit(Profile.default(), function(u)
			u.kills = 499
		end)
		local before = Career.finishMatch(profile, summary({ kills = 0 }))
		T.equal(Career.owns(before, "Title:Unstoppable"), false)
		T.equal(Career.owns(before, "Card:Centurion"), true)
		local after = Career.finishMatch(profile, summary({ kills = 1 }))
		T.equal(Career.owns(after, "Title:Unstoppable"), true)
	end)

	T.it("puts every new kind in the crate pool", function()
		local kinds: { [string]: boolean } = {}
		for _, rarity in Catalog.RARITIES do
			for _, key in Rewards.cratePool(rarity) do
				kinds[(Catalog.parseKey(key))] = true
			end
		end
		T.equal(kinds.Card and kinds.Title and kinds.KillEffect and kinds.Charm, true)
	end)

	T.it("uses only the styles each kind knows how to draw", function()
		for _, item in Catalog.all() do
			if item.kind == "Card" then
				T.equal(table.find(Catalog.CARD_PATTERNS, item.style) ~= nil, true)
			elseif item.kind == "KillEffect" then
				T.equal(table.find(Catalog.EFFECT_STYLES, item.style) ~= nil, true)
			elseif item.kind == "Charm" then
				T.equal(table.find(Catalog.CHARM_SHAPES, item.style) ~= nil, true)
			end
		end
	end)
end)

return T.finish()
