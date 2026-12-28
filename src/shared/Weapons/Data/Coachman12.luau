--!strict
-- Coachman 12: a lever-action shotgun: tighter and quicker to cycle than the
-- pumps.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Coachman12",
	displayName = "Coachman 12",
	class = "Shotgun",
	slot = "Primary",
	damage = {
		maxDamage = 15,
		minDamage = 6,
		falloffStart = 22,
		falloffEnd = 72,
		headMultiplier = 1.4,
	},
	pellets = 8,
	pelletSpreadDegrees = 2.5,
	fireRateRpm = 88,
	fireModes = { "Bolt" },
	magazineSize = 5,
	reserveAmmo = 30,
	reloadTacticalSeconds = 0.45,
	reloadEmptySeconds = 0.45,
	reloadPerRoundSeconds = 0.45,
	adsSeconds = 0.23,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.2,
	moveSpeedMultiplier = 1,
	adsMoveSpeed = 10,
	adsZoom = 0.88,
	muzzleVelocity = 1200,
	maxRange = 240,
	recoil = {
		verticalDegrees = 3,
		horizontalDegrees = { 0.6, -0.5 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2.6,
	},
	spread = {
		hipDegrees = 1.5,
		movingDegrees = 1,
		airDegrees = 3,
		adsDegrees = 0.5,
		crouchMultiplier = 0.85,
	},
}

return config
