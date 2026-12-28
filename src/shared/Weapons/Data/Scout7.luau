--!strict
-- Scout 7: a light bolt gun: a headshot always kills, and it aims as fast as a
-- carbine.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Scout7",
	displayName = "Scout 7",
	class = "Marksman",
	slot = "Primary",
	damage = {
		maxDamage = 72,
		minDamage = 60,
		falloffStart = 130,
		falloffEnd = 320,
		headMultiplier = 2,
	},
	pellets = 1,
	fireRateRpm = 85,
	fireModes = { "Bolt" },
	magazineSize = 10,
	reserveAmmo = 40,
	reloadTacticalSeconds = 2.4,
	reloadEmptySeconds = 3,
	adsSeconds = 0.25,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.22,
	moveSpeedMultiplier = 1.01,
	adsMoveSpeed = 9.5,
	adsZoom = 0.5,
	muzzleVelocity = 2800,
	maxRange = 2000,
	recoil = {
		verticalDegrees = 2.4,
		horizontalDegrees = { 0.25, -0.2 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.8,
		visualKickDegrees = 2.2,
	},
	spread = {
		hipDegrees = 3.8,
		movingDegrees = 2.5,
		airDegrees = 7,
		adsDegrees = 0.05,
		crouchMultiplier = 0.8,
	},
}

return config
