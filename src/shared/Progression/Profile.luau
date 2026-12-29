--!strict
-- A player's saved profile (GDD, Saving and recovery; docs/M5_DESIGN.md):
-- totals, XP, per-gun stats, Merits, crates, cosmetics, the saved loadout and
-- the last 20 matches, (schema 3) the player's settings and (schema 4) the
-- daily missions. Versioned: every profile carries a schema number and is upgraded step by step on load. Corrupt or newer data is refused rather
-- than replaced, so a load problem can never overwrite real progress with an
-- empty profile: every field has a reader, and a field that fails its reader
-- fails the whole load. Pure; the DataStore calls live in ProgressionService,
-- the progression rules in Career.

local Missions = require("./Missions")
local Settings = require("../Settings/Settings")
local Soldier = require("../Cosmetics/Soldier")
local Passport = require("./Passport")
local Xp = require("./Xp")

local Profile = {}

Profile.SCHEMA_VERSION = 5
local HISTORY_LIMIT = 20 -- GDD: match history keeps the last 20 matches
Profile.RECEIPT_LIMIT = 50 -- purchase ids kept to refuse a repeated grant
-- Room for every gun and every camo on every gun (60 guns, 9 camos each), twice
-- over. A player over a limit could not be loaded, so never lower these.
local MAX_WEAPONS = 256
local MAX_OWNED = 2048
local MAX_ID_LENGTH = 32
local MAX_STAMPED_MAPS = 128
local MAX_KEY_LENGTH = 72
local MAX_RECEIPT_LENGTH = 64
local DEFAULT_OUTFIT = "Recruit"
local DEFAULT_CARD = "Recruit"
local DEFAULT_TITLE = "Recruit"
local DEFAULT_SIGHT = "Red"
-- Owned by everyone, whatever the save says.
local STARTER_KEYS =
	table.freeze({ `Outfit:{DEFAULT_OUTFIT}`, `Card:{DEFAULT_CARD}`, `Title:{DEFAULT_TITLE}` })

export type Result = "Win" | "Loss" | "Draw"

export type HistoryEntry = {
	read mode: string,
	read map: string,
	read result: Result,
	read score: number,
	read kills: number,
	read deaths: number,
	read at: number, -- Unix seconds
	-- Missing on matches saved before 2026-12-28:
	read assists: number?,
	read headshots: number?,
	read share: number?, -- percent of the team's score; nil without teams
}

export type WeaponStats = {
	read kills: number,
	read headshots: number,
	read shotsFired: number,
	read shotsHit: number,
}

export type Equipped = {
	read outfit: string,
	read skins: { [string]: string }, -- weapon id -> skin id
	read card: string,
	read title: string,
	read killEffect: string, -- "" for none
	read charm: string, -- "" for none
	read headgear: string, -- M9; "" for none
	read sight: string, -- the colour of dots and reticles
	read soldier: Soldier.Look, -- M7; missing or unknown fields read as defaults
}

export type SavedLoadout = {
	read primary: string,
	read secondary: string,
	read attachments: { [string]: { string } }, -- weapon id -> attachment ids
}

export type Profile = {
	read schema: number,
	read xp: number,
	read kills: number,
	read deaths: number,
	read assists: number,
	read headshots: number,
	read wins: number,
	read losses: number,
	read draws: number,
	read matches: number,
	read secondsPlayed: number,
	read shotsFired: number,
	read shotsHit: number,
	read accurateMatches: number,
	read merits: number,
	read crates: number,
	read crateProgress: number, -- finished matches toward the next crate
	read rewardedLevel: number, -- highest player level whose rewards were given
	read history: { HistoryEntry },
	read weapons: { [string]: WeaponStats },
	read purchased: { string }, -- guns unlocked early with Merits
	read owned: { string }, -- cosmetic ownership keys (Shared/Cosmetics/Catalog)
	read equipped: Equipped,
	read loadout: SavedLoadout?,
	read receipts: { string }, -- newest last
	read settings: Settings.Settings,
	read missions: Missions.State,
	read stamps: { [string]: number }, -- city map id -> wins there (Passport)
}

