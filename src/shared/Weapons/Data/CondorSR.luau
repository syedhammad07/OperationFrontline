--!strict
-- Condor SR: light, quick follow-up shots from a big magazine.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "CondorSR",
	displayName = "Condor SR",
	class = "Marksman",
	slot = "Primary",
	damage = {
		maxDamage = 41,
		minDamage = 36,
		falloffStart = 130,
		falloffEnd = 320,
		headMultiplier = 1.6,
	},
	pellets = 1,
	fireRateRpm = 400,
	fireModes = { "Semi" },
	magazineSize = 20,
	reserveAmmo = 80,
	reloadTacticalSeconds = 2.3,
	reloadEmptySeconds = 2.9,
	adsSeconds = 0.35,
	drawSeconds = 0.7,
	sprintToFireSeconds = 0.28,
	moveSpeedMultiplier = 0.96,
	adsMoveSpeed = 9.5,
	adsZoom = 0.47,
	muzzleVelocity = 2900,
	maxRange = 2000,
	recoil = {
		verticalDegrees = 1.5,
		horizontalDegrees = { 0.2, -0.25, 0.22, -0.15 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.8,
		visualKickDegrees = 1.7,
	},
	spread = {
		hipDegrees = 4.2,
		movingDegrees = 2.5,
		airDegrees = 7,
		adsDegrees = 0.05,
		crouchMultiplier = 0.8,
	},
}

return config
