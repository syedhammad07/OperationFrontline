--!strict
-- Marshal 14: semi-automatic marksman rifle for long range. Numbers from the GDD launch roster (damage, falloff, rate of fire,
-- magazine, reloads, ADS time); everything else is a grey-box placeholder
-- to be tuned in play tests.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Marshal14",
	displayName = "Marshal 14",
	class = "Marksman",
	slot = "Primary",
	damage = {
		maxDamage = 45,
		minDamage = 38,
		falloffStart = 150,
		falloffEnd = 350,
		headMultiplier = 1.6,
	},
	pellets = 1,
	fireRateRpm = 300, -- the most a player can fire, however fast they click
	fireModes = { "Semi" },
	magazineSize = 15,
	reserveAmmo = 60,
	reloadTacticalSeconds = 2.3,
	reloadEmptySeconds = 2.9,
	adsSeconds = 0.35,
	drawSeconds = 0.7,
	sprintToFireSeconds = 0.3,
	moveSpeedMultiplier = 0.95,
	adsMoveSpeed = 9.5,
	adsZoom = 0.5, -- placeholder low-power scope until optics are chosen
	muzzleVelocity = 3000,
	maxRange = 2000,
	recoil = {
		verticalDegrees = 1.8,
		horizontalDegrees = { 0.3, -0.2, 0.25, -0.3 },
		recoveryDegreesPerSecond = 12,
		recoveryDelaySeconds = 0.08,
		adsMultiplier = 0.7,
		crouchMultiplier = 0.8,
		visualKickDegrees = 2,
	},
	spread = {
		hipDegrees = 4.5,
		movingDegrees = 2.5,
		airDegrees = 7,
		adsDegrees = 0.05,
		crouchMultiplier = 0.8,
	},
}

return config
