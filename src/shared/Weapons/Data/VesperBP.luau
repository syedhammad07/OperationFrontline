--!strict
-- Vesper BP: a bullpup marksman rifle that aims and moves like an assault rifle.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "VesperBP",
	displayName = "Vesper BP",
	class = "Marksman",
	slot = "Primary",
	damage = {
		maxDamage = 47,
		minDamage = 37,
		falloffStart = 140,
		falloffEnd = 300,
		headMultiplier = 1.6,
	},
	pellets = 1,
	fireRateRpm = 300,
	fireModes = { "Semi" },
	magazineSize = 12,
	reserveAmmo = 60,
	reloadTacticalSeconds = 2.8,
	reloadEmptySeconds = 3.4,
	blockedSlots = { "Stock" },
	adsSeconds = 0.31,
	drawSeconds = 0.7,
	sprintToFireSeconds = 0.25,
	moveSpeedMultiplier = 0.99,
	adsMoveSpeed = 9.5,
	adsZoom = 0.48,
	muzzleVelocity = 3100,
	maxRange = 2000,
	recoil = {
		verticalDegrees = 1.5,
		horizontalDegrees = { 0.15, -0.18 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.8,
		visualKickDegrees = 1.8,
	},
	spread = {
		hipDegrees = 3.9,
		movingDegrees = 2.5,
		airDegrees = 7,
		adsDegrees = 0.05,
		crouchMultiplier = 0.8,
	},
}

return config
