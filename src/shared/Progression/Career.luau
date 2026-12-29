--!strict
-- The progression rules applied to a profile (docs/M5_DESIGN.md): finishing a
-- match pays Merits, crate progress, level rewards and challenge cosmetics;
-- Merits unlock guns early; purchases are granted once per receipt; crates
-- open into cosmetics; equipping checks ownership. Pure: the server calls
-- these and saves the result, the client calls the read-only checks to show
-- locks, and the tests call all of it.

local Catalog = require("../Cosmetics/Catalog")
local Soldier = require("../Cosmetics/Soldier")
local LevelSkips = require("./LevelSkips")
local Missions = require("./Missions")
local Passport = require("./Passport")
local Profile = require("./Profile")
local Rewards = require("./Rewards")
local Unlocks = require("./Unlocks")
local Xp = require("./Xp")

local Career = {}

export type Grants = {
	levelsGained: number,
	merits: number,
	crates: number,
	items: { string }, -- ownership keys newly owned
	guns: { string }, -- guns newly unlocked by level
	missions: { string }, -- texts of the daily missions just completed
	firstWin: boolean, -- the first win of the day
	stamp: { map: string, count: number }?, -- a passport stamp, and how many of that city now
}

export type CrateResult = {
	item: string, -- ownership key
	rarity: Catalog.Rarity,
	duplicate: boolean,
	merits: number, -- paid instead of a duplicate
}

local function noGrants(): Grants
	return { levelsGained = 0, merits = 0, crates = 0, items = {}, guns = {}, missions = {}, firstWin = false }
end

-- Read-only checks ----------------------------------------------------------

function Career.level(profile: Profile.Profile): number
	return (Xp.levelFor(profile.xp))
end

function Career.weaponXp(profile: Profile.Profile, weaponId: string): number
	local stats = Profile.weapon(profile, weaponId)
	return Unlocks.weaponXp(stats.kills, stats.headshots)
end

function Career.weaponLevel(profile: Profile.Profile, weaponId: string): number
	return (Unlocks.weaponLevelFor(Career.weaponXp(profile, weaponId)))
end

function Career.canUseWeapon(profile: Profile.Profile, weaponId: string): boolean
	return Unlocks.isWeaponUnlocked(Career.level(profile), profile.purchased, weaponId)
end

-- The ids in `ids` this profile has unlocked on this gun, in order.
function Career.allowedAttachments(profile: Profile.Profile, weaponId: string, ids: { string }): { string }
	local level = Career.weaponLevel(profile, weaponId)
	local out = {}
	for _, id in ids do
		if Unlocks.isAttachmentUnlocked(level, id) then
			table.insert(out, id)
		end
	end
	return out
end

function Career.owns(profile: Profile.Profile, key: string): boolean
	if table.find(profile.owned, key) then
		return true
	end
	local kind, id, weaponId = Catalog.parseKey(key)
	local item = if kind and id and not weaponId then Catalog.get(kind, id) else nil
	return item ~= nil and item.source == "Default" -- everyone's, so not saved
end

function Career.ownsSkin(profile: Profile.Profile, weaponId: string, skinId: string): boolean
	return Career.owns(profile, Catalog.key("Skin", skinId))
		or Career.owns(profile, Catalog.key("Skin", skinId, weaponId))
end

function Career.ownsOutfit(profile: Profile.Profile, outfitId: string): boolean
	return Career.owns(profile, Catalog.key("Outfit", outfitId))
end

-- Rewards -------------------------------------------------------------------

local function addOwned(updated: any, key: string, grants: Grants)
	if not table.find(updated.owned, key) then
		table.insert(updated.owned, key)
		table.insert(grants.items, key)
	end
end

-- `paid`: these levels were bought, so a crate becomes Merits (LevelSkips).
local function grantLevels(updated: any, grants: Grants, paid: boolean?)
	local level = Xp.levelFor(updated.xp)
	for _, key in Rewards.itemsUpTo(math.min(level, updated.rewardedLevel)) do
		addOwned(updated, key, grants)
	end
	if level <= updated.rewardedLevel then
		return
	end
	local earned = Rewards.forLevels(updated.rewardedLevel, level)
	if paid then
		earned.merits += earned.crates * Rewards.CRATE_SWAP_MERITS
		earned.crates = 0
	end
	updated.merits += earned.merits
	updated.crates += earned.crates
	grants.merits += earned.merits
	grants.crates += earned.crates
	grants.levelsGained += level - updated.rewardedLevel
	for _, key in earned.items do
		addOwned(updated, key, grants)
	end
	for gained = updated.rewardedLevel + 1, level do
		for _, id in Unlocks.gunsAt(gained) do
			table.insert(grants.guns, id)
		end
	end
	updated.rewardedLevel = level
end

