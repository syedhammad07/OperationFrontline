--!strict
-- Vexa 9: fast-firing SMG, strongest up close. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Vexa9",
	displayName = "Vexa 9",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 24,
		minDamage = 14,
		falloffStart = 30,
		falloffEnd = 90,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 950,
	fireModes = { "Auto", "Semi" },
	magazineSize = 32,
	reserveAmmo = 160,
	reloadTacticalSeconds = 1.8,
	reloadEmptySeconds = 2.3,
	adsSeconds = 0.18,
	drawSeconds = 0.45,
	sprintToFireSeconds = 0.14,
	moveSpeedMultiplier = 1.03,
	adsMoveSpeed = 11,
	adsZoom = 0.88,
	muzzleVelocity = 1800,
	maxRange = 600,
	recoil = {
		verticalDegrees = 0.4,
		horizontalDegrees = { 0.2, -0.25, 0.15, -0.2, 0.3, -0.1 }, -- jittery, little drift
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.75,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.5,
	},
	spread = {
		hipDegrees = 2,
		movingDegrees = 1.2,
		airDegrees = 3,
		adsDegrees = 0.25,
		crouchMultiplier = 0.8,
	},
}

return config
