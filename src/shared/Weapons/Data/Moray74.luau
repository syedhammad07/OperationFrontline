--!strict
-- Moray 74: a modernised stamped rifle with a long magazine, slower to reload and
-- carry.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Moray74",
	displayName = "Moray 74",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 29,
		minDamage = 22,
		falloffStart = 75,
		falloffEnd = 190,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 700,
	fireModes = { "Auto", "Semi" },
	magazineSize = 45,
	reserveAmmo = 135,
	reloadTacticalSeconds = 2.7,
	reloadEmptySeconds = 3.3,
	adsSeconds = 0.29,
	drawSeconds = 0.65,
	sprintToFireSeconds = 0.24,
	moveSpeedMultiplier = 0.97,
	adsMoveSpeed = 10,
	adsZoom = 0.8,
	muzzleVelocity = 2500,
	maxRange = 1200,
	recoil = {
		verticalDegrees = 0.74,
		horizontalDegrees = { -0.15, 0.25, -0.2, 0.3, -0.25, 0.2 },
		recoveryDegreesPerSecond = 6.5,
		recoveryDelaySeconds = 0.12,
		adsMultiplier = 0.68,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.2,
	},
	spread = {
		hipDegrees = 3.1,
		movingDegrees = 2,
		airDegrees = 4.5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
