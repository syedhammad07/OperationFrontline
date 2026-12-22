--!strict
-- Wisp PDW: personal defence weapon. Fires slower than the other SMGs but
-- keeps its damage further out and carries a 40-round magazine.
-- Grey-box numbers (M5 design).

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "WispPDW",
	displayName = "Wisp PDW",
	class = "SMG",
	slot = "Primary",
	damage = {
		maxDamage = 26,
		minDamage = 18,
		falloffStart = 40,
		falloffEnd = 120,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 850,
	fireModes = { "Auto", "Semi" },
	magazineSize = 40,
	reserveAmmo = 160,
	reloadTacticalSeconds = 2.2,
	reloadEmptySeconds = 2.7,
	adsSeconds = 0.2,
	drawSeconds = 0.45,
	sprintToFireSeconds = 0.15,
	moveSpeedMultiplier = 1.02,
	adsMoveSpeed = 11,
	adsZoom = 0.84, -- its own sight (PlaceholderModels)
	muzzleVelocity = 2000,
	maxRange = 700,
	recoil = {
		verticalDegrees = 0.5,
		horizontalDegrees = { -0.15, 0.2, -0.1, 0.15 },
		recoveryDegreesPerSecond = 8,
		recoveryDelaySeconds = 0.1,
		adsMultiplier = 0.72,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.6,
	},
	spread = {
		hipDegrees = 2.1,
		movingDegrees = 1.3,
		airDegrees = 3,
		adsDegrees = 0.22,
		crouchMultiplier = 0.8,
	},
}

return config
