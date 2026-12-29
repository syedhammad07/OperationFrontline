--!strict
-- Every gun skin: its colours, and for some a pattern or a material (SkinPaint).
-- Skins are looks only; where each comes from is in Progression/Rewards.

local CatalogTypes = require("./CatalogTypes")

type Item = CatalogTypes.Item
type Rarity = CatalogTypes.Rarity
type RGB = CatalogTypes.RGB
type Source = CatalogTypes.Source
type Finish = CatalogTypes.Finish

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

-- A skin that is more than three flat colours. The colours are what the menus
-- show and what pieces the pattern skips are painted.
local function finished(
	id: string,
	name: string,
	rarity: Rarity,
	source: Source,
	body: RGB,
	furniture: RGB,
	metal: RGB,
	finish: Finish
): Item
	local item = skin(id, name, rarity, source, body, furniture, metal)
	item.finish = finish
	return item
end

local SKINS: { Item } = {
	-- The thank-you for a second finished match (Rewards.THANKS_SKIN).
	finished(
		"FirstTour",
		"First Tour",
		"Rare",
		"Challenge",
		{ 44, 92, 104 },
		{ 206, 158, 92 },
		{ 72, 76, 82 },
		{
			pattern = "Fade",
			tones = { { 28, 54, 74 }, { 44, 104, 112 }, { 196, 160, 104 }, { 224, 186, 122 } },
			materials = { metal = "Metal" },
		}
	),
	-- For a stamp from every city (Progression/Passport): passport cover and gilt.
	finished(
		"GrandTour",
		"Grand Tour",
		"Legendary",
		"Challenge",
		{ 26, 44, 92 },
		{ 116, 26, 44 },
		{ 222, 184, 92 },
		{
			pattern = "Fade",
			tones = { { 20, 36, 84 }, { 72, 30, 78 }, { 128, 28, 46 }, { 222, 184, 92 } },
			materials = { metal = "Foil" },
		}
	),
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
	-- M9: skins with a pattern or a material.
	finished(
		"Canvas",
		"Field Weave",
		"Common",
		"Level",
		{ 238, 218, 172 },
		{ 206, 180, 134 },
		{ 92, 84, 70 },
		{
			pattern = "Solid",
			materials = { body = "Fabric", furniture = "Fabric" },
		}
	),
	finished(
		"WoodlandCamo",
		"Woodland Camo",
		"Common",
		"Level",
		{ 128, 140, 88 },
		{ 134, 120, 84 },
		{ 44, 46, 40 },
		{
			pattern = "Camo",
			tones = { { 128, 140, 88 }, { 110, 126, 78 }, { 138, 124, 86 } },
			materials = { body = "Pebble", furniture = "Pebble" },
		}
	),
	finished(
		"UrbanCamo",
		"Urban Camo",
		"Rare",
		"Level",
		{ 196, 200, 206 },
		{ 160, 164, 172 },
		{ 50, 52, 56 },
		{
			pattern = "Camo",
			tones = { { 196, 200, 206 }, { 168, 172, 180 }, { 214, 216, 220 } },
			materials = { body = "Pebble", furniture = "Pebble" },
		}
	),
	finished("Walnut", "Walnut", "Rare", "Level", { 74, 72, 70 }, { 112, 66, 36 }, { 128, 126, 122 }, {
		pattern = "Solid",
		materials = { furniture = "Wood", body = "Metal" },
	}),
	finished(
		"DesertCamo",
		"Desert Camo",
		"Rare",
		"Level",
		{ 236, 204, 148 },
		{ 208, 170, 116 },
		{ 92, 82, 68 },
		{
			pattern = "Camo",
			tones = { { 236, 204, 148 }, { 214, 178, 122 }, { 226, 200, 156 } },
			materials = { body = "Rock", furniture = "Rock" },
		}
	),
	finished(
		"SunsetFade",
		"Sunset Fade",
		"Epic",
		"Level",
		{ 240, 120, 60 },
		{ 150, 50, 110 },
		{ 60, 40, 66 },
		{
			pattern = "Fade",
			tones = { { 250, 176, 72 }, { 236, 92, 66 }, { 160, 48, 112 }, { 70, 34, 104 } },
		}
	),
	finished("Marble", "Marble", "Epic", "Level", { 232, 230, 226 }, { 206, 204, 202 }, { 190, 158, 88 }, {
		pattern = "Solid",
		materials = { body = "Marble", furniture = "Marble", metal = "Metal" },
	}),
	finished("Prism", "Prism", "Legendary", "Level", { 90, 160, 240 }, { 220, 80, 170 }, { 236, 236, 244 }, {
		pattern = "Fade",
		tones = { { 236, 72, 84 }, { 244, 176, 62 }, { 92, 204, 112 }, { 62, 146, 236 }, { 158, 82, 222 } },
	}),
	finished(
		"Splinter",
		"Splinter",
		"Rare",
		"Challenge",
		{ 112, 176, 156 },
		{ 84, 140, 128 },
		{ 52, 56, 58 },
		{
			pattern = "Camo",
			tones = { { 112, 176, 156 }, { 92, 152, 138 }, { 146, 192, 166 } },
			materials = { body = "Grass", furniture = "Grass" },
		}
	),
	finished(
		"Damascus",
		"Damascus",
		"Epic",
		"Challenge",
		{ 206, 210, 218 },
		{ 178, 184, 194 },
		{ 176, 180, 186 },
		{
			pattern = "Solid",
			materials = { body = "Granite", furniture = "Granite", metal = "Metal" },
		}
	),
	finished(
		"Diamond",
		"Diamond",
		"Legendary",
		"Challenge",
		{ 176, 226, 244 },
		{ 110, 178, 214 },
		{ 236, 246, 252 },
		{
			pattern = "Fade",
			tones = { { 224, 246, 254 }, { 148, 212, 240 }, { 96, 164, 214 } },
			materials = { body = "Ice", furniture = "Ice", metal = "Foil" },
		}
	),
	finished("Denim", "Denim", "Common", "Crate", { 126, 166, 226 }, { 104, 142, 204 }, { 190, 150, 92 }, {
		pattern = "Solid",
		materials = { body = "Fabric", furniture = "Fabric" },
	}),
	finished(
		"Concrete",
		"Concrete",
		"Common",
		"Crate",
		{ 142, 142, 138 },
		{ 104, 104, 102 },
		{ 72, 72, 72 },
		{
			pattern = "Solid",
			materials = { body = "Concrete", furniture = "Concrete" },
		}
	),
	finished(
		"Rustbucket",
		"Rustbucket",
		"Common",
		"Crate",
		{ 188, 150, 112 },
		{ 164, 128, 96 },
		{ 74, 62, 52 },
		{
			pattern = "Solid",
			materials = { body = "CorrodedMetal", furniture = "CorrodedMetal" },
		}
	),
	finished("NavyCamo", "Navy Camo", "Rare", "Crate", { 112, 150, 206 }, { 88, 122, 178 }, { 56, 62, 74 }, {
		pattern = "Camo",
		tones = { { 112, 150, 206 }, { 88, 122, 178 }, { 134, 166, 208 } },
		materials = { body = "Pebble", furniture = "Pebble" },
	}),
	finished("Rattler", "Rattler", "Rare", "Crate", { 226, 190, 104 }, { 202, 160, 84 }, { 52, 48, 40 }, {
		pattern = "Camo",
		tones = { { 226, 190, 104 }, { 206, 166, 88 } },
		materials = { body = "Grass", furniture = "Grass" },
	}),
	finished(
		"SnowLeopard",
		"Snow Leopard",
		"Rare",
		"Crate",
		{ 244, 244, 240 },
		{ 222, 224, 226 },
		{ 40, 40, 42 },
		{
			pattern = "Camo",
			tones = { { 244, 244, 240 }, { 226, 228, 230 } },
			materials = { body = "Grass", furniture = "Grass" },
		}
	),
	finished("Birch", "Birch", "Rare", "Crate", { 206, 186, 150 }, { 224, 206, 172 }, { 104, 98, 90 }, {
		pattern = "Solid",
		materials = { body = "WoodPlanks", furniture = "Wood" },
	}),
	finished(
		"OceanFade",
		"Ocean Fade",
		"Epic",
		"Crate",
		{ 40, 150, 180 },
		{ 30, 70, 130 },
		{ 150, 190, 200 },
		{
			pattern = "Fade",
			tones = { { 152, 232, 214 }, { 44, 160, 192 }, { 28, 84, 158 }, { 18, 34, 84 } },
		}
	),
	finished(
		"TreadPlate",
		"Tread Plate",
		"Epic",
		"Crate",
		{ 132, 136, 142 },
		{ 78, 82, 88 },
		{ 214, 168, 40 },
		{
			pattern = "Solid",
			materials = { body = "DiamondPlate", furniture = "DiamondPlate", metal = "Metal" },
		}
	),
	finished("Magma", "Magma", "Epic", "Crate", { 38, 32, 32 }, { 54, 38, 34 }, { 255, 98, 28 }, {
		pattern = "Solid",
		materials = { body = "Basalt", furniture = "Basalt", metal = "Neon" },
	}),
	finished(
		"GoldLeaf",
		"Gold Leaf",
		"Legendary",
		"Crate",
		{ 200, 140, 44 },
		{ 52, 38, 28 },
		{ 232, 190, 100 },
		{
			pattern = "Solid",
			materials = { body = "Metal", furniture = "SmoothPlastic", metal = "Foil" },
		}
	),
	finished(
		"BlackMarble",
		"Black Marble",
		"Legendary",
		"Crate",
		{ 40, 40, 44 },
		{ 28, 28, 32 },
		{ 226, 184, 84 },
		{
			pattern = "Solid",
			materials = { body = "Marble", furniture = "Marble", metal = "Foil" },
		}
	),
	finished("Voltage", "Voltage", "Legendary", "Crate", { 30, 34, 46 }, { 40, 46, 64 }, { 72, 240, 226 }, {
		pattern = "Solid",
		materials = { body = "Metal", furniture = "SmoothPlastic", metal = "Neon" },
	}),
}

return SKINS
