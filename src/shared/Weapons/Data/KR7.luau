--!strict
-- KR-7: hard-hitting assault rifle with strong recoil. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "KR7",
	displayName = "KR-7",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 34,
		minDamage = 24,
		falloffStart = 70,
		falloffEnd = 180,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 600,
	fireModes = { "Auto", "Semi" },
	magazineSize = 30,
	reserveAmmo = 120,
	reloadTacticalSeconds = 2.4,
	reloadEmptySeconds = 3.0,
	adsSeconds = 0.28,
	drawSeconds = 0.65,
	sprintToFireSeconds = 0.24,
	moveSpeedMultiplier = 0.98,
	adsMoveSpeed = 10,
	adsZoom = 0.85,
	muzzleVelocity = 2400,
	maxRange = 1200,
	recoil = {
		verticalDegrees = 0.95,
		horizontalDegrees = { -0.2, 0.3, -0.35, 0.25, -0.3, 0.35, -0.15, 0.3 }, -- wider side-to-side shake
		recoveryDegreesPerSecond = 6,
		recoveryDelaySeconds = 0.12,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.6,
	},
	spread = {
		hipDegrees = 3.2,
		movingDegrees = 2,
		airDegrees = 5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.8,
	},
}

return config
