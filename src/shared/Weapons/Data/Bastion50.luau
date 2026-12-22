--!strict
-- Bastion 50: semi-automatic anti-materiel rifle. Two body shots in quick
-- succession kill, one to the head; the trade is the slowest aim, draw and
-- movement of any gun. Grey-box numbers (M5 design).

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Bastion50",
	displayName = "Bastion 50",
	class = "Sniper",
	slot = "Primary",
	damage = {
		maxDamage = 104, -- one chest hit up close; two at sniper range
		minDamage = 70,
		falloffStart = 110,
		falloffEnd = 500,
		headMultiplier = 2.0,
		stomachMultiplier = 0.85,
	},
	pellets = 1,
	fireRateRpm = 90,
	fireModes = { "Semi" },
	magazineSize = 7,
	reserveAmmo = 28,
	reloadTacticalSeconds = 3.2,
	reloadEmptySeconds = 3.9,
	adsSeconds = 0.55,
	drawSeconds = 0.9,
	sprintToFireSeconds = 0.35,
	moveSpeedMultiplier = 0.9,
	adsMoveSpeed = 9,
	adsZoom = 0.3,
	muzzleVelocity = 3200,
	maxRange = 3500,
	recoil = {
		verticalDegrees = 5,
		horizontalDegrees = { 0.7, -0.5, 0.6 },
		recoveryDegreesPerSecond = 14,
		recoveryDelaySeconds = 0.18,
		adsMultiplier = 0.75,
		crouchMultiplier = 0.8,
		visualKickDegrees = 4,
	},
	spread = {
		hipDegrees = 7,
		movingDegrees = 5,
		airDegrees = 12,
		adsDegrees = 0,
		crouchMultiplier = 0.8,
	},
}

return config
