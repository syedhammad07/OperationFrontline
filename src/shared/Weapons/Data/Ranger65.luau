--!strict
-- Ranger 6.5: two hits kill out to about 300 studs; a headshot kills outright
-- under 170.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Ranger65",
	displayName = "Ranger 6.5",
	class = "Marksman",
	slot = "Primary",
	damage = {
		maxDamage = 56,
		minDamage = 46,
		falloffStart = 170,
		falloffEnd = 420,
		headMultiplier = 1.8,
	},
	pellets = 1,
	fireRateRpm = 160,
	fireModes = { "Semi" },
	magazineSize = 10,
	reserveAmmo = 50,
	reloadTacticalSeconds = 2.5,
	reloadEmptySeconds = 3.1,
	adsSeconds = 0.41,
	drawSeconds = 0.75,
	sprintToFireSeconds = 0.32,
	moveSpeedMultiplier = 0.93,
	adsMoveSpeed = 9.5,
	adsZoom = 0.42,
	muzzleVelocity = 3400,
	maxRange = 2600,
	recoil = {
		verticalDegrees = 3.1,
		horizontalDegrees = { 0.4, -0.35 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.8,
		visualKickDegrees = 2.9,
	},
	spread = {
		hipDegrees = 5,
		movingDegrees = 2.5,
		airDegrees = 7,
		adsDegrees = 0.05,
		crouchMultiplier = 0.8,
	},
}

return config
