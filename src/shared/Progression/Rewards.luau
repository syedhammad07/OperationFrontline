--!strict
-- What playing earns, beyond XP (docs/M5_DESIGN.md): Merits, free supply
-- crates, level rewards, camo challenges (skins per gun) and career
-- challenges (outfits). Data plus small pure helpers; Career applies them.
--
-- Crates are free only: they come from finished matches and levels, never
-- from Robux or Merits, so they are not paid random items (a level skipped for
-- Robux pays Merits where it would have given a crate).

local Catalog = require("../Cosmetics/Catalog")
local Passport = require("./Passport")

local Rewards = {}

Rewards.MERITS_PER_MATCH_XP = 0.1 -- match XP / 10
Rewards.MERITS_PER_LEVEL = 100
Rewards.MATCHES_PER_CRATE = 3
Rewards.FIRST_CRATE_LEVEL = 20 -- from here, every level also gives a crate
Rewards.CRATE_SWAP_MERITS = 150 -- instead of a crate on a level skipped for Robux

-- Named cosmetics on levels: something at almost every level to 19 (M6:
-- titles, cards, kill effects, charms), then every fifth level from 20.
Rewards.LEVEL_ITEMS = table.freeze({
	[2] = { "Title:Private" },
	[3] = { "Card:Dawn", "Headgear:FieldCap" },
	[4] = { "KillEffect:Sparks", "Outfit:Scout" },
	[5] = { "Title:Corporal" },
	[6] = { "Card:Steel", "Skin:Canvas" },
	[7] = { "Charm:DogTag" },
	[8] = { "Title:Sergeant", "Headgear:Watchcap" },
	[9] = { "Card:Signal" },
	[10] = { "Charm:Die" },
	[11] = { "KillEffect:Embers", "Skin:WoodlandCamo" },
	[12] = { "Title:Lieutenant" },
	[13] = { "Card:Canopy", "Headgear:BoonieHat" },
	[14] = { "Charm:Star" },
	[15] = { "KillEffect:Confetti", "Outfit:Ranger" },
	[16] = { "Title:Captain" },
	[17] = { "Card:Horizon", "Skin:UrbanCamo" },
	[18] = { "Charm:Coin" },
	[19] = { "Headgear:CombatHelmet" },
	[20] = { "Skin:DesertHaze" },
	[21] = { "Skin:Walnut" },
	[22] = { "Title:Major" },
	[23] = { "Outfit:Breacher" },
	[24] = { "Headgear:MaroonBeret" },
	[25] = { "Outfit:Urban" },
	[26] = { "Skin:DesertCamo" },
	[28] = { "Outfit:Paratrooper" },
	[30] = { "Skin:Arctic", "Card:Tempest" },
	[33] = { "Headgear:Operator" },
	[35] = { "Outfit:Woodland" },
	[37] = { "Skin:SunsetFade" },
	[40] = { "Skin:Jungle", "Title:Colonel" },
	[43] = { "Outfit:Raider" },
	[45] = { "Outfit:Desert" },
	[48] = { "Skin:Marble" },
	[50] = { "Outfit:Officer" },
	[55] = { "Skin:Crimson" },
	[58] = { "Outfit:Juggernaut" },
	[60] = { "Outfit:Night", "Title:General" },
	[65] = { "Skin:Cobalt" },
	[70] = { "Outfit:Snowfield" },
	[75] = { "Skin:Carbon" },
	[78] = { "Skin:Prism" },
	[80] = { "Outfit:Shadow" },
	[85] = { "Skin:Ember" },
	[88] = { "Headgear:Phantom" },
	[90] = { "Outfit:Vanguard" },
	[95] = { "Skin:Aurora" },
	[100] = { "Outfit:Commander", "Skin:Laurel" },
}) :: { [number]: { string } }

export type Goal = {
	read kills: number?,
	read headshots: number?,
	read wins: number?,
	read accurateMatches: number?,
	read matches: number?,
	read cities: number?, -- different cities stamped in the passport
}

export type Challenge = {
	read item: string, -- cosmetic id
	read goal: Goal,
	read label: string,
	read kind: Catalog.Kind?, -- career challenges: what the item is (default Outfit)
}

-- Camo challenges, the same for every gun; the skin is owned for that gun.
-- Listed from the quickest to the longest: the screens suggest the next one.
Rewards.CAMO = table.freeze({
	{ item = "Ash", goal = { kills = 10 }, label = "10 kills" },
	{ item = "OliveDrab", goal = { kills = 50 }, label = "50 kills" },
	{ item = "Tidewater", goal = { headshots = 25 }, label = "25 headshots" },
	{ item = "Splinter", goal = { kills = 100 }, label = "100 kills" },
	{ item = "Copperline", goal = { kills = 150 }, label = "150 kills" },
	{ item = "Damascus", goal = { headshots = 50 }, label = "50 headshots" },
	{ item = "NightOps", goal = { headshots = 75 }, label = "75 headshots" },
	{ item = "GoldStandard", goal = { kills = 300, headshots = 75 }, label = "300 kills and 75 headshots" },
	{ item = "Diamond", goal = { kills = 500, headshots = 125 }, label = "500 kills and 125 headshots" },
}) :: { Challenge }

