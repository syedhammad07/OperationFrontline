--!strict
-- Volley 5: five rounds a burst; every one has to land, and the pause after is
-- long.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Volley5",
	displayName = "Volley 5",
	class = "BurstRifle",
	slot = "Primary",
	damage = {
		maxDamage = 22,
		minDamage = 15,
		falloffStart = 35,
		falloffEnd = 100,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 950,
	fireModes = { "Burst" },
	burstCount = 5,
	burstCooldownSeconds = 0.38,
	magazineSize = 30,
	reserveAmmo = 150,
	reloadTacticalSeconds = 2.2,
	reloadEmptySeconds = 2.7,
	adsSeconds = 0.24,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.23,
	moveSpeedMultiplier = 1.01,
	adsMoveSpeed = 10,
	adsZoom = 0.78,
	muzzleVelocity = 2000,
	maxRange = 800,
	recoil = {
		verticalDegrees = 0.5,
		horizontalDegrees = { 0.15, -0.12, 0.2, -0.15, 0.18 },
		recoveryDegreesPerSecond = 9,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.8,
	},
	spread = {
		hipDegrees = 2.6,
		movingDegrees = 2,
		airDegrees = 5,
		adsDegrees = 0.25,
		crouchMultiplier = 0.8,
	},
}

return config
