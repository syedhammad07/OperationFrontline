--!strict
-- Tansy 40: an old side-fed gun: slow, soft-kicking and forgiving.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Tansy40",
	displayName = "Tansy 40",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 28,
		minDamage = 17,
		falloffStart = 40,
		falloffEnd = 110,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 600,
	fireModes = { "Auto", "Semi" },
	magazineSize = 32,
	reserveAmmo = 160,
	reloadTacticalSeconds = 2,
	reloadEmptySeconds = 2.5,
	adsSeconds = 0.21,
	drawSeconds = 0.45,
	sprintToFireSeconds = 0.15,
	moveSpeedMultiplier = 1.01,
	adsMoveSpeed = 11,
	adsZoom = 0.88,
	muzzleVelocity = 1500,
	maxRange = 600,
	recoil = {
		verticalDegrees = 0.42,
		horizontalDegrees = { 0.06, -0.08, 0.05 },
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.8,
	},
	spread = {
		hipDegrees = 2.1,
		movingDegrees = 1.2,
		airDegrees = 3.2,
		adsDegrees = 0.25,
		crouchMultiplier = 0.8,
	},
}

return config
