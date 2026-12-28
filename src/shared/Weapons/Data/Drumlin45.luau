--!strict
-- Drumlin .45: heavy rounds and a big drum in a gun that is heavy to carry.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Drumlin45",
	displayName = "Drumlin .45",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 29,
		minDamage = 17,
		falloffStart = 38,
		falloffEnd = 105,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 680,
	fireModes = { "Auto", "Semi" },
	magazineSize = 50,
	reserveAmmo = 150,
	reloadTacticalSeconds = 2.8,
	reloadEmptySeconds = 3.4,
	adsSeconds = 0.25,
	drawSeconds = 0.55,
	sprintToFireSeconds = 0.18,
	moveSpeedMultiplier = 0.98,
	adsMoveSpeed = 11,
	adsZoom = 0.87,
	muzzleVelocity = 1450,
	maxRange = 600,
	recoil = {
		verticalDegrees = 0.55,
		horizontalDegrees = { 0.12, -0.1, 0.15, 0.08 },
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1,
	},
	spread = {
		hipDegrees = 2.4,
		movingDegrees = 1.2,
		airDegrees = 3.2,
		adsDegrees = 0.25,
		crouchMultiplier = 0.8,
	},
}

return config
