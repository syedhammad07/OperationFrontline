--!strict
-- Talon 7: the quickest bolt gun to aim and to fire again, with the hardest climb.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Talon7",
	displayName = "Talon 7",
	class = "Sniper",
	slot = "Primary",
	damage = {
		maxDamage = 100,
		minDamage = 76,
		falloffStart = 252,
		falloffEnd = 450,
		headMultiplier = 2,
		stomachMultiplier = 0.75,
	},
	pellets = 1,
	fireRateRpm = 75,
	fireModes = { "Bolt" },
	magazineSize = 6,
	reserveAmmo = 36,
	reloadTacticalSeconds = 2.5,
	reloadEmptySeconds = 3.1,
	adsSeconds = 0.36,
	drawSeconds = 0.75,
	sprintToFireSeconds = 0.3,
	moveSpeedMultiplier = 0.97,
	adsMoveSpeed = 9,
	adsZoom = 0.27,
	muzzleVelocity = 3300,
	maxRange = 3000,
	recoil = {
		verticalDegrees = 4.4,
		horizontalDegrees = { 0.6, -0.55 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.2,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3.2,
	},
	spread = {
		hipDegrees = 5.6,
		movingDegrees = 4,
		airDegrees = 10,
		adsDegrees = 0,
		crouchMultiplier = 0.8,
	},
}

return config
