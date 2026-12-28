--!strict
-- Harrier .300: heavy subsonic rounds: strong up close, slow in flight and quick
-- to lose damage.

local WeaponConfig = require("../WeaponConfig")

local config: WeaponConfig.Config = {
	id = "Harrier300",
	displayName = "Harrier .300",
	class = "AssaultRifle",
	slot = "Primary",
	damage = {
		maxDamage = 36,
		minDamage = 22,
		falloffStart = 50,
		falloffEnd = 130,
		headMultiplier = 1.4,
	},
	pellets = 1,
	fireRateRpm = 560,
	fireModes = { "Auto", "Semi" },
	magazineSize = 30,
	reserveAmmo = 120,
	reloadTacticalSeconds = 2.2,
	reloadEmptySeconds = 2.7,
	adsSeconds = 0.25,
	drawSeconds = 0.6,
	sprintToFireSeconds = 0.22,
	moveSpeedMultiplier = 1,
	adsMoveSpeed = 10,
	adsZoom = 0.82,
	muzzleVelocity = 1500,
	maxRange = 700,
	recoil = {
		verticalDegrees = 0.7,
		horizontalDegrees = { 0.1, -0.15, 0.12 },
		recoveryDegreesPerSecond = 6.5,
		recoveryDelaySeconds = 0.12,
		adsMultiplier = 0.68,
		crouchMultiplier = 0.85,
		visualKickDegrees = 1.1,
	},
	spread = {
		hipDegrees = 2.7,
		movingDegrees = 2,
		airDegrees = 4.5,
		adsDegrees = 0.2,
		crouchMultiplier = 0.8,
	},
}

return config
