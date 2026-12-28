--!strict
-- Cicada 10: a pocket-sized hose: the highest rate of fire and the shortest reach.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Cicada10",
	displayName = "Cicada 10",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 20,
		minDamage = 12,
		falloffStart = 22,
		falloffEnd = 65,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 1150,
	fireModes = { "Auto", "Semi" },
	magazineSize = 36,
	reserveAmmo = 180,
	reloadTacticalSeconds = 1.9,
	reloadEmptySeconds = 2.3,
	adsSeconds = 0.17,
	drawSeconds = 0.4,
	sprintToFireSeconds = 0.13,
	moveSpeedMultiplier = 1.04,
	adsMoveSpeed = 11,
	adsZoom = 0.9,
	muzzleVelocity = 1500,
	maxRange = 450,
	recoil = {
		verticalDegrees = 0.42,
		horizontalDegrees = { 0.3, -0.35, 0.25, -0.3, 0.4, -0.2 },
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.6,
	},
	spread = {
		hipDegrees = 1.9,
		movingDegrees = 1.2,
		airDegrees = 3.2,
		adsDegrees = 0.4,
		crouchMultiplier = 0.8,
	},
}

return config
