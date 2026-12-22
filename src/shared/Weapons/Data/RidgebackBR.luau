--!strict
-- Ridgeback BR: three-round burst rifle that rewards accuracy. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "RidgebackBR",
	displayName = "Ridgeback BR",
	class = "BurstRifle",
	slot = "Primary",
	damage = {
		maxDamage = 33, -- a burst to the body is not enough: one round must hit the head
		minDamage = 26,
		falloffStart = 90,
		falloffEnd = 220,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 900, -- inside a burst
	fireModes = { "Burst" },
	burstCount = 3,
	burstCooldownSeconds = 0.3,
	magazineSize = 24,
	reserveAmmo = 96,
	reloadTacticalSeconds = 2.2,
	reloadEmptySeconds = 2.8,
	adsSeconds = 0.27,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.23,
	moveSpeedMultiplier = 0.99,
	adsMoveSpeed = 10,
	adsZoom = 0.7, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2700,
	maxRange = 1300,
	recoil = {
		verticalDegrees = 0.7,
		horizontalDegrees = { 0.1, -0.1, 0.15 },
		recoveryDegreesPerSecond = 9, -- settles between bursts
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.3,
	},
	spread = {
		hipDegrees = 3,
		movingDegrees = 2,
		airDegrees = 5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