local function grantChallenges(updated: any, grants: Grants)
	local weaponIds = {}
	for weaponId in updated.weapons do
		table.insert(weaponIds, weaponId)
	end
	table.sort(weaponIds)
	for _, weaponId in weaponIds do
		local stats = updated.weapons[weaponId]
		for _, challenge in Rewards.CAMO do
			if Rewards.met(challenge.goal, stats) then
				addOwned(updated, Catalog.key("Skin", challenge.item, weaponId), grants)
			end
		end
	end
	local career = {
		kills = updated.kills,
		headshots = updated.headshots,
		wins = updated.wins,
		accurateMatches = updated.accurateMatches,
		matches = updated.matches,
		cities = Passport.cities(updated.stamps),
	}
	for _, challenge in Rewards.CAREER do
		if Rewards.met(challenge.goal, career) then
			addOwned(updated, Catalog.key(challenge.kind or "Outfit", challenge.item), grants)
		end
	end
end

local function grantAll(updated: any, grants: Grants)
	grantLevels(updated, grants)
	grantChallenges(updated, grants)
end

-- Daily missions and the first win of the day, by when the match ended.
local function grantMissions(updated: any, summary: Profile.MatchSummary, grants: Grants)
	local state, earned = Missions.advance(updated.missions, Missions.dayOf(summary.at), {
		kills = summary.kills,
		headshots = summary.headshots,
		assists = summary.assists,
		secondsPlayed = summary.secondsPlayed,
		won = summary.result == "Win",
	})
	updated.missions = state
	updated.merits += earned.merits
	grants.merits += earned.merits
	grants.firstWin = earned.firstWin
	for _, item in earned.done do
		table.insert(grants.missions, item.text)
	end
end

-- Adds a finished match and everything it earns.
function Career.finishMatch(
	profile: Profile.Profile,
	summary: Profile.MatchSummary
): (Profile.Profile, Grants)
	local grants = noGrants()
	local afterMatch = Profile.applyMatch(profile, summary)
	local updated = Profile.edit(afterMatch, function(u)
		local stamps = u.stamps[summary.map] or 0
		if stamps > (profile.stamps[summary.map] or 0) then
			grants.stamp = { map = summary.map, count = stamps }
		end
		local merits = Rewards.meritsForMatch(summary.xp)
		u.merits += merits
		grants.merits += merits
		u.crateProgress += 1
		if u.crateProgress >= Rewards.MATCHES_PER_CRATE then
			u.crateProgress -= Rewards.MATCHES_PER_CRATE
			u.crates += 1
			grants.crates += 1
		end
		if Rewards.isAccurate(summary.shotsFired or 0, summary.shotsHit or 0) then
			u.accurateMatches += 1
		end
		grantMissions(u, summary, grants)
		grantAll(u, grants)
	end)
	return updated, grants
end

-- Studio-only test grants (docs/M5_DESIGN.md, Testing in Studio). The server
-- refuses to call this outside Studio.
function Career.devGrant(
	profile: Profile.Profile,
	xp: number,
	merits: number,
	weaponId: string?,
	kills: number?
): (Profile.Profile, Grants)
	local grants = noGrants()
	local updated = Profile.edit(profile, function(u)
		u.xp += math.max(0, xp)
		u.merits += math.max(0, merits)
		if weaponId and kills and kills > 0 then
			local stats = u.weapons[weaponId] or { kills = 0, headshots = 0, shotsFired = 0, shotsHit = 0 }
			stats.kills += kills
			u.weapons[weaponId] = stats
		end
		grantAll(u, grants)
	end)
	return updated, grants
end

-- Spending and buying -------------------------------------------------------

-- Unlocks a gun before its level for Merits. Returns nil and a reason when it
-- can't: unknown gun, already usable, or too few Merits.
function Career.unlockWeapon(profile: Profile.Profile, weaponId: string): (Profile.Profile?, string?)
	local price = Unlocks.meritPrice(weaponId)
	if not price then
		return nil, "that gun can't be unlocked with Merits"
	end
	if Career.canUseWeapon(profile, weaponId) then
		return nil, "already unlocked"
	end
	if profile.merits < price then
		return nil, `needs {price} Merits`
	end
	return Profile.edit(profile, function(u)
		u.merits -= price
		table.insert(u.purchased, weaponId)
	end),
		nil
end

-- Buys a cosmetic that has a Merit price, and puts it on. Returns nil and a
-- reason when it can't: not for sale, already owned, or too few Merits.
function Career.buyItem(profile: Profile.Profile, kind: Catalog.Kind, id: string): (Profile.Profile?, string?)
	local item = Catalog.get(kind, id)
	local price = if item and item.source == "Shop" then item.price else nil
	if not price then
		return nil, "that isn't for sale"
	end
	local key = Catalog.key(kind, id)
	if Career.owns(profile, key) then
		return nil, "you already own that"
	end
	if profile.merits < price then
		return nil, `needs {price} Merits`
	end
	local bought = Profile.edit(profile, function(u)
		u.merits -= price
		table.insert(u.owned, key)
	end)
	return Career.equipItem(bought, kind, id) or bought, nil
end

local function keepReceipt(updated: any, receiptId: string)
	table.insert(updated.receipts, receiptId)
	while #updated.receipts > Profile.RECEIPT_LIMIT do
		table.remove(updated.receipts, 1)
	end
end

