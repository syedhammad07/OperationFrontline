--!strict
-- Asp 5.7: a tiny bullpup with quick, flat-shooting rounds.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Asp57",
	displayName = "Asp 5.7",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 25,
		minDamage = 17,
		falloffStart = 40,
		falloffEnd = 120,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 900,
	fireModes = { "Auto", "Semi" },
	magazineSize = 28,
	reserveAmmo = 140,
	reloadTacticalSeconds = 2.4,
	reloadEmptySeconds = 2.9,
	blockedSlots = { "Stock" },
	adsSeconds = 0.2,
	drawSeconds = 0.45,
	sprintToFireSeconds = 0.15,
	moveSpeedMultiplier = 1.02,
	adsMoveSpeed = 11,
	adsZoom = 0.84,
	muzzleVelocity = 2100,
	maxRange = 700,
	recoil = {
		verticalDegrees = 0.54,
		horizontalDegrees = { -0.12, 0.18, -0.15, 0.1 },
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.8,
	},
	spread = {
		hipDegrees = 2.1,
		movingDegrees = 1.2,
		airDegrees = 3.2,
		adsDegrees = 0.25,
		crouchMultiplier = 0.8,
	},
}

return config
