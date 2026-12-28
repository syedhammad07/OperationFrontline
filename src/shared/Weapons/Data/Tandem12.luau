--!strict
-- Tandem 12: a bullpup pump with two magazine tubes: more shells than any other
-- pump.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Tandem12",
	displayName = "Tandem 12",
	class = "Shotgun",
	slot = "Primary",
	damage = {
		maxDamage = 14,
		minDamage = 5,
		falloffStart = 17,
		falloffEnd = 54,
		headMultiplier = 1.4,
	},
	pellets = 9,
	pelletSpreadDegrees = 3.2,
	fireRateRpm = 64,
	fireModes = { "Pump" },
	magazineSize = 14,
	reserveAmmo = 28,
	reloadTacticalSeconds = 0.5,
	reloadEmptySeconds = 0.5,
	reloadPerRoundSeconds = 0.5,
	blockedSlots = { "Stock" },
	adsSeconds = 0.27,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.2,
	moveSpeedMultiplier = 0.96,
	adsMoveSpeed = 10,
	adsZoom = 0.8,
	muzzleVelocity = 1150,
	maxRange = 240,
	recoil = {
		verticalDegrees = 2.8,
		horizontalDegrees = { 0.5, -0.5 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2.4,
	},
	spread = {
		hipDegrees = 1.6,
		movingDegrees = 1,
		airDegrees = 3,
		adsDegrees = 0.5,
		crouchMultiplier = 0.85,
	},
}

return config
