--!strict
-- Pike .45: big slow rounds: three hits kill, one fewer than the P9.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Pike45",
	displayName = "Pike .45",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 38,
		minDamage = 26,
		falloffStart = 32,
		falloffEnd = 88,
		headMultiplier = 1.5,
	},
	pellets = 1,
	fireRateRpm = 320,
	fireModes = { "Semi" },
	magazineSize = 8,
	reserveAmmo = 48,
	reloadTacticalSeconds = 1.6,
	reloadEmptySeconds = 2,
	adsSeconds = 0.17,
	drawSeconds = 0.35,
	sprintToFireSeconds = 0.12,
	moveSpeedMultiplier = 1.04,
	adsMoveSpeed = 11,
	adsZoom = 0.9,
	muzzleVelocity = 1200,
	maxRange = 500,
	recoil = {
		verticalDegrees = 1.8,
		horizontalDegrees = { 0.25, -0.2, 0.3 },
		recoveryDegreesPerSecond = 11,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.78,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.9,
	},
	spread = {
		hipDegrees = 2.1,
		movingDegrees = 1.5,
		airDegrees = 3.5,
		adsDegrees = 0.25,
		crouchMultiplier = 0.85,
	},
}

return config
