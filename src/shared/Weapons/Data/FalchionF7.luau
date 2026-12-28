--!strict
-- Falchion F7: a bullpup that trades magazine and control for rate of fire.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "FalchionF7",
	displayName = "Falchion F7",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 27,
		minDamage = 18,
		falloffStart = 55,
		falloffEnd = 150,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 900,
	fireModes = { "Auto", "Semi" },
	magazineSize = 25,
	reserveAmmo = 125,
	reloadTacticalSeconds = 2.8,
	reloadEmptySeconds = 3.4,
	blockedSlots = { "Stock" },
	adsSeconds = 0.24,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.22,
	moveSpeedMultiplier = 1,
	adsMoveSpeed = 10,
	adsZoom = 0.78,
	muzzleVelocity = 2300,
	maxRange = 900,
	recoil = {
		verticalDegrees = 0.72,
		horizontalDegrees = { 0.25, -0.2, 0.3, -0.15, 0.2, -0.3 },
		recoveryDegreesPerSecond = 6.5,
		recoveryDelaySeconds = 0.12,
		adsMultiplier = 0.68,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1,
	},
	spread = {
		hipDegrees = 2.9,
		movingDegrees = 2,
		airDegrees = 4.5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.8,
	},
}

return config
