--!strict
-- Halyard .416: the long-range specialist: one body hit kills across any map.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Halyard416",
	displayName = "Halyard .416",
	class = "Sniper",
	slot = "Primary",
	damage = {
		maxDamage = 110,
		minDamage = 96,
		falloffStart = 350,
		falloffEnd = 800,
		headMultiplier = 2,
		stomachMultiplier = 0.92,
	},
	pellets = 1,
	fireRateRpm = 38,
	fireModes = { "Bolt" },
	magazineSize = 5,
	reserveAmmo = 20,
	reloadTacticalSeconds = 3.4,
	reloadEmptySeconds = 4.1,
	adsSeconds = 0.52,
	drawSeconds = 0.9,
	sprintToFireSeconds = 0.35,
	moveSpeedMultiplier = 0.9,
	adsMoveSpeed = 9,
	adsZoom = 0.2,
	muzzleVelocity = 4400,
	maxRange = 3800,
	recoil = {
		verticalDegrees = 5.2,
		horizontalDegrees = { 0.6, -0.5 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.2,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3.8,
	},
	spread = {
		hipDegrees = 7.5,
		movingDegrees = 4,
		airDegrees = 10,
		adsDegrees = 0,
		crouchMultiplier = 0.8,
	},
}

return config
