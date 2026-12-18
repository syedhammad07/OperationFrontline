--!strict
-- Mag-44: revolver, two shots close, slow. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Mag44",
	displayName = "Mag-44",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 55,
		minDamage = 35,
		falloffStart = 40,
		falloffEnd = 110,
		headMultiplier = 1.5,
	},
	pellets = 1,
	fireRateRpm = 160,
	fireModes = { "Semi" },
	magazineSize = 6,
	reserveAmmo = 30,
	reloadTacticalSeconds = 2.6, -- one reload time: the cylinder empties either way
	reloadEmptySeconds = 2.6,
	noChamberedRound = true, -- a revolver never holds a seventh round
	blockedSlots = { "Magazine" }, -- a cylinder, not a magazine
	adsSeconds = 0.2,
	drawSeconds = 0.4,
	sprintToFireSeconds = 0.13,
	moveSpeedMultiplier = 1.04,
	adsMoveSpeed = 11,
	adsZoom = 0.88,
	muzzleVelocity = 1400,
	maxRange = 500,
	recoil = {
		verticalDegrees = 3,
		horizontalDegrees = { 0.4, -0.3, 0.35 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3,
	},
	spread = {
		hipDegrees = 2.2,
		movingDegrees = 1.5,
		airDegrees = 3.5,
		adsDegrees = 0.25,
		crouchMultiplier = 0.85,
	},
}

return config
