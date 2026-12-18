--!strict
-- P9 Service: reliable semi-auto sidearm. Numbers from the GDD launch roster;
-- reserve ammo, draw, sprint-to-fire, bullet speed, recoil and spread are
-- grey-box placeholders to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "P9Service",
	displayName = "P9 Service",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 25,
		minDamage = 18,
		falloffStart = 30,
		falloffEnd = 80,
		headMultiplier = 1.5,
	},
	pellets = 1,
	fireRateRpm = 450,
	fireModes = { "Semi" },
	magazineSize = 15,
	reserveAmmo = 45,
	reloadTacticalSeconds = 1.5,
	reloadEmptySeconds = 1.9,
	adsSeconds = 0.15,
	drawSeconds = 0.35,
	sprintToFireSeconds = 0.12,
	moveSpeedMultiplier = 1.05,
	adsMoveSpeed = 11,
	adsZoom = 0.9,
	muzzleVelocity = 1300,
	maxRange = 500,
	recoil = {
		verticalDegrees = 1.1,
		horizontalDegrees = { 0.2, -0.15, 0.25, -0.2 },
		recoveryDegreesPerSecond = 10,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.75,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1,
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
