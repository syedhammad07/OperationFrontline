--!strict
-- Sabre 3: a bullpup with very quick bursts and a short pause between them.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Sabre3",
	displayName = "Sabre 3",
	class = "BurstRifle",
	slot = "Primary",
	damage = {
		maxDamage = 30,
		minDamage = 24,
		falloffStart = 80,
		falloffEnd = 200,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 1000,
	fireModes = { "Burst" },
	burstCount = 3,
	burstCooldownSeconds = 0.25,
	magazineSize = 30,
	reserveAmmo = 120,
	reloadTacticalSeconds = 2.7,
	reloadEmptySeconds = 3.3,
	blockedSlots = { "Stock" },
	adsSeconds = 0.25,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.23,
	moveSpeedMultiplier = 1,
	adsMoveSpeed = 10,
	adsZoom = 0.82,
	muzzleVelocity = 2700,
	maxRange = 1300,
	recoil = {
		verticalDegrees = 0.62,
		horizontalDegrees = { 0.1, -0.08, 0.12 },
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
