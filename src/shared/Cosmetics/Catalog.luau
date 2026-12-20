--!strict
-- Every cosmetic (docs/M5_DESIGN.md, Cosmetics; docs/M6_DESIGN.md,
-- Customisation): weapon skins, character outfits, calling cards, titles,
-- kill effects and gun charms. Cosmetics never change play. Colours are plain RGB triples so this
-- file loads in the Lune tests; the client and server turn them into Color3.
--
-- Ownership keys (stored in the profile):
--   "Skin:<id>"            a skin for every gun (level rewards, crates)
--   "Skin:<id>@<weaponId>" a skin for one gun (camo challenges)
--   "Outfit:<id>"          a character outfit
--   "Card:<id>", "Title:<id>", "KillEffect:<id>", "Charm:<id>"

local Catalog = {}

export type Kind = "Skin" | "Outfit" | "Card" | "Title" | "KillEffect" | "Charm"
export type Rarity = "Common" | "Rare" | "Epic" | "Legendary"
export type Source = "Default" | "Challenge" | "Level" | "Crate"
export type RGB = { number }

export type Item = {
	id: string,
	kind: Kind,
	displayName: string,
	rarity: Rarity,
	source: Source,
	-- Skins: body, furniture, metal. Outfits: shirt, pants. Cards: a, b
	-- (the two banner colours). Titles: text. Kill effects: main, glow.
	-- Charms: main.
	colors: { [string]: RGB },
	-- Cards: the banner pattern; kill effects: the burst; charms: the shape.
	style: string?,
	-- Cards: the motto; titles: the words shown under the name.
	text: string?,
}

Catalog.RARITIES = table.freeze({ "Common", "Rare", "Epic", "Legendary" }) :: { Rarity }
Catalog.KINDS = table.freeze({ "Skin", "Outfit", "Card", "Title", "KillEffect", "Charm" }) :: { Kind }
Catalog.DEFAULT_OUTFIT = "Recruit"
Catalog.DEFAULT_CARD = "Recruit"
Catalog.DEFAULT_TITLE = "Recruit"
-- Kinds you can take off (an empty id): the rest always have one equipped.
Catalog.OPTIONAL_KINDS = table.freeze({ KillEffect = true, Charm = true }) :: { [string]: boolean }
Catalog.CARD_PATTERNS = table.freeze({ "Solid", "Stripes", "Chevron", "Diagonal", "Grid", "Split" })
Catalog.EFFECT_STYLES =
	table.freeze({ "Sparks", "Embers", "Confetti", "Frost", "Void", "Lightning", "Smoke", "Gold" })
Catalog.CHARM_SHAPES = table.freeze({ "Tag", "Cube", "Coin", "Ball", "Gem", "Ring" })

local function skin(
	id: string,
	name: string,
	rarity: Rarity,
	source: Source,
	body: RGB,
	furniture: RGB,
	metal: RGB
): Item
	return {
		id = id,
		kind = "Skin",
		displayName = name,
		rarity = rarity,
		source = source,
		colors = { body = body, furniture = furniture, metal = metal },
	}
end

local function outfit(id: string, name: string, rarity: Rarity, source: Source, shirt: RGB, pants: RGB): Item
	return {
		id = id,
		kind = "Outfit",
		displayName = name,
		rarity = rarity,
		source = source,
		colors = { shirt = shirt, pants = pants },
	}
end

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

