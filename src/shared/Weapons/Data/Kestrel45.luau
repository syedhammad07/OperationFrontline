--!strict
-- Kestrel 45: steadier SMG with longer reach. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Kestrel45",
	displayName = "Kestrel 45",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 30,
		minDamage = 18,
		falloffStart = 35,
		falloffEnd = 100,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 700,
	fireModes = { "Auto", "Semi" },
	magazineSize = 25,
	reserveAmmo = 125,
	reloadTacticalSeconds = 2.0,
	reloadEmptySeconds = 2.5,
	adsSeconds = 0.2,
	drawSeconds = 0.45,
	sprintToFireSeconds = 0.15,
	moveSpeedMultiplier = 1.02,
	adsMoveSpeed = 11,
	adsZoom = 0.84, -- its own sight (PlaceholderModels)
	muzzleVelocity = 1500,
	maxRange = 600,
	recoil = {
		verticalDegrees = 0.5,
		horizontalDegrees = { 0.05, -0.1, 0.1, -0.05 },
		recoveryDegreesPerSecond = 7,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.7,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1,
	},
	spread = {
		hipDegrees = 2.2,
		movingDegrees = 1.2,
		airDegrees = 4,
		adsDegrees = 0.3,
		crouchMultiplier = 0.85,
	},
}

return config
