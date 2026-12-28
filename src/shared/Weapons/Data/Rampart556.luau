--!strict
-- Rampart 5.56: a rifle with a drum and a heavy barrel: the quickest LMG to use,
-- the least ammunition.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Rampart556",
	displayName = "Rampart 5.56",
	class = "LMG",
	slot = "Primary",
	damage = {
		maxDamage = 29,
		minDamage = 21,
		falloffStart = 90,
		falloffEnd = 230,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 700,
	fireModes = { "Auto" },
	magazineSize = 60,
	reserveAmmo = 180,
	reloadTacticalSeconds = 3.5,
	reloadEmptySeconds = 4.2,
	adsSeconds = 0.35,
	drawSeconds = 0.7,
	sprintToFireSeconds = 0.27,
	moveSpeedMultiplier = 0.94,
	adsMoveSpeed = 9.5,
	adsZoom = 0.78,
	muzzleVelocity = 2600,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 0.58,
		horizontalDegrees = { 0.12, -0.15, 0.2, -0.1 },
		recoveryDegreesPerSecond = 5.5,
		recoveryDelaySeconds = 0.15,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.75,
		visualKickDegrees = 0.8,
	},
	spread = {
		hipDegrees = 3.1,
		movingDegrees = 2.5,
		airDegrees = 5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.75,
	},
}

return config