local ITEMS: { Item } = {
	-- Camo challenge skins: earned per gun (Shared/Progression/Challenges).
	skin("Ash", "Ash", "Common", "Challenge", { 120, 118, 112 }, { 88, 86, 82 }, { 60, 60, 62 }),
	skin("OliveDrab", "Olive Drab", "Common", "Challenge", { 92, 98, 64 }, { 70, 74, 50 }, { 48, 50, 44 }),
	skin("Tidewater", "Tidewater", "Rare", "Challenge", { 52, 92, 110 }, { 34, 64, 80 }, { 40, 48, 56 }),
	skin("Copperline", "Copperline", "Rare", "Challenge", { 150, 92, 56 }, { 92, 58, 40 }, { 110, 70, 44 }),
	skin("NightOps", "Night Ops", "Epic", "Challenge", { 28, 30, 36 }, { 20, 22, 26 }, { 54, 60, 70 }),
	skin(
		"GoldStandard",
		"Gold Standard",
		"Legendary",
		"Challenge",
		{ 212, 170, 70 },
		{ 60, 44, 30 },
		{ 230, 190, 90 }
	),
	-- Level reward skins (every gun).
	skin("DesertHaze", "Desert Haze", "Rare", "Level", { 196, 170, 124 }, { 150, 124, 90 }, { 80, 74, 66 }),
	skin("Arctic", "Arctic", "Rare", "Level", { 226, 230, 234 }, { 190, 196, 202 }, { 120, 126, 132 }),
	skin("Jungle", "Jungle", "Rare", "Level", { 56, 84, 48 }, { 40, 56, 32 }, { 50, 54, 46 }),
	skin("Crimson", "Crimson", "Epic", "Level", { 140, 28, 34 }, { 70, 20, 24 }, { 48, 44, 46 }),
	skin("Cobalt", "Cobalt", "Epic", "Level", { 40, 70, 160 }, { 28, 44, 96 }, { 70, 80, 100 }),
	skin("Carbon", "Carbon", "Epic", "Level", { 44, 44, 46 }, { 32, 32, 34 }, { 90, 92, 96 }),
	skin("Ember", "Ember", "Legendary", "Level", { 200, 84, 30 }, { 60, 30, 24 }, { 120, 60, 30 }),
	skin("Aurora", "Aurora", "Legendary", "Level", { 70, 190, 160 }, { 90, 70, 170 }, { 60, 80, 100 }),
	skin("Laurel", "Laurel", "Legendary", "Level", { 236, 214, 150 }, { 120, 90, 50 }, { 250, 220, 130 }),
	-- Crate skins (every gun).
	skin("Slate", "Slate", "Common", "Crate", { 90, 96, 104 }, { 70, 74, 80 }, { 50, 52, 56 }),
	skin("Sandstone", "Sandstone", "Common", "Crate", { 176, 150, 110 }, { 140, 116, 84 }, { 70, 66, 60 }),
	skin("Moss", "Moss", "Common", "Crate", { 80, 96, 60 }, { 60, 70, 44 }, { 56, 58, 50 }),
	skin("Tigerline", "Tigerline", "Rare", "Crate", { 196, 120, 40 }, { 40, 34, 28 }, { 60, 56, 50 }),
	skin("Rust", "Rust", "Rare", "Crate", { 130, 70, 44 }, { 90, 52, 36 }, { 100, 64, 44 }),
	skin("Glacier", "Glacier", "Rare", "Crate", { 150, 200, 220 }, { 110, 150, 170 }, { 90, 110, 120 }),
	skin("Venom", "Venom", "Epic", "Crate", { 110, 200, 60 }, { 30, 40, 28 }, { 50, 70, 40 }),
	skin("Royal", "Royal", "Epic", "Crate", { 80, 40, 130 }, { 200, 170, 80 }, { 60, 50, 80 }),
	skin(
		"Obsidian",
		"Obsidian Gold",
		"Legendary",
		"Crate",
		{ 18, 18, 20 },
		{ 200, 160, 60 },
		{ 220, 180, 80 }
	),
	-- Outfits: the default, career challenges, level rewards and crates.
	outfit("Recruit", "Recruit", "Common", "Default", { 96, 104, 84 }, { 72, 76, 64 }),
	outfit("Field", "Field", "Common", "Challenge", { 110, 104, 76 }, { 80, 74, 56 }),
	outfit("MarksmanKit", "Marksman", "Rare", "Challenge", { 70, 80, 64 }, { 60, 52, 44 }),
	outfit("Veteran", "Veteran", "Rare", "Challenge", { 84, 70, 56 }, { 50, 50, 54 }),
	outfit("Sharpshooter", "Sharpshooter", "Epic", "Challenge", { 40, 54, 70 }, { 34, 36, 40 }),
	outfit("Elite", "Elite", "Legendary", "Challenge", { 30, 30, 34 }, { 22, 22, 26 }),
	outfit("Urban", "Urban", "Common", "Level", { 120, 124, 130 }, { 70, 72, 78 }),
	outfit("Woodland", "Woodland", "Common", "Level", { 70, 90, 56 }, { 60, 70, 46 }),
	outfit("Desert", "Desert", "Rare", "Level", { 190, 164, 120 }, { 150, 126, 92 }),
	outfit("Officer", "Officer", "Epic", "Level", { 60, 70, 60 }, { 40, 44, 40 }),
	outfit("Night", "Night", "Rare", "Level", { 30, 34, 44 }, { 24, 26, 32 }),
	outfit("Snowfield", "Snowfield", "Rare", "Level", { 220, 224, 228 }, { 180, 186, 192 }),
	outfit("Shadow", "Shadow", "Epic", "Level", { 20, 20, 24 }, { 40, 40, 46 }),
	outfit("Vanguard", "Vanguard", "Epic", "Level", { 110, 40, 36 }, { 50, 46, 44 }),
	outfit("Commander", "Commander", "Legendary", "Level", { 50, 56, 72 }, { 30, 32, 40 }),
	outfit("Drab", "Drab", "Common", "Crate", { 100, 96, 86 }, { 80, 76, 68 }),
	outfit("Charcoal", "Charcoal", "Common", "Crate", { 56, 56, 58 }, { 44, 44, 46 }),
	outfit("Coastal", "Coastal", "Rare", "Crate", { 70, 110, 130 }, { 190, 180, 150 }),
	outfit("Highland", "Highland", "Rare", "Crate", { 90, 70, 50 }, { 60, 70, 56 }),
	outfit("Nightwatch", "Nightwatch", "Epic", "Crate", { 36, 40, 60 }, { 26, 28, 40 }),
	outfit("Sovereign", "Sovereign", "Legendary", "Crate", { 120, 20, 30 }, { 200, 170, 80 }),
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
