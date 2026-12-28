--!strict
-- Mauler 8: a big-bore pump with more pellets and a wider cone than the Breaker.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Mauler8",
	displayName = "Mauler 8",
	class = "Shotgun",
	slot = "Primary",
	damage = {
		maxDamage = 16,
		minDamage = 6,
		falloffStart = 20,
		falloffEnd = 64,
		headMultiplier = 1.4,
	},
	pellets = 10,
	pelletSpreadDegrees = 3.5,
	fireRateRpm = 58,
	fireModes = { "Pump" },
	magazineSize = 5,
	reserveAmmo = 25,
	reloadTacticalSeconds = 0.6,
	reloadEmptySeconds = 0.6,
	reloadPerRoundSeconds = 0.6,
	adsSeconds = 0.25,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.2,
	moveSpeedMultiplier = 0.96,
	adsMoveSpeed = 10,
	adsZoom = 0.88,
	muzzleVelocity = 1200,
	maxRange = 240,
	recoil = {
		verticalDegrees = 3.8,
		horizontalDegrees = { 0.7, -0.7 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3.2,
	},
	spread = {
		hipDegrees = 1.7,
		movingDegrees = 1,
		airDegrees = 3,
		adsDegrees = 0.5,
		crouchMultiplier = 0.85,
	},
}

return config
