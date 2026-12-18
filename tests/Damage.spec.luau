--!strict
-- Unit tests for the shared damage model. The Warden M5 profile is read from its
-- data file, so the expected values below pin the GDD roster numbers: if someone
-- changes the data file, these tests say so. The Halberd has no data file until M4.

local Damage = require("../src/shared/Combat/Damage")
local WardenM5 = require("../src/shared/Weapons/Data/WardenM5")
local T = require("./lib/TestKit")

local wardenM5: Damage.DamageProfile = WardenM5.damage

local halberd: Damage.DamageProfile = {
	maxDamage = 105,
	minDamage = 90,
	falloffStart = 300,
	falloffEnd = 600,
	headMultiplier = 2.0,
}

T.describe("Damage.atDistance", function()
	T.it("deals full damage inside the falloff start", function()
		T.equal(Damage.atDistance(wardenM5, 0), 28)
		T.equal(Damage.atDistance(wardenM5, 80), 28)
	end)

	T.it("deals minimum damage beyond the falloff end", function()
		T.equal(Damage.atDistance(wardenM5, 200), 20)
		T.equal(Damage.atDistance(wardenM5, 5000), 20)
	end)

	T.it("interpolates linearly between start and end", function()
		T.near(Damage.atDistance(wardenM5, 140), 24, 1e-9)
	end)

	T.it("rejects negative or non-finite distances", function()
		T.throws(function()
			Damage.atDistance(wardenM5, -1)
		end)
		T.throws(function()
			Damage.atDistance(wardenM5, 0 / 0)
		end)
		T.throws(function()
			Damage.atDistance(wardenM5, math.huge)
		end)
	end)
end)

T.describe("Damage.forHit", function()
	T.it("applies the head multiplier", function()
		T.near(Damage.forHit(wardenM5, 10, "Head"), 39.2, 1e-9)
	end)

	T.it("applies 0.9 to limbs and 1.0 to the torso", function()
		T.equal(Damage.forHit(wardenM5, 10, "Torso"), 28)
		T.near(Damage.forHit(wardenM5, 10, "Limb"), 25.2, 1e-9)
	end)

	T.it("rejects an unknown hit zone", function()
		T.throws(function()
			Damage.forHit(wardenM5, 10, "Elbow" :: any)
		end)
	end)
end)

T.describe("Damage.shotsToKill", function()
	T.it("matches the GDD: Warden M5 needs 4 torso shots up close, 5 at long range", function()
		T.equal(Damage.shotsToKill(wardenM5, 10, "Torso"), 4)
		T.equal(Damage.shotsToKill(wardenM5, 300, "Torso"), 5)
	end)

	T.it("matches the GDD: Halberd kills in one torso shot within 300 studs, not beyond", function()
		T.equal(Damage.shotsToKill(halberd, 300, "Torso"), 1)
		T.equal(Damage.shotsToKill(halberd, 600, "Torso"), 2)
		T.equal(Damage.shotsToKill(halberd, 600, "Head"), 1)
	end)
end)

T.describe("Damage.timeToKill", function()
	T.it("matches the GDD close-range TTK for the Warden M5 at 750 RPM", function()
		T.near(Damage.timeToKill(wardenM5, 750, 10, "Torso"), 0.24, 1e-9)
	end)

	T.it("is zero for a one-shot kill", function()
		T.equal(Damage.timeToKill(halberd, 50, 100, "Torso"), 0)
	end)
end)

T.describe("Damage.regenerate (GDD: health regenerates after 5 s without damage)", function()
	T.it("does nothing until 5 s after the last damage", function()
		T.equal(Damage.regenerate(40, 100, 4.9, 1), 40)
	end)

	T.it("heals at the regen rate once the delay has passed", function()
		T.near(Damage.regenerate(40, 100, 5, 0.5), 40 + Damage.REGEN_PER_SECOND * 0.5, 1e-9)
	end)

	T.it("never heals above full or revives the dead", function()
		T.equal(Damage.regenerate(99, 100, 10, 1), 100)
		T.equal(Damage.regenerate(0, 100, 10, 1), 0)
	end)
end)

return T.finish()
