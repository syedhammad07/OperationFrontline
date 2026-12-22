--!strict
-- Tribune 762: battle rifle. Full-power rounds on automatic: the hardest
-- hitting rifle, with a slow rate of fire, a small magazine and heavy kick.
-- Grey-box numbers (M5 design).

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Tribune762",
	displayName = "Tribune 762",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 45,
		minDamage = 34,
		falloffStart = 90,
		falloffEnd = 240,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 520,
	fireModes = { "Auto", "Semi" },
	magazineSize = 20,
	reserveAmmo = 100,
	reloadTacticalSeconds = 2.6,
	reloadEmptySeconds = 3.2,
	adsSeconds = 0.32,
	drawSeconds = 0.7,
	sprintToFireSeconds = 0.26,
	moveSpeedMultiplier = 0.96,
	adsMoveSpeed = 9.5,
	adsZoom = 0.68, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2700,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 1.3,
		horizontalDegrees = { 0.3, 0.4, -0.2, 0.35, 0.45, -0.25 }, -- climbs and drifts right
		recoveryDegreesPerSecond = 7,
		recoveryDelaySeconds = 0.14,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2,
	},
	spread = {
		hipDegrees = 3.5,
		movingDegrees = 2.2,
		airDegrees = 5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
