--!strict
-- Cyclone 12: fully automatic from a drum; two blasts to kill and heavy to move
-- with.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Cyclone12",
	displayName = "Cyclone 12",
	class = "Shotgun",
	slot = "Primary",
	damage = {
		maxDamage = 10,
		minDamage = 4,
		falloffStart = 18,
		falloffEnd = 52,
		headMultiplier = 1.4,
	},
	pellets = 9,
	pelletSpreadDegrees = 4.4,
	fireRateRpm = 250,
	fireModes = { "Auto" },
	magazineSize = 16,
	reserveAmmo = 48,
	reloadTacticalSeconds = 3.6,
	reloadEmptySeconds = 4.3,
	adsSeconds = 0.31,
	drawSeconds = 0.75,
	sprintToFireSeconds = 0.26,
	moveSpeedMultiplier = 0.93,
	adsMoveSpeed = 9.5,
	adsZoom = 0.8,
	muzzleVelocity = 1100,
	maxRange = 200,
	recoil = {
		verticalDegrees = 1.9,
		horizontalDegrees = { 0.5, -0.45, 0.55, -0.4 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.8,
	},
	spread = {
		hipDegrees = 1.9,
		movingDegrees = 1,
		airDegrees = 3,
		adsDegrees = 0.5,
		crouchMultiplier = 0.85,
	},
}

return config
