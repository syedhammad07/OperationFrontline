--!strict
-- The numbers and words on the loadout screen come from the real gun data.

local Attachments = require("../src/shared/Weapons/Attachments")
local Registry = require("../src/shared/Weapons/Registry")
local T = require("./lib/TestKit")
local WeaponStats = require("../src/shared/Weapons/WeaponStats")

local function rowOf(config: any, id: string): any
	for _, row in WeaponStats.rows(config) do
		if row.id == id then
			return row
		end
	end
	error(`no row {id}`)
end

T.describe("WeaponStats", function()
	T.it("gives every gun a class, a summary and bars between 0 and 1", function()
		for _, config in Registry.all() do
			T.equal(WeaponStats.summary(config.id) ~= "", true)
			T.equal(table.find(WeaponStats.CLASSES, config.class) ~= nil, true)
			T.equal(WeaponStats.SHORT_CLASS_NAMES[config.class] ~= nil, true)
			for _, row in WeaponStats.rows(config) do
				T.equal(row.score > 0 and row.score <= 1, true)
				T.equal(#row.text > 0, true)
			end
		end
	end)

	T.it("draws the longest bar for the best gun, even when lower is better", function()
		for _, id in { "damage", "recoil", "aim", "reload" } do
			local best: any
			for _, config in Registry.all() do
				local row = rowOf(config, id)
				if not best or WeaponStats.compare(id, row.value, best.value) > 0 then
					best = row
				end
			end
			T.equal(math.abs(best.score - 1) < 1e-6, true)
		end
	end)

	T.it("shows the gun's own numbers", function()
		local warden = assert(Registry.get("WardenM5"))
		T.equal(rowOf(warden, "damage").text, "28")
		T.equal(rowOf(warden, "fireRate").text, "750 rpm")
		T.equal(rowOf(warden, "magazine").value, warden.magazineSize)
	end)

	T.it("changes with what is fitted", function()
		local warden = assert(Registry.get("WardenM5"))
		local fitted = assert(Attachments.build(warden, { "ExtendedMag", "VerticalGrip" }))
		local function verdict(id: string): number
			return WeaponStats.compare(id, rowOf(fitted, id).value, rowOf(warden, id).value)
		end
		T.equal(verdict("magazine"), 1)
		T.equal(verdict("recoil"), 1)
		T.equal(verdict("reload"), -1)
		T.equal(verdict("aim"), -1)
		T.equal(verdict("damage"), 0)
	end)

	T.it("says something true about every attachment", function()
		for _, attachment in Attachments.all() do
			local effects = WeaponStats.effects(attachment)
			T.equal(#effects > 0, true)
			local changes = 0
			for _, percent in attachment.mods do
				changes += if percent ~= 0 then 1 else 0
			end
			T.equal(#effects >= changes, true)
		end
		local grip = WeaponStats.effects(assert(Attachments.get("VerticalGrip")))
		T.equal(grip[1].text, "-12% upward recoil")
		T.equal(grip[1].good, true)
		T.equal(grip[2].good, false)
	end)
end)

return T.finish()