-- What a player did, whether or not the match was finished.
export type PlayedStats = {
	read kills: number,
	read deaths: number,
	read assists: number,
	read headshots: number,
	read secondsPlayed: number,
	read shotsFired: number?,
	read shotsHit: number?,
	read weapons: { [string]: WeaponStats }?,
}

export type MatchSummary = {
	read mode: string,
	read map: string,
	read result: Result,
	read score: number,
	read kills: number,
	read deaths: number,
	read assists: number,
	read headshots: number,
	read secondsPlayed: number,
	read xp: number,
	read at: number,
	read share: number?, -- percent of the team's score
	read idle: boolean?, -- took too little part to earn the win
	read shotsFired: number?,
	read shotsHit: number?,
	read weapons: { [string]: WeaponStats }?,
}

local COUNTERS = table.freeze({
	"xp",
	"kills",
	"deaths",
	"assists",
	"headshots",
	"wins",
	"losses",
	"draws",
	"matches",
	"secondsPlayed",
	-- schema 2
	"shotsFired",
	"shotsHit",
	"accurateMatches",
	"merits",
	"crates",
	"crateProgress",
	"rewardedLevel",
})
local WEAPON_COUNTERS = table.freeze({ "kills", "headshots", "shotsFired", "shotsHit" })

local HISTORY_EXTRAS = table.freeze({ "assists", "headshots", "share" })
local RESULTS: { [string]: boolean } = { Win = true, Loss = true, Draw = true }
local MAX_COUNTER = 2 ^ 53

-- Deep copy and deep freeze: a profile is small, and copying it whole keeps
-- every update free of shared mutable tables.
function Profile.deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, child in value do
		out[key] = Profile.deepCopy(child)
	end
	return out
end

local function freezeDeep(value: any): any
	if type(value) == "table" and not table.isfrozen(value) then
		for _, child in value do
			freezeDeep(child)
		end
		table.freeze(value)
	end
	return value
end

local function emptyWeapon(): WeaponStats
	return { kills = 0, headshots = 0, shotsFired = 0, shotsHit = 0 }
end

function Profile.default(): Profile
	local profile: { [string]: any } = {
		schema = Profile.SCHEMA_VERSION,
		history = {},
		weapons = {},
		purchased = {},
		owned = table.clone(STARTER_KEYS),
		equipped = {
			outfit = DEFAULT_OUTFIT,
			skins = {},
			card = DEFAULT_CARD,
			title = DEFAULT_TITLE,
			killEffect = "",
			charm = "",
			headgear = "",
			sight = DEFAULT_SIGHT,
			soldier = Soldier.DEFAULT,
		},
		loadout = nil,
		receipts = {},
		settings = Settings.default(),
		missions = Missions.new(),
		stamps = {},
	}
	for _, field in COUNTERS do
		profile[field] = 0
	end
	profile.rewardedLevel = 1
	return freezeDeep(profile)
end

-- Applies `change` to a mutable copy and returns the frozen result.
function Profile.edit(profile: Profile, change: (any) -> ()): Profile
	local copy = Profile.deepCopy(profile)
	change(copy)
	return freezeDeep(copy)
end

-- This gun's stats, or zeros.
function Profile.weapon(profile: Profile, weaponId: string): WeaponStats
	return profile.weapons[weaponId] or emptyWeapon()
end

-- Readers ---------------------------------------------------------------------

