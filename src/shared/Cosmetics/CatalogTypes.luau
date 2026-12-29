--!strict
-- The shape of a cosmetic, shared by Catalog and the item lists it gathers.

export type Kind = "Skin" | "Outfit" | "Headgear" | "Card" | "Title" | "KillEffect" | "Charm" | "Sight"
export type Rarity = "Common" | "Rare" | "Epic" | "Legendary"
export type Source = "Default" | "Challenge" | "Level" | "Crate" | "Shop"
export type RGB = { number }

-- How a skin covers a gun, when it is more than three flat colours (SkinPaint).
export type Finish = {
	pattern: "Solid" | "Camo" | "Fade",
	tones: { RGB }?, -- Camo and Fade: spread over body and furniture
	materials: { [string]: string }?, -- body / furniture / metal → Roblox material
}

export type Item = {
	id: string,
	kind: Kind,
	displayName: string,
	rarity: Rarity,
	source: Source,
	-- Skins: body, furniture, metal. Outfits: shirt, pants, and optionally
	-- carrier, pouch, leather. Headgear: main, trim. Cards: a, b (the two
	-- banner colours). Titles: text. Kill effects: main, glow. Charms: main.
	-- Sights: main.
	colors: { [string]: RGB },
	-- Outfits: the rig (SoldierGear); headgear: its shape (Headgear); cards:
	-- the banner pattern; kill effects: the burst; charms: the shape.
	style: string?,
	-- Cards: the motto; titles: the words shown under the name.
	text: string?,
	finish: Finish?, -- skins only
	price: number?, -- in Merits, for items whose source is "Shop"
}

return {}
