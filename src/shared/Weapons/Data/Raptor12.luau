--!strict
-- Raptor 12: semi-automatic shotgun, two quick shots up close. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Raptor12",
	displayName = "Raptor 12",
	class = "Shotgun",
	slot = "Primary",
	damage = { -- per pellet
		maxDamage = 12,
		minDamage = 5,
		falloffStart = 20,
		falloffEnd = 60,
		headMultiplier = 1.4,
	},
	pellets = 8,
	pelletSpreadDegrees = 3,
	fireRateRpm = 200,
	fireModes = { "Semi" },
	magazineSize = 8,
	reserveAmmo = 32,
	reloadTacticalSeconds = 2.6,
	reloadEmptySeconds = 3.2,
	adsSeconds = 0.24,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.2,
	moveSpeedMultiplier = 0.97,
	adsMoveSpeed = 10,
	adsZoom = 0.8, -- its own sight (PlaceholderModels)
	muzzleVelocity = 1150,
	maxRange = 220,
	recoil = {
		verticalDegrees = 2.2,
		horizontalDegrees = { 0.5, -0.4 },
		recoveryDegreesPerSecond = 16,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2,
	},
	spread = { -- where the pellet pattern is centred; pelletSpreadDegrees sets its size
		hipDegrees = 1.5,
		movingDegrees = 1,
		airDegrees = 3,
		adsDegrees = 0.5,
		crouchMultiplier = 0.85,
	},
}

return config
