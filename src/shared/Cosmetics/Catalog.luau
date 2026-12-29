--!strict
-- Every cosmetic (docs/M5_DESIGN.md, Cosmetics; docs/M6_DESIGN.md,
-- Customisation; docs/M9_ARSENAL.md): weapon skins, outfits, headgear, calling
-- cards, titles, kill effects and gun charms. Cosmetics never change play. The
-- skins are listed in SkinItems and what a soldier wears in WearItems. Colours
-- are plain RGB triples so this file loads in the Lune tests; the client and
-- server turn them into Color3.
--
-- Ownership keys (stored in the profile):
--   "Skin:<id>"            a skin for every gun (level rewards, crates)
--   "Skin:<id>@<weaponId>" a skin for one gun (camo challenges)
--   "Outfit:<id>"          a character outfit; "Headgear:<id>" a hat, helmet or mask
--   "Card:<id>", "Title:<id>", "KillEffect:<id>", "Charm:<id>",
--   "Sight:<id>"
-- Items whose source is "Default" belong to everyone and are not stored.

local CatalogTypes = require("./CatalogTypes")
local Headgear = require("./Headgear")
local SkinItems = require("./SkinItems")
local WearItems = require("./WearItems")

local Catalog = {}

export type Kind = CatalogTypes.Kind
export type Rarity = CatalogTypes.Rarity
export type Source = CatalogTypes.Source
export type RGB = CatalogTypes.RGB
export type Finish = CatalogTypes.Finish
export type Item = CatalogTypes.Item

Catalog.RARITIES = table.freeze({ "Common", "Rare", "Epic", "Legendary" }) :: { Rarity }
Catalog.KINDS = table.freeze({
	"Skin",
	"Outfit",
	"Headgear",
	"Card",
	"Title",
	"KillEffect",
	"Charm",
	"Sight",
}) :: { Kind }
Catalog.DEFAULT_OUTFIT = "Recruit"
Catalog.DEFAULT_CARD = "Recruit"
Catalog.DEFAULT_TITLE = "Recruit"
Catalog.DEFAULT_SIGHT = "Red"
-- Kinds you can take off (an empty id): the rest always have one equipped.
Catalog.OPTIONAL_KINDS =
	table.freeze({ KillEffect = true, Charm = true, Headgear = true }) :: { [string]: boolean }
Catalog.CARD_PATTERNS = table.freeze({ "Solid", "Stripes", "Chevron", "Diagonal", "Grid", "Split" })
Catalog.EFFECT_STYLES =
	table.freeze({ "Sparks", "Embers", "Confetti", "Frost", "Void", "Lightning", "Smoke", "Gold" })
Catalog.RIGS = table.freeze({ "Standard", "Light", "Heavy" })
Catalog.HEADGEAR_STYLES = Headgear.STYLES
Catalog.SKIN_PATTERNS = table.freeze({ "Solid", "Camo", "Fade" })
Catalog.CHARM_SHAPES = table.freeze({ "Tag", "Cube", "Coin", "Ball", "Gem", "Ring" })

local function card(
	id: string,
	name: string,
	rarity: Rarity,
	source: Source,
	pattern: string,
	a: RGB,
	b: RGB,
	motto: string
): Item
	return {
		id = id,
		kind = "Card",
		displayName = name,
		rarity = rarity,
		source = source,
		colors = { a = a, b = b },
		style = pattern,
		text = motto,
	}
end

local function title(id: string, text: string, rarity: Rarity, source: Source, color: RGB): Item
	return {
		id = id,
		kind = "Title",
		displayName = text,
		rarity = rarity,
		source = source,
		colors = { text = color },
		text = text,
	}
end

local function effect(
	id: string,
	name: string,
	rarity: Rarity,
	source: Source,
	style: string,
	main: RGB,
	glow: RGB
): Item
	return {
		id = id,
		kind = "KillEffect",
		displayName = name,
		rarity = rarity,
		source = source,
		colors = { main = main, glow = glow },
		style = style,
	}
end

local function charm(id: string, name: string, rarity: Rarity, source: Source, shape: string, main: RGB): Item
	return {
		id = id,
		kind = "Charm",
		displayName = name,
		rarity = rarity,
		source = source,
		colors = { main = main },
		style = shape,
	}
end

-- The colour of red dots, reticles and front posts. Everyone has the ones that
-- show up best; a price in Merits marks the two that are only for show.
local function sight(id: string, name: string, rarity: Rarity, main: RGB, price: number?): Item
	return {
		id = id,
		kind = "Sight",
		displayName = name,
		rarity = rarity,
		source = if price then "Shop" else "Default",
		colors = { main = main },
		price = price,
	}
end

