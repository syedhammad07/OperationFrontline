--!strict
-- Scythe 50: a single-shot rifle that kills with any hit, then has to be opened
-- and reloaded.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Scythe50",
	displayName = "Scythe 50",
	class = "Sniper",
	slot = "Primary",
	damage = {
		maxDamage = 135,
		minDamage = 112,
		falloffStart = 400,
		falloffEnd = 900,
		headMultiplier = 2,
		stomachMultiplier = 0.95,
	},
	pellets = 1,
	fireRateRpm = 30,
	fireModes = { "Semi" },
	magazineSize = 1,
	reserveAmmo = 24,
	reloadTacticalSeconds = 2.3,
	reloadEmptySeconds = 2.3,
	noChamberedRound = true,
	blockedSlots = { "Magazine" },
	adsSeconds = 0.55,
	drawSeconds = 0.9,
	sprintToFireSeconds = 0.35,
	moveSpeedMultiplier = 0.9,
	adsMoveSpeed = 9,
	adsZoom = 0.2,
	muzzleVelocity = 4000,
	maxRange = 3800,
	recoil = {
		verticalDegrees = 6.5,
		horizontalDegrees = { 0.8, -0.7 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.2,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 4.5,
	},
	spread = {
		hipDegrees = 8,
		movingDegrees = 4,
		airDegrees = 10,
		adsDegrees = 0,
		crouchMultiplier = 0.8,
	},
}

return config
