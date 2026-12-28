--!strict
-- Weapon data: every config validates, the validator rejects bad data, and the
-- computed time to kill matches the GDD launch roster table.

local Damage = require("../src/shared/Combat/Damage")
local Registry = require("../src/shared/Weapons/Registry")
local TimeToKill = require("../src/shared/Combat/TimeToKill")
local WeaponConfig = require("../src/shared/Weapons/WeaponConfig")
local T = require("./lib/TestKit")

-- Close-range torso TTK from the GDD roster (Weapon framework > Launch roster).
local GDD_CLOSE_TTK: { [string]: number } = {
	WardenM5 = 0.24,
	P9Service = 0.40,
	KR7 = 0.20,
	RidgebackBR = 0.20, -- three intervals; the pause between bursts comes on top
	Vexa9 = 0.25,
	Kestrel45 = 0.26,
	Marshal14 = 0.40,
	HammerLMG = 0.28,
	Mag44 = 0.38,
}

local function validConfig(): WeaponConfig.Config
	return table.clone(Registry.get("WardenM5") :: WeaponConfig.Config)
end

T.describe("Registry", function()
	T.it("loads the full sixty-weapon roster (12 at launch, 8 in M5, 40 in M9)", function()
		T.equal(#Registry.all(), 60)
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

T.describe("blockedSlots", function()
	T.it("accepts known slots and refuses a misspelt one", function()
		local config = validConfig()
		config.blockedSlots = { "Magazine", "Stock" }
		T.equal(#WeaponConfig.validate(config), 0)
		config.blockedSlots = { "Mazgazine" }
		T.equal(#WeaponConfig.validate(config), 1)
	end)

	T.it("is the same slot list Attachments uses", function()
		local Attachments = require("../src/shared/Weapons/Attachments")
		T.equal(Attachments.SLOTS, WeaponConfig.ATTACHMENT_SLOTS)
	end)
end)

T.describe("GDD balance numbers", function()
	T.it("matches the roster's close-range TTK for every weapon", function()
		for id, expected in GDD_CLOSE_TTK do
			local config = Registry.get(id) :: WeaponConfig.Config
			local ttk = Damage.timeToKill(config.damage, config.fireRateRpm, 10, "Torso")
			T.near(ttk, expected, 0.006)
		end
	end)
end)

T.describe("GDD launch roster (M3 additions)", function()
	-- id -> { maxDamage, minDamage, falloffStart, falloffEnd, rpm, magazine, tactical, empty, ads }
	local ROSTER: { [string]: { number } } = {
		Vexa9 = { 24, 14, 30, 90, 950, 32, 1.8, 2.3, 0.18 },
		HammerLMG = { 32, 24, 90, 250, 650, 100, 5.5, 6.5, 0.42 },
		Halberd338 = { 105, 90, 300, 600, 50, 5, 2.8, 3.4, 0.45 },
		Breaker12 = { 18, 6, 18, 60, 70, 6, 0.5, 0.5, 0.22 },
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

T.describe("GDD launch roster (M4 additions)", function()
	-- id -> { maxDamage, minDamage, falloffStart, falloffEnd, rpm, magazine, tactical, empty, ads }
	local ROSTER: { [string]: { number } } = {
		KR7 = { 34, 24, 70, 180, 600, 30, 2.4, 3.0, 0.28 },
		RidgebackBR = { 33, 26, 90, 220, 900, 24, 2.2, 2.8, 0.27 },
		Kestrel45 = { 30, 18, 35, 100, 700, 25, 2.0, 2.5, 0.20 },
		Marshal14 = { 45, 38, 150, 350, 300, 15, 2.3, 2.9, 0.35 },
		Raptor12 = { 12, 5, 20, 60, 200, 8, 2.6, 3.2, 0.24 },
		Mag44 = { 55, 35, 40, 110, 160, 6, 2.6, 2.6, 0.20 },
	}
	local CLASSES: { [string]: { string } } = {
		KR7 = { "AssaultRifle", "Primary" },
		RidgebackBR = { "BurstRifle", "Primary" },
		Kestrel45 = { "SMG", "Primary" },
		Marshal14 = { "Marksman", "Primary" },
		Raptor12 = { "Shotgun", "Primary" },
		Mag44 = { "Pistol", "Secondary" },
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
			T.equal(config.class, CLASSES[id][1])
			T.equal(config.slot, CLASSES[id][2])
		end
	end)

	T.it("gives the Ridgeback a 3-round burst and the Raptor 8 pellets on semi-auto", function()
		local ridgeback = Registry.get("RidgebackBR") :: WeaponConfig.Config
		T.equal(ridgeback.fireModes[1], "Burst")
		T.equal(ridgeback.burstCount, 3)
		local raptor = Registry.get("Raptor12") :: WeaponConfig.Config
		T.equal(raptor.pellets, 8)
		T.equal(raptor.fireModes[1], "Semi")
	end)

	T.it("kills with two Raptor blasts up close (GDD: two quick shots, 0.30 s)", function()
		local raptor = Registry.get("Raptor12") :: WeaponConfig.Config
		local perBlast = raptor.damage.maxDamage * raptor.pellets
		local shots = math.ceil(100 / perBlast)
		T.equal(shots, 2)
		T.near((shots - 1) * 60 / raptor.fireRateRpm, 0.30, 1e-9)
	end)

	T.it("kills with one Breaker blast within 15 studs (GDD)", function()
		local breaker = Registry.get("Breaker12") :: WeaponConfig.Config
		T.equal(breaker.damage.maxDamage * breaker.pellets >= 100, true)
	end)
end)

T.describe("M5 roster additions (docs/M5_DESIGN.md)", function()
	-- id -> { maxDamage, minDamage, rpm, magazine }
	local ROSTER: { [string]: { number } } = {
		CorsairC8 = { 28, 20, 800, 30 },
		HornetMP = { 20, 11, 1100, 20 },
		WispPDW = { 26, 18, 850, 40 },
		Twinbore10 = { 20, 6, 240, 2 },
		Drover44 = { 62, 50, 100, 8 },
		Tribune762 = { 45, 34, 520, 20 },
		KiteB9 = { 30, 25, 680, 30 },
		Bastion50 = { 104, 70, 90, 7 },
	}

	T.it("matches the design table for every new gun", function()
		for id, row in ROSTER do
			local config = Registry.get(id) :: WeaponConfig.Config
			T.equal(config ~= nil, true)
			local actual =
				{ config.damage.maxDamage, config.damage.minDamage, config.fireRateRpm, config.magazineSize }
			for index, expected in row do
				T.near(actual[index], expected, 1e-9)
			end
		end
	end)

	T.it("gives each new gun the attachment slots it physically lacks", function()
		local function blocks(id: string, slot: string): boolean
			local blocked = (Registry.get(id) :: WeaponConfig.Config).blockedSlots
			return blocked ~= nil and table.find(blocked :: { string }, slot) ~= nil
		end
		T.equal(blocks("KiteB9", "Stock"), true)
		T.equal(blocks("Twinbore10", "Magazine"), true)
		T.equal(blocks("Drover44", "Magazine"), true)
		T.equal(blocks("HornetMP", "Barrel"), true)
	end)

	T.it("lets the Bastion kill with one chest shot only up close", function()
		local bastion = Registry.get("Bastion50") :: WeaponConfig.Config
		T.equal(TimeToKill.at(bastion, 100, "Torso").shots, 1)
		T.equal(TimeToKill.at(bastion, 100, "Stomach").shots, 2)
		T.equal(TimeToKill.at(bastion, 200, "Torso").shots, 2)
		T.equal(bastion.damage.minDamage * 2 >= 100, true)
		T.equal(bastion.damage.minDamage * bastion.damage.headMultiplier >= 100, true)
	end)

	T.it("lets the Drover kill with one headshot anywhere in its falloff", function()
		local drover = Registry.get("Drover44") :: WeaponConfig.Config
		T.equal(drover.damage.minDamage * drover.damage.headMultiplier >= 100, true)
	end)

	T.it("lets either Twinbore barrel kill up close", function()
		local twinbore = Registry.get("Twinbore10") :: WeaponConfig.Config
		T.equal(twinbore.damage.maxDamage * twinbore.pellets >= 100, true)
		T.equal(twinbore.pellets <= 12, true) -- the Fire remote carries at most 12 pellets
	end)
end)

T.describe("Balance limits (AUDIT_2026-12-22, B-09 to B-11)", function()
	local ONE_SHOT = { Sniper = true, Shotgun = true }
	-- The distance each class is meant to fight at.
	local HOME: { [string]: number } = {
		AssaultRifle = 80,
		BurstRifle = 80,
		SMG = 25,
		Sniper = 250,
		Marksman = 150,
		Shotgun = 15,
		LMG = 80,
		Pistol = 20,
	}

	T.it("kills no faster than 0.18 s with body shots, snipers and shotguns aside", function()
		for _, config in Registry.all() do
			if not ONE_SHOT[config.class] then
				T.equal(TimeToKill.at(config, 10, "Torso").seconds >= 0.18, true)
			end
		end
	end)

	T.it("lets every gun kill within 0.75 s at its own distance", function()
		for _, config in Registry.all() do
			T.equal(TimeToKill.at(config, HOME[config.class], "Torso").seconds <= 0.75, true)
		end
	end)

	T.it("needs the chest or head for a one-shot sniper kill", function()
		local halberd = Registry.get("Halberd338") :: WeaponConfig.Config
		T.equal(TimeToKill.at(halberd, 100, "Torso").shots, 1)
		T.equal(TimeToKill.at(halberd, 100, "Stomach").shots, 2)
		T.equal(TimeToKill.at(halberd, 100, "Limb").shots, 2)
	end)

	T.it("makes a Ridgeback burst kill only with a headshot in it", function()
		local ridgeback = Registry.get("RidgebackBR") :: WeaponConfig.Config
		T.equal(TimeToKill.at(ridgeback, 50, "Torso").shots, 4)
		T.near(TimeToKill.at(ridgeback, 50, "Torso").seconds, 0.5, 0.01)
		local burst = 2 * ridgeback.damage.maxDamage + Damage.forHit(ridgeback.damage, 50, "Head")
		T.equal(burst >= 100, true)
	end)

	T.it("keeps the Kite and the Warden from being the same gun", function()
		local kite = Registry.get("KiteB9") :: WeaponConfig.Config
		local warden = Registry.get("WardenM5") :: WeaponConfig.Config
		T.equal(TimeToKill.at(kite, 30, "Torso").seconds > TimeToKill.at(warden, 30, "Torso").seconds, true)
		T.equal(TimeToKill.at(kite, 220, "Torso").seconds < TimeToKill.at(warden, 220, "Torso").seconds, true)
	end)
end)

-- What a player weighs up when choosing between two guns of a class. Higher is
-- better for every number here.
local function merits(config: WeaponConfig.Config): { number }
	local home = { 10, 60, 150, 300 }
	local list = {}
	for _, range in home do
		table.insert(list, -TimeToKill.at(config, range, "Torso").seconds)
		table.insert(list, -TimeToKill.at(config, range, "Torso").shots)
	end
	for _, value in
		{
			config.damage.maxDamage * config.pellets,
			config.fireRateRpm,
			config.magazineSize,
			-(config.reloadPerRoundSeconds or 0) * config.magazineSize - config.reloadTacticalSeconds,
			-config.adsSeconds,
			-config.sprintToFireSeconds,
			config.moveSpeedMultiplier,
			config.muzzleVelocity,
			-config.recoil.verticalDegrees,
			-config.spread.hipDegrees,
			-(config.pelletSpreadDegrees or 0),
		}
	do
		table.insert(list, value)
	end
	return list
end

T.describe("M9 roster (docs/M9_ARSENAL.md)", function()
	T.it("gives no gun a better version of itself in its class", function()
		for _, a in Registry.all() do
			for _, b in Registry.all() do
				if a.id == b.id or a.class ~= b.class then
					continue
				end
				local better = true
				local mine, theirs = merits(a), merits(b)
				for index, value in mine do
					better = better and theirs[index] >= value
				end
				if better then
					error(`{b.id} is at least as good as {a.id} at everything`)
				end
			end
		end
	end)

	T.it("lets every new bolt sniper kill with one chest shot at 250 studs", function()
		for _, id in { "Heron308", "Whisper300", "Talon7", "Halyard416", "Scythe50" } do
			T.equal(TimeToKill.at(Registry.get(id) :: any, 250, "Torso").shots, 1)
		end
	end)

	T.it("kills with one burst up close only when the whole burst lands", function()
		for _, id in { "Sabre3", "Duet2", "Volley5", "Cadence4", "RapierBR" } do
			local config = Registry.get(id) :: WeaponConfig.Config
			T.equal(TimeToKill.at(config, 30, "Torso").shots >= (config.burstCount :: number), true)
		end
	end)
end)

return T.finish()
