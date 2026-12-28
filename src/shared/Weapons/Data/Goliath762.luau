--!strict
-- Goliath 7.62: the hardest-hitting machine gun, and the slowest to fire, aim and
-- reload.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Goliath762",
	displayName = "Goliath 7.62",
	class = "LMG",
	slot = "Primary",
	damage = {
		maxDamage = 41,
		minDamage = 32,
		falloffStart = 100,
		falloffEnd = 280,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 480,
	fireModes = { "Auto" },
	magazineSize = 75,
	reserveAmmo = 150,
	reloadTacticalSeconds = 6,
	reloadEmptySeconds = 7,
	noChamberedRound = true,
	adsSeconds = 0.48,
	drawSeconds = 0.85,
	sprintToFireSeconds = 0.32,
	moveSpeedMultiplier = 0.9,
	adsMoveSpeed = 9,
	adsZoom = 0.7,
	muzzleVelocity = 2800,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 1.05,
		horizontalDegrees = { 0.25, -0.3, 0.3, -0.2, 0.35 },
		recoveryDegreesPerSecond = 5.5,
		recoveryDelaySeconds = 0.15,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.75,
		visualKickDegrees = 1.7,
	},
	spread = {
		hipDegrees = 3.8,
		movingDegrees = 2.5,
		airDegrees = 5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.75,
	},
}

return config