-- Grants a Merit pack once per purchase id. The second value is true when the
-- purchase was already granted (Roblox retries until told it went through).
function Career.grantPurchase(
	profile: Profile.Profile,
	receiptId: string,
	merits: number
): (Profile.Profile, boolean)
	if table.find(profile.receipts, receiptId) then
		return profile, true
	end
	return Profile.edit(profile, function(u)
		u.merits += merits
		keepReceipt(u, receiptId)
	end), false
end

-- Moves a player up `levels` levels, once per purchase id, keeping their
-- progress into the level. Pays what those levels pay, with Merits for crates.
-- Levels past the top are paid as Merits. The second value is true for a repeat.
function Career.grantSkip(
	profile: Profile.Profile,
	receiptId: string,
	levels: number
): (Profile.Profile, boolean, Grants)
	local grants = noGrants()
	if table.find(profile.receipts, receiptId) then
		return profile, true, grants
	end
	local updated = Profile.edit(profile, function(u)
		grantLevels(u, grants) -- anything already earned is paid as earned
		for _ = 1, levels do
			local level = Xp.levelFor(u.xp)
			if level >= Xp.MAX_LEVEL then
				u.merits += LevelSkips.CAPPED_MERITS
				grants.merits += LevelSkips.CAPPED_MERITS
			else
				u.xp += Xp.requiredForLevel(level)
			end
		end
		grantLevels(u, grants, true)
		keepReceipt(u, receiptId)
	end)
	return updated, false, grants
end

-- Opens one crate with two rolls in [0, 1): one picks the rarity by the
-- published odds, the other the item within it. A duplicate pays Merits.
function Career.openCrate(
	profile: Profile.Profile,
	rarityRoll: number,
	itemRoll: number
): (Profile.Profile?, CrateResult?)
	if profile.crates < 1 then
		return nil, nil
	end
	local rarity = Rewards.rarityFor(rarityRoll)
	local pool = Rewards.cratePool(rarity)
	if #pool == 0 then
		return nil, nil
	end
	local key = pool[math.clamp(math.floor(itemRoll * #pool) + 1, 1, #pool)]
	local duplicate = Career.owns(profile, key)
	local merits = if duplicate then Rewards.DUPLICATE_MERITS[rarity] else 0
	local updated = Profile.edit(profile, function(u)
		u.crates -= 1
		u.merits += merits
		if not duplicate then
			table.insert(u.owned, key)
		end
	end)
	return updated, { item = key, rarity = rarity, duplicate = duplicate, merits = merits }
end

-- Equipping and the saved loadout ------------------------------------------

-- The equipped field for each kind Career.equipItem handles.
local EQUIP_FIELDS: { [string]: string } = {
	Card = "card",
	Title = "title",
	KillEffect = "killEffect",
	Charm = "charm",
	Headgear = "headgear",
	Sight = "sight",
}

-- Puts an owned skin on a gun; nil skinId goes back to the plain finish.
function Career.equipSkin(profile: Profile.Profile, weaponId: string, skinId: string?): Profile.Profile?
	if skinId and (not Catalog.get("Skin", skinId) or not Career.ownsSkin(profile, weaponId, skinId)) then
		return nil
	end
	return Profile.edit(profile, function(u)
		u.equipped.skins[weaponId] = skinId
	end)
end

function Career.equipOutfit(profile: Profile.Profile, outfitId: string): Profile.Profile?
	if not Catalog.get("Outfit", outfitId) or not Career.ownsOutfit(profile, outfitId) then
		return nil
	end
	return Profile.edit(profile, function(u)
		u.equipped.outfit = outfitId
	end)
end

-- Equips an owned card, title, kill effect, charm, hat or sight colour. An empty
-- id takes off a kill effect, charm or hat; the others always have one.
function Career.equipItem(profile: Profile.Profile, kind: Catalog.Kind, id: string): Profile.Profile?
	local field = EQUIP_FIELDS[kind]
	if not field then
		return nil
	end
	if id == "" then
		if not Catalog.OPTIONAL_KINDS[kind] then
			return nil
		end
	elseif not Catalog.get(kind, id) or not Career.owns(profile, Catalog.key(kind, id)) then
		return nil
	end
	return Profile.edit(profile, function(u)
		u.equipped[field] = id
	end)
end

-- Wears a soldier look (M7). Every option is free; unknown keys fall back to
-- defaults (Soldier.sanitize). Nil when nothing changes.
function Career.equipSoldier(profile: Profile.Profile, raw: unknown): Profile.Profile?
	local look = Soldier.sanitize(raw)
	if Soldier.key(look) == Soldier.key(profile.equipped.soldier) then
		return nil
	end
	return Profile.edit(profile, function(u)
		u.equipped.soldier = look
	end)
end

function Career.saveLoadout(
	profile: Profile.Profile,
	primary: string,
	secondary: string,
	attachments: { [string]: { string } }
): Profile.Profile
	return Profile.edit(profile, function(u)
		u.loadout = {
			primary = primary,
			secondary = secondary,
			attachments = Profile.deepCopy(attachments),
		}
	end)
end

return Career
