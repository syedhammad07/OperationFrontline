--!strict
-- Merit packs sold for Robux (docs/M5_DESIGN.md, Merits; KI-050): each pack
-- points at its developer product on the published experience, and a
-- receipt maps back to the pack that grants the right number of Merits.

local MeritPacks = require("../src/shared/Progression/MeritPacks")
local T = require("./lib/TestKit")

-- Created on Roblox 2026-12-20 (universe 10791395953), off sale at first.
local EXPECTED: { [string]: { productId: number, merits: number } } = {
	Small = { productId = 3748793768, merits = 1000 },
	Medium = { productId = 3748793819, merits = 3000 },
	Large = { productId = 3748793828, merits = 8000 },
}

T.describe("Merit packs", function()
	T.it("offers all three packs once their products exist", function()
		T.equal(#MeritPacks.available(), 3)
	end)

	T.it("gives every pack its own developer product id", function()
		for _, pack in MeritPacks.available() do
			local expected = EXPECTED[pack.id]
			T.equal(expected ~= nil, true)
			T.equal(pack.productId, expected.productId)
			T.equal(pack.merits, expected.merits)
		end
	end)

	T.it("maps a receipt's product id back to its pack", function()
		for id, expected in EXPECTED do
			local pack = MeritPacks.forProduct(expected.productId)
			T.equal(pack and pack.id, id)
		end
	end)

	T.it("grants nothing for an unknown product id", function()
		T.equal(MeritPacks.forProduct(1), nil)
	end)
end)

return T.finish()
