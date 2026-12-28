--!strict
-- Atlas 6.8: slow-firing and hard-hitting, easier to hold than the Tribune.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Atlas68",
	displayName = "Atlas 6.8",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 39,
		minDamage = 30,
		falloffStart = 100,
		falloffEnd = 240,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 480,
	fireModes = { "Auto", "Semi" },
	magazineSize = 25,
	reserveAmmo = 100,
	reloadTacticalSeconds = 2.4,
	reloadEmptySeconds = 3,
	adsSeconds = 0.32,
	drawSeconds = 0.68,
	sprintToFireSeconds = 0.26,
	moveSpeedMultiplier = 0.96,
	adsMoveSpeed = 10,
	adsZoom = 0.7,
	muzzleVelocity = 2700,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 0.98,
		horizontalDegrees = { 0.2, 0.3, -0.15, 0.25, -0.2 },
		recoveryDegreesPerSecond = 6.5,
		recoveryDelaySeconds = 0.12,
		adsMultiplier = 0.68,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.7,
	},
	spread = {
		hipDegrees = 3.4,
		movingDegrees = 2,
		airDegrees = 4.5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
