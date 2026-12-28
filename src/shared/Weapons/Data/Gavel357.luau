--!strict
-- Gavel .357: a snub revolver: as deadly as the Mag 44 across a room and quicker
-- to raise.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Gavel357",
	displayName = "Gavel .357",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 50,
		minDamage = 28,
		falloffStart = 24,
		falloffEnd = 72,
		headMultiplier = 1.5,
	},
	pellets = 1,
	fireRateRpm = 200,
	fireModes = { "Semi" },
	magazineSize = 6,
	reserveAmmo = 36,
	reloadTacticalSeconds = 2.3,
	reloadEmptySeconds = 2.3,
	noChamberedRound = true,
	blockedSlots = { "Magazine" },
	adsSeconds = 0.16,
	drawSeconds = 0.35,
	sprintToFireSeconds = 0.12,
	moveSpeedMultiplier = 1.05,
	adsMoveSpeed = 11,
	adsZoom = 0.92,
	muzzleVelocity = 1300,
	maxRange = 350,
	recoil = {
		verticalDegrees = 3.3,
		horizontalDegrees = { 0.6, -0.5, 0.55 },
		recoveryDegreesPerSecond = 11,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.78,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3,
	},
	spread = {
		hipDegrees = 2,
		movingDegrees = 1.5,
		airDegrees = 3.5,
		adsDegrees = 0.25,
		crouchMultiplier = 0.85,
	},
}

return config
