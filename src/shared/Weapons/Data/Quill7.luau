--!strict
-- Quill 7: a long-barrelled antique: flat-shooting and accurate, slow to reload.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Quill7",
	displayName = "Quill 7",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 28,
		minDamage = 21,
		falloffStart = 52,
		falloffEnd = 145,
		headMultiplier = 1.5,
	},
	pellets = 1,
	fireRateRpm = 440,
	fireModes = { "Semi" },
	magazineSize = 10,
	reserveAmmo = 60,
	reloadTacticalSeconds = 2,
	reloadEmptySeconds = 2.4,
	adsSeconds = 0.2,
	drawSeconds = 0.4,
	sprintToFireSeconds = 0.12,
	moveSpeedMultiplier = 1.03,
	adsMoveSpeed = 11,
	adsZoom = 0.88,
	muzzleVelocity = 1900,
	maxRange = 800,
	recoil = {
		verticalDegrees = 0.95,
		horizontalDegrees = { 0.12, -0.1, 0.15 },
		recoveryDegreesPerSecond = 11,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.78,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1,
	},
	spread = {
		hipDegrees = 1.9,
		movingDegrees = 1.5,
		airDegrees = 3.5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.85,
	},
}

return config