local function isCount(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value <= MAX_COUNTER
end

local function isWord(value: unknown, maxLength: number): boolean
	return typeof(value) == "string"
		and #value > 0
		and #value <= maxLength
		and string.match(value, "^[%w_]+$") ~= nil
end

local function isOwnedKey(value: unknown): boolean
	return typeof(value) == "string"
		and #value <= MAX_KEY_LENGTH
		and (string.match(value, "^%a+:[%w_]+$") ~= nil or string.match(value, "^%a+:[%w_]+@[%w_]+$") ~= nil)
end

local function isReceipt(value: unknown): boolean
	return typeof(value) == "string" and #value > 0 and #value <= MAX_RECEIPT_LENGTH
end

local function readHistory(raw: unknown): ({ HistoryEntry }?, string?)
	if raw == nil then
		return {}, nil
	end
	if typeof(raw) ~= "table" then
		return nil, "history is not a list"
	end
	local entries: { HistoryEntry } = {}
	for index, item in raw :: { any } do
		if typeof(item) ~= "table" or typeof(item.mode) ~= "string" or typeof(item.map) ~= "string" then
			return nil, `history entry {index} is malformed`
		end
		if not RESULTS[item.result] or not isCount(item.score) or not isCount(item.kills) then
			return nil, `history entry {index} has bad values`
		end
		if not isCount(item.deaths) or not isCount(item.at) then
			return nil, `history entry {index} has bad values`
		end
		local entry = table.clone(item)
		for _, field in HISTORY_EXTRAS do -- nice to have: a bad one is only left out
			if not isCount(entry[field]) then
				entry[field] = nil
			end
		end
		table.insert(entries, entry)
		if #entries >= HISTORY_LIMIT then
			break
		end
	end
	return entries, nil
end

-- A list of strings that each pass `check`, at most `limit` long.
local function readList(
	raw: unknown,
	name: string,
	limit: number,
	check: (unknown) -> boolean
): ({ string }?, string?)
	if raw == nil then
		return {}, nil
	end
	if typeof(raw) ~= "table" or #(raw :: { any }) > limit then
		return nil, `{name} is not a list of at most {limit}`
	end
	local out: { string } = {}
	for index, value in raw :: { any } do
		if typeof(index) ~= "number" or not check(value) then
			return nil, `{name} entry {tostring(index)} is invalid`
		end
		table.insert(out, value)
	end
	return out, nil
end

local function readWeapons(raw: unknown): ({ [string]: WeaponStats }?, string?)
	if raw == nil then
		return {}, nil
	end
	if typeof(raw) ~= "table" then
		return nil, "weapons is not a table"
	end
	local out: { [string]: WeaponStats } = {}
	local count = 0
	for id, stats in raw :: { [any]: any } do
		count += 1
		if count > MAX_WEAPONS or not isWord(id, MAX_ID_LENGTH) or typeof(stats) ~= "table" then
			return nil, `weapon stats for {tostring(id)} are invalid`
		end
		local entry: { [string]: number } = {}
		for _, field in WEAPON_COUNTERS do
			local value = stats[field]
			if value == nil then
				entry[field] = 0
			elseif isCount(value) then
				entry[field] = value
			else
				return nil, `weapon stat {id}.{field} is invalid`
			end
		end
		out[id] = entry :: any
	end
	return out, nil
end

-- An equipped word that may be empty ("" = nothing equipped).
local function readSlot(value: unknown, default: string, optional: boolean): string?
	if value == nil then
		return default
	elseif optional and value == "" then
		return ""
	elseif isWord(value, MAX_ID_LENGTH) then
		return value :: string
	end
	return nil
end

local function readEquipped(raw: unknown): (Equipped?, string?)
	if raw == nil then
		return {
			outfit = DEFAULT_OUTFIT,
			skins = {},
			card = DEFAULT_CARD,
			title = DEFAULT_TITLE,
			killEffect = "",
			charm = "",
			headgear = "",
			sight = DEFAULT_SIGHT,
			soldier = Soldier.DEFAULT,
		},
			nil
	end
	if typeof(raw) ~= "table" then
		return nil, "equipped is not a table"
	end
	local data = raw :: { [string]: any }
	local outfit = if data.outfit == nil then DEFAULT_OUTFIT else data.outfit
	if not isWord(outfit, MAX_ID_LENGTH) then
		return nil, "equipped outfit is invalid"
	end
	local skins: { [string]: string } = {}
	if data.skins ~= nil then
		if typeof(data.skins) ~= "table" then
			return nil, "equipped skins is not a table"
		end
		local count = 0
		for weaponId, skinId in data.skins do
			count += 1
			if
				count > MAX_WEAPONS
				or not isWord(weaponId, MAX_ID_LENGTH)
				or not isWord(skinId, MAX_ID_LENGTH)
			then
				return nil, "equipped skins are invalid"
			end
			skins[weaponId] = skinId
		end
	end
	local card = readSlot(data.card, DEFAULT_CARD, false)
	local title = readSlot(data.title, DEFAULT_TITLE, false)
	local killEffect = readSlot(data.killEffect, "", true)
	local charm = readSlot(data.charm, "", true)
	local headgear = readSlot(data.headgear, "", true)
	local sight = readSlot(data.sight, DEFAULT_SIGHT, false)
	if not card or not title or not killEffect or not charm or not headgear or not sight then
		return nil, "equipped card, title, kill effect, charm, headgear or sight is invalid"
	end
	return {
		outfit = outfit :: string,
		skins = skins,
		card = card,
		title = title,
		killEffect = killEffect,
		charm = charm,
		headgear = headgear,
		sight = sight,
		soldier = Soldier.sanitize(data.soldier),
	},
		nil
end

local function readLoadout(raw: unknown): (SavedLoadout?, string?)
	if raw == nil then
		return nil, nil
	end
	if typeof(raw) ~= "table" then
		return nil, "loadout is not a table"
	end
	local data = raw :: { [string]: any }
	if not isWord(data.primary, MAX_ID_LENGTH) or not isWord(data.secondary, MAX_ID_LENGTH) then
		return nil, "loadout weapons are invalid"
	end
	local attachments: { [string]: { string } } = {}
	if data.attachments ~= nil then
		if typeof(data.attachments) ~= "table" then
			return nil, "loadout attachments is not a table"
		end
		local count = 0
		for weaponId, ids in data.attachments do
			count += 1
			local list, reason = readList(ids, "loadout attachments", 7, function(value)
				return isWord(value, MAX_ID_LENGTH)
			end)
			if count > MAX_WEAPONS or not isWord(weaponId, MAX_ID_LENGTH) or not list then
				return nil, reason or "loadout attachments are invalid"
			end
			attachments[weaponId] = list
		end
	end
	return { primary = data.primary, secondary = data.secondary, attachments = attachments }, nil
end

local function readMissions(raw: unknown): (Missions.State?, string?)
	if raw == nil then
		return Missions.new(), nil -- saved before schema 4
	end
	if typeof(raw) ~= "table" then
		return nil, "missions is not a table"
	end
	local data = raw :: { [string]: any }
	local progress = data.progress
	if not isCount(data.day) or not isCount(data.firstWinDay) or typeof(progress) ~= "table" then
		return nil, "missions are invalid"
	end
	local out = { 0, 0, 0 }
	for index, value in progress do
		if not out[index] or not isCount(value) then
			return nil, `mission progress {tostring(index)} is invalid`
		end
		out[index] = value
	end
	return { day = data.day, progress = out, firstWinDay = data.firstWinDay }, nil
end

-- Reads every schema-2 field into `profile`; nil fields take their defaults.
local function readSchema2(profile: { [string]: any }, data: { [string]: any }): string?
	local reason: string?
	profile.weapons, reason = readWeapons(data.weapons)
	if reason then
		return reason
	end
	profile.purchased, reason = readList(data.purchased, "purchased", MAX_WEAPONS, function(value)
		return isWord(value, MAX_ID_LENGTH)
	end)
	if reason then
		return reason
	end
	profile.owned, reason = readList(data.owned, "owned", MAX_OWNED, isOwnedKey)
	if reason then
		return reason
	end
	-- Schema 3: everyone owns the starter outfit, card and title.
	for _, key in STARTER_KEYS do
		if not table.find(profile.owned, key) then
			table.insert(profile.owned, key)
		end
	end
	profile.equipped, reason = readEquipped(data.equipped)
	if reason then
		return reason
	end
	profile.loadout, reason = readLoadout(data.loadout)
	if reason then
		return reason
	end
	profile.receipts, reason = readList(data.receipts, "receipts", Profile.RECEIPT_LIMIT, isReceipt)
	-- Settings are preferences: a bad field takes its default, never fails a load.
	profile.settings = Settings.clean(data.settings)
	return reason
end

-- Reads what the data store returned. nil means a new player. Returns nil and
-- a reason when the data must not be used (and must not be overwritten).
-- Passport stamps by map (schema 5; missing before that). A map that no longer
-- exists keeps its stamps: it may come back.
local function readStamps(raw: unknown): ({ [string]: number }?, string?)
	local out = {}
	if raw == nil then
		return out, nil
	elseif typeof(raw) ~= "table" then
		return nil, "stamps is not a table"
	end
	local count = 0
	for mapId, stamps in raw :: { [unknown]: unknown } do
		count += 1
		local whole = isCount(stamps) and (stamps :: number) % 1 == 0
		if count > MAX_STAMPED_MAPS or not isWord(mapId, MAX_ID_LENGTH) or not whole then
			return nil, "stamps are invalid"
		end
		out[mapId :: string] = stamps :: number
	end
	return out, nil
end

function Profile.fromStored(raw: unknown): (Profile?, string?)
	if raw == nil then
		return Profile.default(), nil
	end
	if typeof(raw) ~= "table" then
		return nil, "stored profile is not a table"
	end
	local data = raw :: { [string]: any }
	local schema = data.schema
	if typeof(schema) ~= "number" or schema < 1 or math.floor(schema) ~= schema then
		return nil, "stored profile has no valid schema"
	end
	if schema > Profile.SCHEMA_VERSION then
		return nil, `stored profile is schema {schema}, newer than this server's {Profile.SCHEMA_VERSION}`
	end
	local profile: { [string]: any } = { schema = Profile.SCHEMA_VERSION }
	for _, field in COUNTERS do
		local value = data[field]
		if value == nil then
			profile[field] = 0
		elseif isCount(value) then
			profile[field] = value
		else
			return nil, `stored field {field} is invalid`
		end
	end
	local history, historyReason = readHistory(data.history)
	if not history then
		return nil, historyReason
	end
	profile.history = history
	local reason = readSchema2(profile, data)
	if reason then
		return nil, reason
	end
	local missions, missionsReason = readMissions(data.missions)
	if not missions then
		return nil, missionsReason
	end
	profile.missions = missions
	local stamps, stampsReason = readStamps(data.stamps)
	if not stamps then
		return nil, stampsReason
	end
	profile.stamps = stamps
	if schema < 2 or data.rewardedLevel == nil then
		-- Upgrade 1 -> 2: rewards start from the level already reached, so an
		-- existing player isn't paid again for levels earned before M5.
		profile.rewardedLevel = Xp.levelFor(profile.xp)
	end
	profile.rewardedLevel = math.max(1, profile.rewardedLevel)
	return freezeDeep(profile), nil
end

-- A plain copy for the data store.
function Profile.toStored(profile: Profile): { [string]: any }
	return Profile.deepCopy(profile)
end

local function addPlayed(updated: any, played: PlayedStats)
	updated.kills += played.kills
	updated.deaths += played.deaths
	updated.assists += played.assists
	updated.headshots += played.headshots
	updated.secondsPlayed += played.secondsPlayed
	updated.shotsFired += played.shotsFired or 0
	updated.shotsHit += played.shotsHit or 0
	for weaponId, stats in played.weapons or {} do
		local entry = updated.weapons[weaponId] or emptyWeapon()
		for _, field in WEAPON_COUNTERS do
			entry[field] += (stats :: any)[field] or 0
		end
		updated.weapons[weaponId] = entry
	end
end

-- Adds what a player did in a match they left before the end: kills, deaths and
-- the rest count, but it is not a finished match and earns no XP.
function Profile.bankStats(profile: Profile, played: PlayedStats): Profile
	return Profile.edit(profile, function(updated)
		addPlayed(updated, played)
	end)
end

-- Adds a finished match's totals and history. Rewards and challenges are
-- applied on top by Career.finishMatch.
function Profile.applyMatch(profile: Profile, summary: MatchSummary): Profile
	return Profile.edit(profile, function(updated)
		updated.xp += summary.xp
		updated.matches += 1
		addPlayed(updated, summary)
		if summary.result == "Win" then
			updated.wins += 1
			if not summary.idle and Passport.get(summary.map) then
				updated.stamps[summary.map] = (updated.stamps[summary.map] or 0) + 1
			end
		elseif summary.result == "Loss" then
			updated.losses += 1
		else
			updated.draws += 1
		end
		local history: { HistoryEntry } = {
			{
				mode = summary.mode,
				map = summary.map,
				result = summary.result,
				score = summary.score,
				kills = summary.kills,
				deaths = summary.deaths,
				at = summary.at,
				assists = summary.assists,
				headshots = summary.headshots,
				share = summary.share,
			},
		}
		for _, entry in updated.history do
			if #history >= HISTORY_LIMIT then
				break
			end
			table.insert(history, entry)
		end
		updated.history = history
	end)
end

return Profile
