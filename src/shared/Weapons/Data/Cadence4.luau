--!strict
-- Cadence 4: four rounds a burst: one good burst kills, a poor one leaves a long
-- wait.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Cadence4",
	displayName = "Cadence 4",
	class = "BurstRifle",
	slot = "Primary",
	damage = {
		maxDamage = 27,
		minDamage = 20,
		falloffStart = 60,
		falloffEnd = 160,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 850,
	fireModes = { "Burst" },
	burstCount = 4,
	burstCooldownSeconds = 0.34,
	magazineSize = 28,
	reserveAmmo = 112,
	reloadTacticalSeconds = 2.2,
	reloadEmptySeconds = 2.8,
	adsSeconds = 0.26,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.23,
	moveSpeedMultiplier = 0.99,
	adsMoveSpeed = 10,
	adsZoom = 0.82,
	muzzleVelocity = 2400,
	maxRange = 1300,
	recoil = {
		verticalDegrees = 0.6,
		horizontalDegrees = { -0.1, 0.15, -0.12, 0.18 },
		recoveryDegreesPerSecond = 9,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.1,
	},
	spread = {
		hipDegrees = 2.9,
		movingDegrees = 2,
		airDegrees = 5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
