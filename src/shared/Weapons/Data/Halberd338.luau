--!strict
-- Halberd .338: bolt-action sniper; a headshot or upper-body hit kills. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Halberd338",
	displayName = "Halberd .338",
	class = "Sniper",
	slot = "Primary",
	damage = {
		maxDamage = 105,
		minDamage = 90,
		falloffStart = 300,
		falloffEnd = 600,
		headMultiplier = 2.0,
		stomachMultiplier = 0.9, -- one shot kills to the chest or head only
	},
	pellets = 1,
	fireRateRpm = 50,
	fireModes = { "Bolt" },
	magazineSize = 5,
	reserveAmmo = 25,
	reloadTacticalSeconds = 2.8,
	reloadEmptySeconds = 3.4,
	adsSeconds = 0.45,
	drawSeconds = 0.8,
	sprintToFireSeconds = 0.35,
	moveSpeedMultiplier = 0.92,
	adsMoveSpeed = 9,
	adsZoom = 0.25, -- placeholder scope zoom until optics exist (M4)
	muzzleVelocity = 3500,
	maxRange = 3000,
	recoil = {
		verticalDegrees = 4,
		horizontalDegrees = { 0.5, -0.4 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.2,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3,
	},
	spread = {
		hipDegrees = 6,
		movingDegrees = 4,
		airDegrees = 10,
		adsDegrees = 0,
		crouchMultiplier = 0.8,
	},
}

return config