local ITEMS: { Item } = {
	-- Sight colours.
	sight("Red", "Signal Red", "Common", { 255, 60, 50 }),
	sight("Green", "Range Green", "Common", { 70, 255, 90 }),
	sight("Amber", "Amber", "Common", { 255, 176, 40 }),
	sight("Cyan", "Ice Blue", "Common", { 70, 220, 255 }),
	sight("White", "Flare White", "Common", { 245, 245, 240 }),
	sight("Pink", "Hot Pink", "Epic", { 255, 80, 175 }, 750),
	sight("Violet", "Ultraviolet", "Legendary", { 130, 60, 255 }, 1500),
	-- Calling cards.
	card(
		"Recruit",
		"Recruit",
		"Common",
		"Default",
		"Solid",
		{ 70, 78, 60 },
		{ 110, 118, 92 },
		"Reporting for duty"
	),
	card("Dawn", "Dawn", "Common", "Level", "Diagonal", { 240, 140, 60 }, { 110, 60, 140 }, "First light"),
	card("Steel", "Steel", "Common", "Level", "Stripes", { 90, 96, 104 }, { 150, 156, 164 }, "Built to last"),
	card("Signal", "Signal", "Rare", "Level", "Chevron", { 200, 40, 40 }, { 240, 240, 240 }, "Eyes up"),
	card("Canopy", "Canopy", "Rare", "Level", "Grid", { 40, 90, 50 }, { 90, 150, 80 }, "Under cover"),
	card(
		"Horizon",
		"Horizon",
		"Epic",
		"Level",
		"Split",
		{ 40, 100, 200 },
		{ 250, 180, 80 },
		"Nothing past it"
	),
	card(
		"Tempest",
		"Tempest",
		"Legendary",
		"Level",
		"Diagonal",
		{ 30, 30, 60 },
		{ 120, 200, 255 },
		"Calm before"
	),
	card(
		"Headhunter",
		"Headhunter",
		"Epic",
		"Challenge",
		"Chevron",
		{ 30, 30, 30 },
		{ 255, 70, 70 },
		"One shot"
	),
	card(
		"Centurion",
		"Centurion",
		"Rare",
		"Challenge",
		"Stripes",
		{ 120, 30, 30 },
		{ 220, 180, 90 },
		"Two hundred fifty"
	),
	card("Victor", "Victor", "Epic", "Challenge", "Split", { 20, 60, 120 }, { 230, 200, 90 }, "Win the day"),
	card(
		"Sandstorm",
		"Sandstorm",
		"Common",
		"Crate",
		"Diagonal",
		{ 200, 170, 120 },
		{ 150, 110, 70 },
		"Keep moving"
	),
	card(
		"Frostbite",
		"Frostbite",
		"Common",
		"Crate",
		"Grid",
		{ 200, 230, 245 },
		{ 90, 140, 180 },
		"Cold hands"
	),
	card("Circuit", "Circuit", "Rare", "Crate", "Grid", { 20, 40, 30 }, { 60, 255, 140 }, "Online"),
	card("Tidal", "Tidal", "Rare", "Crate", "Stripes", { 20, 70, 110 }, { 80, 200, 220 }, "Pull them under"),
	card("Inferno", "Inferno", "Epic", "Crate", "Chevron", { 120, 20, 10 }, { 255, 150, 40 }, "Too hot"),
	card(
		"Monarch",
		"Monarch",
		"Legendary",
		"Crate",
		"Split",
		{ 60, 20, 90 },
		{ 240, 200, 80 },
		"Long may it last"
	),
	-- Titles.
	title("Recruit", "Recruit", "Common", "Default", { 200, 200, 190 }),
	title("Private", "Private", "Common", "Level", { 200, 200, 190 }),
	title("Corporal", "Corporal", "Common", "Level", { 200, 210, 180 }),
	title("Sergeant", "Sergeant", "Rare", "Level", { 150, 200, 255 }),
	title("Lieutenant", "Lieutenant", "Rare", "Level", { 150, 200, 255 }),
	title("Captain", "Captain", "Epic", "Level", { 200, 150, 255 }),
	title("Major", "Major", "Epic", "Level", { 200, 150, 255 }),
	title("Colonel", "Colonel", "Legendary", "Level", { 255, 200, 80 }),
	title("General", "General", "Legendary", "Level", { 255, 200, 80 }),
	title("Headhunter", "Headhunter", "Epic", "Challenge", { 255, 110, 110 }),
	title("Unstoppable", "Unstoppable", "Legendary", "Challenge", { 255, 160, 60 }),
	title("SharpEye", "Sharp Eye", "Epic", "Challenge", { 120, 230, 255 }),
	title("Victor", "Victor", "Epic", "Challenge", { 255, 220, 120 }),
	title("NightOwl", "Night Owl", "Common", "Crate", { 170, 170, 230 }),
	title("Lucky", "Lucky", "Common", "Crate", { 140, 230, 120 }),
	title("Ghost", "Ghost", "Rare", "Crate", { 220, 220, 240 }),
	title("TheWall", "The Wall", "Rare", "Crate", { 190, 170, 140 }),
	title("Wildcard", "Wildcard", "Epic", "Crate", { 255, 120, 220 }),
	title("Maverick", "Maverick", "Legendary", "Crate", { 255, 200, 60 }),
	-- Kill effects.
	effect("Sparks", "Sparks", "Common", "Level", "Sparks", { 255, 220, 120 }, { 255, 160, 40 }),
	effect("Embers", "Embers", "Rare", "Level", "Embers", { 255, 120, 40 }, { 255, 60, 20 }),
	effect("Confetti", "Confetti", "Rare", "Level", "Confetti", { 255, 90, 200 }, { 90, 220, 255 }),
	effect("Smoke", "Smoke", "Common", "Crate", "Smoke", { 90, 90, 96 }, { 150, 150, 156 }),
	effect("Frost", "Frost", "Rare", "Crate", "Frost", { 180, 230, 255 }, { 120, 190, 255 }),
	effect("Void", "Void", "Epic", "Crate", "Void", { 120, 40, 200 }, { 30, 10, 60 }),
	effect("Lightning", "Lightning", "Epic", "Crate", "Lightning", { 160, 220, 255 }, { 255, 255, 255 }),
	effect("GoldBurst", "Gold Burst", "Legendary", "Crate", "Gold", { 255, 210, 80 }, { 255, 240, 160 }),
	-- Gun charms.
	charm("DogTag", "Dog Tag", "Common", "Level", "Tag", { 180, 184, 190 }),
	charm("Die", "Lucky Die", "Common", "Level", "Cube", { 230, 230, 225 }),
	charm("Coin", "Old Coin", "Rare", "Level", "Coin", { 210, 170, 70 }),
	charm("Star", "Star", "Rare", "Level", "Gem", { 255, 220, 90 }),
	charm("Bead", "Bead", "Common", "Crate", "Ball", { 90, 160, 220 }),
	charm("Ring", "Ring", "Rare", "Crate", "Ring", { 200, 200, 210 }),
	charm("Ruby", "Ruby", "Epic", "Crate", "Gem", { 220, 30, 60 }),
	charm("Emerald", "Emerald", "Epic", "Crate", "Gem", { 40, 200, 100 }),
	charm("Crown", "Gold Ring", "Legendary", "Crate", "Ring", { 255, 200, 60 }),
}

