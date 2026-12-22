--!strict
-- Corsair C8: short carbine. Quicker to aim and move with than the full-size
-- rifles, with a faster rate of fire, but its damage drops off early.
-- Grey-box numbers (M5 design), to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "CorsairC8",
	displayName = "Corsair C8",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 28,
		minDamage = 20,
		falloffStart = 45,
		falloffEnd = 130,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 800,
	fireModes = { "Auto", "Semi" },
	magazineSize = 30,
	reserveAmmo = 150,
	reloadTacticalSeconds = 2.1,
	reloadEmptySeconds = 2.6,
	adsSeconds = 0.22,
	drawSeconds = 0.5,
	sprintToFireSeconds = 0.18,
	moveSpeedMultiplier = 1.01,
	adsMoveSpeed = 10.5,
	adsZoom = 0.78, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2100,
	maxRange = 900,
	recoil = {
		verticalDegrees = 0.6,
		horizontalDegrees = { 0.2, -0.15, 0.25, -0.2, 0.15, -0.25 },
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.7,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.9,
	},
	spread = {
		hipDegrees = 2.6,
		movingDegrees = 1.6,
		airDegrees = 4,
		adsDegrees = 0.2,
		crouchMultiplier = 0.8,
	},
}

return config
