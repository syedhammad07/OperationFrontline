--!strict
-- Bulwark 8: the quickest three-hit kill of any machine gun, with the climb to
-- match.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Bulwark8",
	displayName = "Bulwark 8",
	class = "LMG",
	slot = "Primary",
	damage = {
		maxDamage = 36,
		minDamage = 27,
		falloffStart = 85,
		falloffEnd = 220,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 620,
	fireModes = { "Auto" },
	magazineSize = 90,
	reserveAmmo = 180,
	reloadTacticalSeconds = 5.8,
	reloadEmptySeconds = 6.8,
	noChamberedRound = true,
	adsSeconds = 0.45,
	drawSeconds = 0.85,
	sprintToFireSeconds = 0.32,
	moveSpeedMultiplier = 0.9,
	adsMoveSpeed = 9,
	adsZoom = 0.84,
	muzzleVelocity = 2500,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 0.92,
		horizontalDegrees = { 0.2, -0.25, 0.3, -0.3, 0.15 },
		recoveryDegreesPerSecond = 5.5,
		recoveryDelaySeconds = 0.15,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.75,
		visualKickDegrees = 1.5,
	},
	spread = {
		hipDegrees = 3.6,
		movingDegrees = 2.5,
		airDegrees = 5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.75,
	},
}

return config
