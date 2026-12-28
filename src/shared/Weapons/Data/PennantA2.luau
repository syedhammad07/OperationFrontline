--!strict
-- Pennant A2: the long service rifle. Fires slower than the Warden but keeps its
-- damage much further out.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "PennantA2",
	displayName = "Pennant A2",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 31,
		minDamage = 25,
		falloffStart = 110,
		falloffEnd = 270,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 620,
	fireModes = { "Auto", "Semi" },
	magazineSize = 30,
	reserveAmmo = 120,
	reloadTacticalSeconds = 2.2,
	reloadEmptySeconds = 2.8,
	adsSeconds = 0.3,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.22,
	moveSpeedMultiplier = 0.98,
	adsMoveSpeed = 10,
	adsZoom = 0.82,
	muzzleVelocity = 3000,
	maxRange = 1500,
	recoil = {
		verticalDegrees = 0.62,
		horizontalDegrees = { 0.08, -0.12, 0.1, 0.15, -0.1 },
		recoveryDegreesPerSecond = 6.5,
		recoveryDelaySeconds = 0.12,
		adsMultiplier = 0.68,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.9,
	},
	spread = {
		hipDegrees = 3,
		movingDegrees = 2,
		airDegrees = 4.5,
		adsDegrees = 0.1,
		crouchMultiplier = 0.8,
	},
}

return config
