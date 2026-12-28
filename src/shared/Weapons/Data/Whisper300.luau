--!strict
-- Whisper 300: ten rounds and little recoil, but the bullet is slow: long shots
-- need leading.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Whisper300",
	displayName = "Whisper 300",
	class = "Sniper",
	slot = "Primary",
	damage = {
		maxDamage = 100,
		minDamage = 70,
		falloffStart = 255,
		falloffEnd = 420,
		headMultiplier = 2,
		stomachMultiplier = 0.8,
	},
	pellets = 1,
	fireRateRpm = 60,
	fireModes = { "Bolt" },
	magazineSize = 10,
	reserveAmmo = 40,
	reloadTacticalSeconds = 2.7,
	reloadEmptySeconds = 3.3,
	adsSeconds = 0.43,
	drawSeconds = 0.8,
	sprintToFireSeconds = 0.34,
	moveSpeedMultiplier = 0.95,
	adsMoveSpeed = 9,
	adsZoom = 0.3,
	muzzleVelocity = 1900,
	maxRange = 2000,
	recoil = {
		verticalDegrees = 2.8,
		horizontalDegrees = { 0.25, -0.2 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.2,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2.1,
	},
	spread = {
		hipDegrees = 5.4,
		movingDegrees = 4,
		airDegrees = 10,
		adsDegrees = 0,
		crouchMultiplier = 0.8,
	},
}

return config
