--!strict
-- Breaker 12: pump shotgun, eight pellets, loaded a shell at a time. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Breaker12",
	displayName = "Breaker 12",
	class = "Shotgun",
	slot = "Primary",
	damage = { -- per pellet
		maxDamage = 18,
		minDamage = 6,
		falloffStart = 15,
		falloffEnd = 45,
		headMultiplier = 1.4,
	},
	pellets = 8,
	pelletSpreadDegrees = 4.5,
	fireRateRpm = 70,
	fireModes = { "Pump" },
	magazineSize = 6,
	reserveAmmo = 30,
	reloadTacticalSeconds = 0.5, -- unused: shells load one at a time (below)
	reloadEmptySeconds = 0.5,
	reloadPerRoundSeconds = 0.5,
	adsSeconds = 0.22,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.2,
	moveSpeedMultiplier = 0.98,
	adsMoveSpeed = 10,
	adsZoom = 0.9,
	muzzleVelocity = 1200,
	maxRange = 250,
	recoil = {
		verticalDegrees = 3,
		horizontalDegrees = { 0.6, -0.6 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 2.5,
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