for _, list in { SkinItems, WearItems } do
	for _, item in list do
		table.insert(ITEMS, item)
	end
end

local byKey: { [string]: Item } = {}
for _, item in ITEMS do
	local key = `{item.kind}:{item.id}`
	assert(byKey[key] == nil, `duplicate cosmetic {key}`)
	assert(string.match(item.id, "^[%w_]+$"), `cosmetic id {item.id} must be a word`)
	byKey[key] = item
	for _, rgb in item.colors do
		table.freeze(rgb)
	end
	table.freeze(item.colors)
	local finish = item.finish
	if finish then
		for _, tone in finish.tones or {} do
			table.freeze(tone)
		end
		table.freeze(finish.tones or {})
		table.freeze(finish.materials or {})
		table.freeze(finish)
	end
	table.freeze(item)
end
table.freeze(ITEMS)

function Catalog.get(kind: Kind, id: string): Item?
	return byKey[`{kind}:{id}`]
end

function Catalog.all(): { Item }
	return table.clone(ITEMS)
end

function Catalog.bySource(source: Source): { Item }
	local out = {}
	for _, item in ITEMS do
		if item.source == source then
			table.insert(out, item)
		end
	end
	return out
end

-- The ownership key for an item, optionally tied to one gun.
function Catalog.key(kind: Kind, id: string, weaponId: string?): string
	return if weaponId then `{kind}:{id}@{weaponId}` else `{kind}:{id}`
end

-- Reads an ownership key back; nil if it is not one.
function Catalog.parseKey(key: string): (Kind?, string?, string?)
	local kind, id, weaponId = string.match(key, "^(%a+):([%w_]+)@([%w_]+)$")
	if not kind then
		kind, id = string.match(key, "^(%a+):([%w_]+)$")
	end
	if not table.find(Catalog.KINDS, kind :: any) then
		return nil, nil, nil
	end
	return kind :: Kind, id, weaponId
end

return Catalog
