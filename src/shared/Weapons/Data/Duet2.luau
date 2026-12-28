--!strict
-- Duet 2: two rounds a burst, each nearly as heavy as a battle rifle's.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Duet2",
	displayName = "Duet 2",
	class = "BurstRifle",
	slot = "Primary",
	damage = {
		maxDamage = 40,
		minDamage = 30,
		falloffStart = 70,
		falloffEnd = 190,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 900,
	fireModes = { "Burst" },
	burstCount = 2,
	burstCooldownSeconds = 0.2,
	magazineSize = 20,
	reserveAmmo = 100,
	reloadTacticalSeconds = 2.3,
	reloadEmptySeconds = 2.9,
	adsSeconds = 0.28,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.23,
	moveSpeedMultiplier = 0.98,
	adsMoveSpeed = 10,
	adsZoom = 0.78,
	muzzleVelocity = 2500,
	maxRange = 1300,
	recoil = {
		verticalDegrees = 1.15,
		horizontalDegrees = { 0.2, -0.2 },
		recoveryDegreesPerSecond = 9,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.7,
	},
	spread = {
		hipDegrees = 3.2,
		movingDegrees = 2,
		airDegrees = 5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
