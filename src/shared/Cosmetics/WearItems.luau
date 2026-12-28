--!strict
-- Everything a soldier can wear: outfits (uniform colours, a rig and the colour
-- of its webbing) and headgear (Headgear draws each style). Looks only: no
-- outfit or hat changes a hitbox. Where each comes from is in Progression/Rewards.

local CatalogTypes = require("./CatalogTypes")

type Item = CatalogTypes.Item
type Rarity = CatalogTypes.Rarity
type RGB = CatalogTypes.RGB
type Source = CatalogTypes.Source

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

local function kitted(
	id: string,
	name: string,
	rarity: Rarity,
	source: Source,
	rig: string,
	shirt: RGB,
	pants: RGB,
	carrier: RGB,
	pouch: RGB
): Item
	local item = outfit(id, name, rarity, source, shirt, pants)
	item.style = rig
	item.colors.carrier = carrier
	item.colors.pouch = pouch
	return item
end

local function headgear(
	id: string,
	name: string,
	rarity: Rarity,
	source: Source,
	style: string,
	main: RGB,
	trim: RGB
): Item
	return {
		id = id,
		kind = "Headgear",
		displayName = name,
		rarity = rarity,
		source = source,
		colors = { main = main, trim = trim },
		style = style,
	}
end

local WORN: { Item } = {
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
	-- M9: outfits with a rig of their own and webbing in its own colours.
	kitted(
		"Scout",
		"Scout",
		"Common",
		"Level",
		"Light",
		{ 128, 122, 92 },
		{ 88, 84, 68 },
		{ 104, 86, 58 },
		{ 70, 56, 40 }
	),
	kitted(
		"Ranger",
		"Ranger",
		"Rare",
		"Level",
		"Light",
		{ 78, 92, 66 },
		{ 96, 86, 64 },
		{ 62, 54, 40 },
		{ 104, 74, 46 }
	),
	kitted(
		"Breacher",
		"Breacher",
		"Epic",
		"Level",
		"Heavy",
		{ 44, 48, 54 },
		{ 36, 38, 44 },
		{ 24, 25, 28 },
		{ 88, 92, 98 }
	),
	kitted(
		"Paratrooper",
		"Paratrooper",
		"Rare",
		"Level",
		"Standard",
		{ 112, 108, 78 },
		{ 92, 88, 64 },
		{ 84, 70, 44 },
		{ 108, 34, 40 }
	),
	kitted(
		"Raider",
		"Raider",
		"Epic",
		"Level",
		"Light",
		{ 34, 58, 66 },
		{ 28, 34, 42 },
		{ 20, 24, 28 },
		{ 52, 92, 100 }
	),
	kitted(
		"Juggernaut",
		"Juggernaut",
		"Legendary",
		"Level",
		"Heavy",
		{ 66, 70, 58 },
		{ 48, 50, 44 },
		{ 38, 40, 34 },
		{ 150, 112, 40 }
	),
	kitted(
		"Contractor",
		"Contractor",
		"Common",
		"Crate",
		"Light",
		{ 126, 130, 136 },
		{ 146, 124, 92 },
		{ 92, 78, 58 },
		{ 74, 64, 50 }
	),
	kitted(
		"Digger",
		"Digger",
		"Common",
		"Crate",
		"Standard",
		{ 164, 140, 98 },
		{ 118, 98, 68 },
		{ 96, 80, 54 },
		{ 122, 94, 58 }
	),
	kitted(
		"Harbour",
		"Harbour",
		"Rare",
		"Crate",
		"Light",
		{ 44, 62, 92 },
		{ 188, 180, 160 },
		{ 28, 38, 58 },
		{ 196, 92, 40 }
	),
	kitted(
		"Frostguard",
		"Frostguard",
		"Rare",
		"Crate",
		"Standard",
		{ 206, 214, 220 },
		{ 150, 162, 172 },
		{ 118, 130, 142 },
		{ 66, 88, 108 }
	),
	kitted(
		"Redline",
		"Redline",
		"Epic",
		"Crate",
		"Heavy",
		{ 58, 56, 58 },
		{ 42, 40, 44 },
		{ 128, 28, 32 },
		{ 30, 28, 30 }
	),
	kitted(
		"GildedGuard",
		"Gilded Guard",
		"Legendary",
		"Crate",
		"Heavy",
		{ 34, 36, 48 },
		{ 26, 28, 36 },
		{ 206, 162, 62 },
		{ 74, 58, 30 }
	),
	kitted(
		"Warlord",
		"Warlord",
		"Legendary",
		"Challenge",
		"Heavy",
		{ 92, 32, 30 },
		{ 46, 40, 38 },
		{ 30, 28, 28 },
		{ 168, 132, 60 }
	),
	-- Headgear: hats, helmets and masks, worn with any outfit.
	headgear("FieldCap", "Field Cap", "Common", "Level", "Cap", { 92, 98, 70 }, { 58, 62, 46 }),
	headgear("Watchcap", "Watch Cap", "Common", "Level", "Beanie", { 52, 54, 58 }, { 38, 40, 44 }),
	headgear("BoonieHat", "Boonie Hat", "Rare", "Level", "Boonie", { 166, 144, 104 }, { 96, 80, 56 }),
	headgear("CombatHelmet", "Combat Helmet", "Rare", "Level", "Helmet", { 88, 94, 70 }, { 44, 46, 40 }),
	headgear("MaroonBeret", "Maroon Beret", "Rare", "Level", "Beret", { 116, 30, 42 }, { 214, 178, 84 }),
	headgear("Operator", "Operator", "Epic", "Level", "Goggles", { 42, 44, 48 }, { 236, 150, 48 }),
	headgear("Phantom", "Phantom", "Legendary", "Level", "Hood", { 34, 34, 40 }, { 20, 20, 24 }),
	headgear("SandCap", "Sand Cap", "Common", "Crate", "Cap", { 192, 168, 124 }, { 132, 110, 78 }),
	headgear("Comms", "Comms Headset", "Common", "Crate", "Headset", { 48, 50, 54 }, { 96, 100, 74 }),
	headgear("Balaclava", "Balaclava", "Rare", "Crate", "Balaclava", { 38, 40, 44 }, { 26, 28, 30 }),
	headgear("ArcticMask", "Arctic Mask", "Rare", "Crate", "Balaclava", { 224, 228, 232 }, { 176, 184, 192 }),
	headgear("GreenBeret", "Green Beret", "Rare", "Crate", "Beret", { 42, 74, 50 }, { 208, 210, 214 }),
	headgear("DuneRider", "Dune Rider", "Epic", "Crate", "Goggles", { 178, 150, 104 }, { 90, 190, 220 }),
	headgear("Grin", "The Grin", "Epic", "Crate", "Skull", { 28, 28, 32 }, { 226, 222, 208 }),
	headgear("GoldenHelm", "Golden Helm", "Legendary", "Crate", "Helmet", { 226, 178, 66 }, { 60, 48, 28 }),
	headgear("Deadeye", "Deadeye", "Epic", "Challenge", "Boonie", { 56, 62, 48 }, { 150, 34, 34 }),
	headgear("RedCrown", "Red Crown", "Legendary", "Challenge", "Helmet", { 146, 26, 32 }, { 226, 182, 78 }),
}

return WORN
