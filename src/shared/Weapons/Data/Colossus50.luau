--!strict
-- Colossus 50: two hits kill further out than any other pistol; the recoil is the
-- price.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Colossus50",
	displayName = "Colossus 50",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 62,
		minDamage = 42,
		falloffStart = 45,
		falloffEnd = 130,
		headMultiplier = 1.5,
	},
	pellets = 1,
	fireRateRpm = 170,
	fireModes = { "Semi" },
	magazineSize = 7,
	reserveAmmo = 35,
	reloadTacticalSeconds = 2,
	reloadEmptySeconds = 2.5,
	adsSeconds = 0.25,
	drawSeconds = 0.45,
	sprintToFireSeconds = 0.15,
	moveSpeedMultiplier = 1,
	adsMoveSpeed = 10.5,
	adsZoom = 0.86,
	muzzleVelocity = 1500,
	maxRange = 500,
	recoil = {
		verticalDegrees = 4.2,
		horizontalDegrees = { 0.5, -0.4, 0.6 },
		recoveryDegreesPerSecond = 11,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.78,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3.8,
	},
	spread = {
		hipDegrees = 2.8,
		movingDegrees = 1.5,
		airDegrees = 3.5,
		adsDegrees = 0.25,
		crouchMultiplier = 0.85,
	},
}

return config
