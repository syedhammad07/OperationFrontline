--!strict
-- Merit packs sold for Robux (docs/M5_DESIGN.md, Merits). Merits only unlock
-- guns early; they never buy crates, so no paid random items exist.
--
-- productId is the developer product's id on the published experience
-- (created 2026-12-20, off sale at first; prices 25 / 65 / 149 Robux are set
-- on Roblox, not here). While it is nil the pack is hidden and the server
-- grants nothing for it. The shop also hides a pack whose product is off sale
-- (CareerPanel), so switching it on sale in the Creator Dashboard needs no
-- code change.

export type Pack = {
	read id: string,
	read displayName: string,
	read merits: number,
	read productId: number?,
}

local PACKS: { Pack } = {
	{ id = "Small", displayName = "1,000 Merits", merits = 1000, productId = 3748793768 },
	{ id = "Medium", displayName = "3,000 Merits", merits = 3000, productId = 3748793819 },
	{ id = "Large", displayName = "8,000 Merits", merits = 8000, productId = 3748793828 },
}

local MeritPacks = {}

-- Packs that can be bought (their developer product exists).
function MeritPacks.available(): { Pack }
	local out = {}
	for _, pack in PACKS do
		if pack.productId then
			table.insert(out, pack)
		end
	end
	return out
end

-- The pack sold as this developer product, if any.
function MeritPacks.forProduct(productId: number): Pack?
	for _, pack in PACKS do
		if pack.productId == productId then
			return pack
		end
	end
	return nil
end

return MeritPacks
