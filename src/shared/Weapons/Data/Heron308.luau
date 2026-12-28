--!strict
-- Heron 308: a hunting rifle: quicker to work than the Halberd, weaker far away
-- and to the stomach.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Heron308",
	displayName = "Heron 308",
	class = "Sniper",
	slot = "Primary",
	damage = {
		maxDamage = 101,
		minDamage = 78,
		falloffStart = 260,
		falloffEnd = 520,
		headMultiplier = 2,
		stomachMultiplier = 0.8,
	},
	pellets = 1,
	fireRateRpm = 55,
	fireModes = { "Bolt" },
	magazineSize = 5,
	reserveAmmo = 30,
	reloadTacticalSeconds = 2.9,
	reloadEmptySeconds = 3.5,
	adsSeconds = 0.42,
	drawSeconds = 0.8,
	sprintToFireSeconds = 0.34,
	moveSpeedMultiplier = 0.94,
	adsMoveSpeed = 9,
	adsZoom = 0.28,
	muzzleVelocity = 3000,
	maxRange = 3000,
	recoil = {
		verticalDegrees = 3.6,
		horizontalDegrees = { 0.4, -0.35 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.2,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2.7,
	},
	spread = {
		hipDegrees = 5.8,
		movingDegrees = 4,
		airDegrees = 10,
		adsDegrees = 0,
		crouchMultiplier = 0.8,
	},
}

return config
