--!strict
-- Torrent 6: light rounds at a huge rate from a big box, spread wider than the
-- others.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Torrent6",
	displayName = "Torrent 6",
	class = "LMG",
	slot = "Primary",
	damage = {
		maxDamage = 23,
		minDamage = 16,
		falloffStart = 60,
		falloffEnd = 180,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 1000,
	fireModes = { "Auto" },
	magazineSize = 120,
	reserveAmmo = 240,
	reloadTacticalSeconds = 6.4,
	reloadEmptySeconds = 7.4,
	noChamberedRound = true,
	adsSeconds = 0.5,
	drawSeconds = 0.85,
	sprintToFireSeconds = 0.32,
	moveSpeedMultiplier = 0.9,
	adsMoveSpeed = 9,
	adsZoom = 0.8,
	muzzleVelocity = 2300,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 0.46,
		horizontalDegrees = { 0.25, -0.3, 0.2, -0.35, 0.3 },
		recoveryDegreesPerSecond = 5.5,
		recoveryDelaySeconds = 0.15,
		adsMultiplier = 0.65,
		crouchMultiplier = 0.75,
		visualKickDegrees = 0.7,
	},
	spread = {
		hipDegrees = 4,
		movingDegrees = 2.5,
		airDegrees = 5,
		adsDegrees = 0.35,
		crouchMultiplier = 0.75,
	},
}

return config
