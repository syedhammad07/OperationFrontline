--!strict
-- Merit packs sold for Robux (docs/M5_DESIGN.md, Merits). Merits only unlock
-- guns early; they never buy crates, so no paid random items exist.
--
-- productId is the developer product's id, created in the Creator Dashboard
-- (Monetization > Developer Products) once the place is published. While it
-- is nil the pack is hidden and the server grants nothing for it.

export type Pack = {
	read id: string,
	read displayName: string,
	read merits: number,
	read productId: number?,
}

local PACKS: { Pack } = {
	{ id = "Small", displayName = "1,000 Merits", merits = 1000, productId = nil },
	{ id = "Medium", displayName = "3,000 Merits", merits = 3000, productId = nil },
	{ id = "Large", displayName = "8,000 Merits", merits = 8000, productId = nil },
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
