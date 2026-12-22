--!strict
-- Drover 44: lever-action rifle. Cycled by hand after every shot and loaded
-- a round at a time through a tube, so it has no magazine slot. A headshot
-- kills at any range inside its falloff. Grey-box numbers (M5 design).

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Drover44",
	displayName = "Drover 44",
	class = "Marksman",
	slot = "Primary",
	damage = {
		maxDamage = 62,
		minDamage = 50,
		falloffStart = 90,
		falloffEnd = 260,
		headMultiplier = 2.0, -- 50 x 2.0: a headshot kills anywhere in its falloff
	},
	pellets = 1,
	fireRateRpm = 100,
	fireModes = { "Bolt" }, -- lever cycled after each shot
	magazineSize = 8,
	reserveAmmo = 40,
	reloadTacticalSeconds = 0.45, -- unused: rounds load one at a time (below)
	reloadEmptySeconds = 0.45,
	reloadPerRoundSeconds = 0.45,
	blockedSlots = { "Magazine" }, -- tube-fed
	adsSeconds = 0.3,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.25,
	moveSpeedMultiplier = 1.0,
	adsMoveSpeed = 10,
	adsZoom = 0.5, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2200,
	maxRange = 1400,
	recoil = {
		verticalDegrees = 2.6,
		horizontalDegrees = { 0.3, -0.25 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.15,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2.4,
	},
	spread = {
		hipDegrees = 4,
		movingDegrees = 2.5,
		airDegrees = 6,
		adsDegrees = 0.05,
		crouchMultiplier = 0.8,
	},
}

return config
