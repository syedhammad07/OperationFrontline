--!strict
-- Weapon slots and switching. Switch time is the new weapon's draw time.

local Loadout = require("../src/shared/Weapons/Loadout")
local Registry = require("../src/shared/Weapons/Registry")
local T = require("./lib/TestKit")

local function fresh(): Loadout.State
	return Loadout.new({ Primary = "WardenM5", Secondary = "P9Service" }, Registry.get, 0)
end

T.describe("Loadout", function()
	T.it("starts holding the primary, ready after its draw time", function()
		local state = fresh()
		T.equal(Loadout.equippedId(state), "WardenM5")
		T.equal(Loadout.isReady(state, 0.5), false)
		T.equal(Loadout.isReady(state, 0.6), true)
	end)

	T.it("switches to the secondary using the pistol's 0.35 s draw", function()
		local state = Loadout.requestSwitch(fresh(), "Secondary", Registry.get, 2)
		T.equal(Loadout.equippedId(state), "P9Service")
		T.equal(Loadout.isReady(state, 2.3), false)
		T.equal(Loadout.isReady(state, 2.35), true)
	end)

	T.it("ignores a switch to the slot already held", function()
		local state = fresh()
		local same = Loadout.requestSwitch(state, "Primary", Registry.get, 5)
		T.equal(same, state)
	end)

	T.it("can switch again mid-draw; the newest draw wins", function()
		local state = Loadout.requestSwitch(fresh(), "Secondary", Registry.get, 2)
		state = Loadout.requestSwitch(state, "Primary", Registry.get, 2.1)
		T.equal(Loadout.equippedId(state), "WardenM5")
		T.equal(Loadout.isReady(state, 2.6), false)
		T.equal(Loadout.isReady(state, 2.7), true)
	end)

	T.it("never changes the previous state (returns a new one)", function()
		local before = fresh()
		local after = Loadout.requestSwitch(before, "Secondary", Registry.get, 1)
		T.equal(before.equipped, "Primary")
		T.equal(after.equipped, "Secondary")
	end)

	T.it("rejects an unknown slot or weapon id", function()
		T.throws(function()
			Loadout.requestSwitch(fresh(), "Melee" :: any, Registry.get, 1)
		end)
		T.throws(function()
			Loadout.new({ Primary = "NotAGun", Secondary = "P9Service" }, Registry.get, 0)
		end)
	end)

	T.it("rejects a weapon placed in the wrong slot", function()
		T.throws(function()
			Loadout.new({ Primary = "P9Service", Secondary = "WardenM5" }, Registry.get, 0)
		end)
	end)

	T.it("gives the handling numbers movement needs", function()
		local handling = Loadout.handling(fresh(), Registry.get)
		T.equal(handling.moveSpeedMultiplier, 1.0)
		T.equal(handling.sprintToFireSeconds, 0.22)
	end)
end)

return T.finish()
