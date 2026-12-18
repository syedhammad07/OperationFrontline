--!strict
-- Spread: a hip-fire cone that grows while moving and jumping, cut to near
-- zero when aiming down sights (GDD, Weapon framework > Mechanics).

local Registry = require("../src/shared/Weapons/Registry")
local Spread = require("../src/shared/Combat/Spread")
local WeaponConfig = require("../src/shared/Weapons/WeaponConfig")
local T = require("./lib/TestKit")

local WARDEN = (Registry.get("WardenM5") :: WeaponConfig.Config).spread

T.describe("Spread.coneDegrees", function()
	T.it("standing still in hip fire uses the base cone", function()
		T.near(Spread.coneDegrees(WARDEN, 0, 0, true, false), 2.5, 1e-9)
	end)

	T.it("grows with movement speed and more again in the air", function()
		T.near(Spread.coneDegrees(WARDEN, 0, 0.5, true, false), 2.5 + 1, 1e-9)
		T.near(Spread.coneDegrees(WARDEN, 0, 1, false, false), 2.5 + 2 + 4, 1e-9)
		T.near(Spread.coneDegrees(WARDEN, 0, 3, true, false), 2.5 + 2, 1e-9) -- clamped at full speed
	end)

	T.it("crouching tightens hip fire", function()
		T.near(Spread.coneDegrees(WARDEN, 0, 0, true, true), 2.5 * 0.8, 1e-9)
	end)

	T.it("fully aimed uses the ADS cone, blending in between", function()
		T.near(Spread.coneDegrees(WARDEN, 1, 1, true, false), 0.15, 1e-9)
		T.near(Spread.coneDegrees(WARDEN, 0.5, 0, true, false), (2.5 + 0.15) / 2, 1e-9)
	end)
end)

T.describe("Spread.offset", function()
	T.it("never leaves the cone", function()
		math.randomseed(7)
		for _ = 1, 2000 do
			local pitch, yaw = Spread.offset(3, math.random(), math.random())
			T.equal(math.sqrt(pitch * pitch + yaw * yaw) <= math.rad(3) + 1e-12, true)
		end
	end)

	T.it("is zero for a zero cone", function()
		local pitch, yaw = Spread.offset(0, 0.4, 0.9)
		T.equal(pitch, 0)
		T.equal(yaw, 0)
	end)

	T.it("spreads evenly over the disc (about a quarter of shots inside half the radius)", function()
		math.randomseed(11)
		local inside = 0
		local samples = 4000
		for _ = 1, samples do
			local pitch, yaw = Spread.offset(2, math.random(), math.random())
			if math.sqrt(pitch * pitch + yaw * yaw) <= math.rad(1) then
				inside += 1
			end
		end
		T.near(inside / samples, 0.25, 0.03)
	end)
end)

return T.finish()
