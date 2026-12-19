--!strict
-- Hornet MP: machine pistol. An automatic secondary with a very high rate of
-- fire and almost no range. The barrel is part of the frame, so it takes no
-- barrel attachments. Grey-box numbers (M5 design).

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "HornetMP",
	displayName = "Hornet MP",
	class = "Pistol",
	slot = "Secondary",
	damage = {
		maxDamage = 20,
		minDamage = 11,
		falloffStart = 15,
		falloffEnd = 50,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 1100,
	fireModes = { "Auto", "Semi" },
	magazineSize = 20,
	reserveAmmo = 100,
	reloadTacticalSeconds = 1.6,
	reloadEmptySeconds = 2.0,
	blockedSlots = { "Barrel" }, -- the barrel is fixed in the frame
	adsSeconds = 0.16,
	drawSeconds = 0.35,
	sprintToFireSeconds = 0.12,
	moveSpeedMultiplier = 1.05,
	adsMoveSpeed = 11,
	adsZoom = 0.9,
	muzzleVelocity = 1200,
	maxRange = 350,
	recoil = {
		verticalDegrees = 0.55,
		horizontalDegrees = { 0.35, -0.4, 0.3, -0.35, 0.45, -0.3 }, -- hard to hold on target
		recoveryDegreesPerSecond = 10,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.8,
		crouchMultiplier = 0.85,
		visualKickDegrees = 0.8,
	},
	spread = {
		hipDegrees = 2.4,
		movingDegrees = 1.2,
		airDegrees = 3,
		adsDegrees = 0.45,
		crouchMultiplier = 0.85,
	},
}

return config
