--!strict
-- Paxton 08: a pan-fed veteran: quick to reload and hard-hitting, with a small
-- pan.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Paxton08",
	displayName = "Paxton 08",
	class = "LMG",
	slot = "Primary",
	damage = {
		maxDamage = 34,
		minDamage = 26,
		falloffStart = 90,
		falloffEnd = 240,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 550,
	fireModes = { "Auto" },
	magazineSize = 47,
	reserveAmmo = 188,
	reloadTacticalSeconds = 3.8,
	reloadEmptySeconds = 4.5,
	noChamberedRound = true,
	adsSeconds = 0.4,
	drawSeconds = 0.8,
	sprintToFireSeconds = 0.3,
	moveSpeedMultiplier = 0.93,
	adsMoveSpeed = 9,
	adsZoom = 0.86,
	muzzleVelocity = 2500,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 0.8,
		horizontalDegrees = { -0.2, 0.15, -0.25, 0.2 },
		recoveryDegreesPerSecond = 5.5,
		recoveryDelaySeconds = 0.15,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.75,
		visualKickDegrees = 1.4,
	},
	spread = {
		hipDegrees = 3.3,
		movingDegrees = 2.5,
		airDegrees = 5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.75,
	},
}

return config
