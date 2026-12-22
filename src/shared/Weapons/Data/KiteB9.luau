--!strict
-- Kite B9: bullpup rifle. A rifle-length barrel in a short body, so it is
-- steady and keeps its range. The action sits in the stock, so it takes no
-- stock attachments. Grey-box numbers (M5 design).

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "KiteB9",
	displayName = "Kite B9",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 30,
		minDamage = 25,
		falloffStart = 120, -- full-length barrel in a short gun: hits hard further out
		falloffEnd = 280,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 680,
	fireModes = { "Auto", "Semi" },
	magazineSize = 30,
	reserveAmmo = 150,
	reloadTacticalSeconds = 2.7, -- the magazine sits behind the grip
	reloadEmptySeconds = 3.3,
	blockedSlots = { "Stock" }, -- bullpup: the action is the stock
	adsSeconds = 0.24,
	drawSeconds = 0.55,
	sprintToFireSeconds = 0.2,
	moveSpeedMultiplier = 1.0,
	adsMoveSpeed = 10,
	adsZoom = 0.7, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2900,
	maxRange = 1200,
	recoil = {
		verticalDegrees = 0.48,
		horizontalDegrees = { 0.1, -0.12, 0.08, -0.1 }, -- very little side drift
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.68,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.8,
	},
	spread = {
		hipDegrees = 2.9,
		movingDegrees = 1.8,
		airDegrees = 4.5,
		adsDegrees = 0.15,
		crouchMultiplier = 0.8,
	},
}

return config
