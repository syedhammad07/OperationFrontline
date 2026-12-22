--!strict
-- Hammer LMG: big magazine, slow to aim and move. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "HammerLMG",
	displayName = "Hammer LMG",
	class = "LMG",
	slot = "Primary",
	damage = {
		maxDamage = 32,
		minDamage = 24,
		falloffStart = 90,
		falloffEnd = 250,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 650,
	fireModes = { "Auto" },
	magazineSize = 100,
	reserveAmmo = 200,
	reloadTacticalSeconds = 5.5,
	reloadEmptySeconds = 6.5,
	noChamberedRound = true, -- open bolt and a belt: a reload always gives exactly 100
	adsSeconds = 0.42,
	drawSeconds = 0.85,
	sprintToFireSeconds = 0.33,
	moveSpeedMultiplier = 0.9,
	adsMoveSpeed = 9,
	adsZoom = 0.78, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2600,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 0.6,
		horizontalDegrees = { -0.15, -0.2, 0.05, -0.25, -0.1 }, -- steady drift left
		recoveryDegreesPerSecond = 5,
		recoveryDelaySeconds = 0.15,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.75,
		visualKickDegrees = 0.8,
	},
	spread = {
		hipDegrees = 3.5,
		movingDegrees = 2.5,
		airDegrees = 5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.75,
	},
}

return config