-- Career challenges over the whole profile; each gives an outfit, or (M6) a
-- calling card or title. Listed in the order the screens suggest them.
Rewards.CAREER = table.freeze({
	{ item = "FirstTour", kind = "Skin", goal = { matches = 2 }, label = "2 finished matches" },
	{ item = "Field", goal = { kills = 100 }, label = "100 kills" },
	{ item = "MarksmanKit", goal = { headshots = 50 }, label = "50 headshots" },
	{ item = "Veteran", goal = { wins = 10 }, label = "10 wins" },
	{ item = "Sharpshooter", goal = { accurateMatches = 10 }, label = "10 matches at 35%+ accuracy" },
	{ item = "Elite", goal = { kills = 1000 }, label = "1,000 kills" },
	{ item = "Warlord", goal = { wins = 75 }, label = "75 wins" },
	{ item = "Deadeye", kind = "Headgear", goal = { headshots = 200 }, label = "200 headshots" },
	{ item = "RedCrown", kind = "Headgear", goal = { kills = 2000 }, label = "2,000 kills" },
	{ item = "Headhunter", kind = "Card", goal = { headshots = 100 }, label = "100 headshots" },
	{ item = "Centurion", kind = "Card", goal = { kills = 250 }, label = "250 kills" },
	{ item = "Victor", kind = "Card", goal = { wins = 25 }, label = "25 wins" },
	{
		item = "GrandTour",
		kind = "Skin",
		goal = { cities = #Passport.CITIES },
		label = `a win in all {#Passport.CITIES} cities`,
	},
	{ item = "Headhunter", kind = "Title", goal = { headshots = 150 }, label = "150 headshots" },
	{
		item = "SharpEye",
		kind = "Title",
		goal = { accurateMatches = 25 },
		label = "25 matches at 35%+ accuracy",
	},
	{ item = "Victor", kind = "Title", goal = { wins = 50 }, label = "50 wins" },
	{ item = "Unstoppable", kind = "Title", goal = { kills = 500 }, label = "500 kills" },
}) :: { Challenge }

-- The thank-you skin above: the client shows a card when it is earned. It is for
-- playing, never for a rating or a review.
Rewards.THANKS_SKIN = "FirstTour"
Rewards.THANKS_KEY = Catalog.key("Skin", Rewards.THANKS_SKIN)

-- The skin for a stamp from every city, announced by name on the results.
Rewards.PASSPORT_KEY = Catalog.key("Skin", "GrandTour")

-- A match counts as accurate with this many shots and this share on target.
Rewards.ACCURATE_MIN_SHOTS = 50
Rewards.ACCURATE_MIN_RATIO = 0.35

-- Supply crate odds, in percent; must add to 100 (a test checks it).
Rewards.CRATE_ODDS = table.freeze({
	{ rarity = "Common", percent = 60 },
	{ rarity = "Rare", percent = 28 },
	{ rarity = "Epic", percent = 10 },
	{ rarity = "Legendary", percent = 2 },
}) :: { { rarity: Catalog.Rarity, percent: number } }

-- Merits for a crate item already owned.
Rewards.DUPLICATE_MERITS = table.freeze({
	Common = 50,
	Rare = 150,
	Epic = 400,
	Legendary = 1000,
}) :: { [Catalog.Rarity]: number }

function Rewards.meritsForMatch(matchXp: number): number
	return math.floor(math.max(0, matchXp) * Rewards.MERITS_PER_MATCH_XP)
end

export type LevelGrant = { merits: number, crates: number, items: { string } }

-- Everything earned by going from `fromLevel` up to `toLevel`.
function Rewards.forLevels(fromLevel: number, toLevel: number): LevelGrant
	local grant: LevelGrant = { merits = 0, crates = 0, items = {} }
	for level = fromLevel + 1, toLevel do
		grant.merits += Rewards.MERITS_PER_LEVEL
		if level >= Rewards.FIRST_CRATE_LEVEL then
			grant.crates += 1
		end
		for _, key in Rewards.LEVEL_ITEMS[level] or {} do
			table.insert(grant.items, key)
		end
	end
	return grant
end

-- Every item on the levels up to `level`, for players who passed a level before
-- something was added to it.
function Rewards.itemsUpTo(level: number): { string }
	return Rewards.forLevels(1, level).items
end

function Rewards.isAccurate(shotsFired: number, shotsHit: number): boolean
	return shotsFired >= Rewards.ACCURATE_MIN_SHOTS and shotsHit / shotsFired >= Rewards.ACCURATE_MIN_RATIO
end

-- Whether the stats meet a goal.
function Rewards.met(goal: Goal, stats: { [string]: number }): boolean
	for field, needed in goal :: { [string]: number } do
		if (stats[field] or 0) < needed then
			return false
		end
	end
	return true
end

-- The rarity a roll in [0, 1) lands on.
function Rewards.rarityFor(roll: number): Catalog.Rarity
	local edge = 0
	for _, entry in Rewards.CRATE_ODDS do
		edge += entry.percent / 100
		if roll < edge then
			return entry.rarity
		end
	end
	return Rewards.CRATE_ODDS[#Rewards.CRATE_ODDS].rarity
end

-- Crate contents of one rarity, as ownership keys, sorted.
function Rewards.cratePool(rarity: Catalog.Rarity): { string }
	local out = {}
	for _, item in Catalog.bySource("Crate") do
		if item.rarity == rarity then
			table.insert(out, Catalog.key(item.kind, item.id))
		end
	end
	table.sort(out)
	return out
end

return Rewards
