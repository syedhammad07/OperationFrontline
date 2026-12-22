--!strict
-- Twinbore 10: double-barrel shotgun. Two shells fired as fast as the trigger
-- is pulled, both reloaded together. Either barrel kills up close.
-- Break-action, so it has no magazine slot. Grey-box numbers (M5 design).

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Twinbore10",
	displayName = "Twinbore 10",
	class = "Shotgun",
	slot = "Primary",
	damage = { -- per pellet
		maxDamage = 20,
		minDamage = 6,
		falloffStart = 14,
		falloffEnd = 45,
		headMultiplier = 1.4,
	},
	pellets = 10,
	pelletSpreadDegrees = 3.6,
	fireRateRpm = 240,
	fireModes = { "Semi" },
	magazineSize = 2,
	reserveAmmo = 24,
	reloadTacticalSeconds = 2.2,
	reloadEmptySeconds = 2.2,
	noChamberedRound = true, -- both barrels are the magazine
	blockedSlots = { "Magazine" }, -- break-action: no magazine
	adsSeconds = 0.22,
	drawSeconds = 0.55,
	sprintToFireSeconds = 0.18,
	moveSpeedMultiplier = 0.99,
	adsMoveSpeed = 10,
	adsZoom = 0.9,
	muzzleVelocity = 1100,
	maxRange = 220,
	recoil = {
		verticalDegrees = 3.5,
		horizontalDegrees = { 0.8, -0.8 },
		recoveryDegreesPerSecond = 16,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.85,
		crouchMultiplier = 0.85,
		visualKickDegrees = 3,
	},
	spread = {
		hipDegrees = 1.5,
		movingDegrees = 1,
		airDegrees = 3,
		adsDegrees = 0.5,
		crouchMultiplier = 0.85,
	},
}

return config
