--!strict
-- Weapon data: every config validates, the validator rejects bad data, and the
-- computed time to kill matches the GDD launch roster table.

local Damage = require("../src/shared/Combat/Damage")
local Registry = require("../src/shared/Weapons/Registry")
local WeaponConfig = require("../src/shared/Weapons/WeaponConfig")
local T = require("./lib/TestKit")

-- Close-range torso TTK from the GDD roster (Weapon framework > Launch roster).
local GDD_CLOSE_TTK: { [string]: number } = {
	WardenM5 = 0.24,
	P9Service = 0.40,
}

local function validConfig(): WeaponConfig.Config
	return table.clone(Registry.get("WardenM5") :: WeaponConfig.Config)
end

T.describe("Registry", function()
	T.it("loads all six M3 weapons", function()
		T.equal(#Registry.all(), 6)
		T.equal((Registry.get("WardenM5") :: WeaponConfig.Config).slot, "Primary")
		T.equal((Registry.get("P9Service") :: WeaponConfig.Config).slot, "Secondary")
	end)

	T.it("returns nil for an unknown id", function()
		T.equal(Registry.get("NotAGun"), nil)
	end)

	T.it("freezes configs so gameplay code cannot change them", function()
		T.throws(function()
			(Registry.get("WardenM5") :: any).fireRateRpm = 5000
		end)
	end)
end)

T.describe("WeaponConfig.validate", function()
	T.it("accepts every shipped weapon", function()
		for _, config in Registry.all() do
			T.equal(#WeaponConfig.validate(config), 0)
		end
	end)

	T.it("rejects a draw time outside 0.3–0.9 s", function()
		local config = validConfig()
		config.drawSeconds = 1.5
		T.equal(#WeaponConfig.validate(config), 1)
	end)

	T.it("rejects NaN and infinite numbers", function()
		local config = validConfig()
		config.fireRateRpm = 0 / 0
		config.magazineSize = math.huge
		T.equal(#WeaponConfig.validate(config), 2)
	end)

	T.it("rejects falloff that ends before it starts", function()
		local config = validConfig()
		config.damage = table.clone(config.damage)
		config.damage.falloffEnd = 10
		T.equal(#WeaponConfig.validate(config), 1)
	end)

	T.it("rejects an unknown fire mode and an empty list", function()
		local config = validConfig()
		config.fireModes = { "Laser" :: any }
		T.equal(#WeaponConfig.validate(config), 1)
		config.fireModes = {}
		T.equal(#WeaponConfig.validate(config), 1)
	end)

	T.it("rejects a missing recoil or spread profile", function()
		local config: any = validConfig()
		config.recoil = nil
		config.spread = nil
		T.equal(#WeaponConfig.validate(config), 2)
	end)

	T.it("rejects an empty sideways recoil pattern", function()
		local config: any = validConfig()
		config.recoil = table.clone(config.recoil)
		config.recoil.horizontalDegrees = {}
		T.equal(#WeaponConfig.validate(config), 1)
	end)

	T.it("requires burst count and cooldown when the weapon has a burst mode", function()
		local config = validConfig()
		config.fireModes = { "Burst" }
		T.equal(#WeaponConfig.validate(config), 2)
		config.burstCount = 3
		config.burstCooldownSeconds = 0.2
		T.equal(#WeaponConfig.validate(config), 0)
	end)

	T.it("rejects an impossible bullet speed", function()
		local config = validConfig()
		config.muzzleVelocity = 50
		T.equal(#WeaponConfig.validate(config), 1)
	end)
end)

T.describe("GDD balance numbers", function()
	T.it("matches the roster's close-range TTK for every weapon", function()
		for id, expected in GDD_CLOSE_TTK do
			local config = Registry.get(id) :: WeaponConfig.Config
			local ttk = Damage.timeToKill(config.damage, config.fireRateRpm, 10, "Torso")
			T.near(ttk, expected, 0.005)
		end
	end)
end)

T.describe("GDD launch roster (M3 additions)", function()
	-- id -> { maxDamage, minDamage, falloffStart, falloffEnd, rpm, magazine, tactical, empty, ads }
	local ROSTER: { [string]: { number } } = {
		Vexa9 = { 24, 14, 30, 90, 950, 32, 1.8, 2.3, 0.18 },
		HammerLMG = { 32, 24, 90, 250, 650, 100, 5.5, 6.5, 0.42 },
		Halberd338 = { 105, 90, 300, 600, 50, 5, 2.8, 3.4, 0.45 },
		Breaker12 = { 18, 6, 15, 45, 70, 6, 0.5, 0.5, 0.22 },
	}

	T.it("matches the roster table for every new weapon", function()
		for id, row in ROSTER do
			local config = Registry.get(id) :: WeaponConfig.Config
			local damage = config.damage
			local actual = {
				damage.maxDamage,
				damage.minDamage,
				damage.falloffStart,
				damage.falloffEnd,
				config.fireRateRpm,
				config.magazineSize,
				config.reloadTacticalSeconds,
				config.reloadEmptySeconds,
				config.adsSeconds,
			}
			for index, expected in row do
				T.near(actual[index], expected, 1e-9)
			end
		end
	end)

	T.it("gives the sniper a 2.0 head multiplier and the shotgun 8 pellets loaded one at a time", function()
		T.equal((Registry.get("Halberd338") :: WeaponConfig.Config).damage.headMultiplier, 2.0)
		local breaker = Registry.get("Breaker12") :: WeaponConfig.Config
		T.equal(breaker.pellets, 8)
		T.equal(breaker.reloadPerRoundSeconds, 0.5)
	end)

	T.it("requires a pellet cone on multi-pellet weapons and only on them", function()
		local shotgun = table.clone(Registry.get("Breaker12") :: WeaponConfig.Config)
		shotgun.pelletSpreadDegrees = nil
		T.equal(#WeaponConfig.validate(shotgun) > 0, true)
		local rifle = validConfig()
		rifle.pelletSpreadDegrees = 3
		T.equal(#WeaponConfig.validate(rifle) > 0, true)
	end)
end)

return T.finish()
