--!strict
-- Rapier BR: slow bursts through a scope; one whole burst to the chest kills out
-- to 120 studs.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "RapierBR",
	displayName = "Rapier BR",
	class = "BurstRifle",
	slot = "Primary",
	damage = {
		maxDamage = 34,
		minDamage = 30,
		falloffStart = 120,
		falloffEnd = 300,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 620,
	fireModes = { "Burst" },
	burstCount = 3,
	burstCooldownSeconds = 0.42,
	magazineSize = 21,
	reserveAmmo = 84,
	reloadTacticalSeconds = 2.5,
	reloadEmptySeconds = 3.1,
	adsSeconds = 0.33,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.27,
	moveSpeedMultiplier = 0.96,
	adsMoveSpeed = 10,
	adsZoom = 0.5,
	muzzleVelocity = 3000,
	maxRange = 1800,
	recoil = {
		verticalDegrees = 1,
		horizontalDegrees = { 0.1, -0.12, 0.15 },
		recoveryDegreesPerSecond = 9,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.6,
	},
	spread = {
		hipDegrees = 3.8,
		movingDegrees = 2,
		airDegrees = 5,
		adsDegrees = 0.08,
		crouchMultiplier = 0.8,
	},
}

return config
