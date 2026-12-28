--!strict
-- Trident 9: a burst pistol with a grip for the other hand.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Trident9",
	displayName = "Trident 9",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 26,
		minDamage = 15,
		falloffStart = 28,
		falloffEnd = 76,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 1000,
	fireModes = { "Burst" },
	burstCount = 3,
	burstCooldownSeconds = 0.24,
	magazineSize = 18,
	reserveAmmo = 90,
	reloadTacticalSeconds = 1.7,
	reloadEmptySeconds = 2.1,
	blockedSlots = { "Barrel" },
	adsSeconds = 0.18,
	drawSeconds = 0.35,
	sprintToFireSeconds = 0.12,
	moveSpeedMultiplier = 1.03,
	adsMoveSpeed = 11,
	adsZoom = 0.88,
	muzzleVelocity = 1250,
	maxRange = 500,
	recoil = {
		verticalDegrees = 0.65,
		horizontalDegrees = { 0.2, -0.25, 0.3 },
		recoveryDegreesPerSecond = 11,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.78,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1,
	},
	spread = {
		hipDegrees = 2.3,
		movingDegrees = 1.5,
		airDegrees = 3.5,
		adsDegrees = 0.25,
		crouchMultiplier = 0.85,
	},
}

return config
