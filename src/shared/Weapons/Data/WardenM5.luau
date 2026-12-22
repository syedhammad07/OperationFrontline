--!strict
-- Warden M5: all-round assault rifle, low recoil. Numbers from the GDD launch
-- roster; reserve ammo, draw, sprint-to-fire, bullet speed, recoil and spread are
-- grey-box placeholders to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "WardenM5",
	displayName = "Warden M5",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 28,
		minDamage = 20,
		falloffStart = 80,
		falloffEnd = 200,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 750,
	fireModes = { "Auto", "Semi" },
	magazineSize = 30,
	reserveAmmo = 120,
	reloadTacticalSeconds = 2.1,
	reloadEmptySeconds = 2.7,
	adsSeconds = 0.25,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.22,
	moveSpeedMultiplier = 1.0,
	adsMoveSpeed = 10,
	adsZoom = 0.8, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2600,
	maxRange = 1200,
	recoil = {
		verticalDegrees = 0.55,
		horizontalDegrees = { 0.1, 0.15, -0.05, 0.2, -0.1, 0.25, 0.05, -0.15 }, -- slight drift right
		recoveryDegreesPerSecond = 6,
		recoveryDelaySeconds = 0.12,
		adsMultiplier = 0.7,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.6,
	},
	spread = {
		hipDegrees = 2.5,
		movingDegrees = 2,
		airDegrees = 4,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
