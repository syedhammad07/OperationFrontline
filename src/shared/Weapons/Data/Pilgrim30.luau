--!strict
-- Pilgrim .30: an old eight-shot rifle that kills in two hits out to 160 studs.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Pilgrim30",
	displayName = "Pilgrim .30",
	class = "Marksman",
	slot = "Primary",
	damage = {
		maxDamage = 50,
		minDamage = 39,
		falloffStart = 160,
		falloffEnd = 380,
		headMultiplier = 1.6,
	},
	pellets = 1,
	fireRateRpm = 210,
	fireModes = { "Semi" },
	magazineSize = 8,
	reserveAmmo = 56,
	reloadTacticalSeconds = 2.1,
	reloadEmptySeconds = 2.7,
	adsSeconds = 0.38,
	drawSeconds = 0.7,
	sprintToFireSeconds = 0.28,
	moveSpeedMultiplier = 0.95,
	adsMoveSpeed = 9.5,
	adsZoom = 0.48,
	muzzleVelocity = 2900,
	maxRange = 2000,
	recoil = {
		verticalDegrees = 2.6,
		horizontalDegrees = { 0.35, -0.3, 0.3 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.8,
		visualKickDegrees = 2.6,
	},
	spread = {
		hipDegrees = 4.6,
		movingDegrees = 2.5,
		airDegrees = 7,
		adsDegrees = 0.05,
		crouchMultiplier = 0.8,
	},
}

return config
