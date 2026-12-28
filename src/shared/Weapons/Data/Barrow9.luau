--!strict
-- Barrow 9: a helical magazine holds twice what other SMGs do; there is no room
-- for a grip.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Barrow9",
	displayName = "Barrow 9",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 23,
		minDamage = 14,
		falloffStart = 32,
		falloffEnd = 90,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 750,
	fireModes = { "Auto", "Semi" },
	magazineSize = 64,
	reserveAmmo = 192,
	reloadTacticalSeconds = 2.6,
	reloadEmptySeconds = 3.1,
	blockedSlots = { "Underbarrel" },
	adsSeconds = 0.21,
	drawSeconds = 0.45,
	sprintToFireSeconds = 0.15,
	moveSpeedMultiplier = 1,
	adsMoveSpeed = 11,
	adsZoom = 0.84,
	muzzleVelocity = 1700,
	maxRange = 600,
	recoil = {
		verticalDegrees = 0.4,
		horizontalDegrees = { 0.12, -0.15, 0.1 },
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.6,
	},
	spread = {
		hipDegrees = 2.2,
		movingDegrees = 1.2,
		airDegrees = 3.2,
		adsDegrees = 0.25,
		crouchMultiplier = 0.8,
	},
}

return config
