--!strict
-- Sawtooth 20: a cut-down double barrel: very quick, very wide, very short-ranged.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Sawtooth20",
	displayName = "Sawtooth 20",
	class = "Shotgun",
	slot = "Primary",
	damage = {
		maxDamage = 16,
		minDamage = 5,
		falloffStart = 14,
		falloffEnd = 42,
		headMultiplier = 1.4,
	},
	pellets = 10,
	pelletSpreadDegrees = 4.6,
	fireRateRpm = 300,
	fireModes = { "Semi" },
	magazineSize = 2,
	reserveAmmo = 28,
	reloadTacticalSeconds = 2,
	reloadEmptySeconds = 2,
	noChamberedRound = true,
	blockedSlots = { "Stock", "Magazine" },
	adsSeconds = 0.17,
	drawSeconds = 0.4,
	sprintToFireSeconds = 0.14,
	moveSpeedMultiplier = 1.04,
	adsMoveSpeed = 11,
	adsZoom = 0.92,
	muzzleVelocity = 1000,
	maxRange = 160,
	recoil = {
		verticalDegrees = 4.2,
		horizontalDegrees = { 1, -1 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3.6,
	},
	spread = {
		hipDegrees = 1.4,
		movingDegrees = 1,
		airDegrees = 3,
		adsDegrees = 0.5,
		crouchMultiplier = 0.85,
	},
}

return config
