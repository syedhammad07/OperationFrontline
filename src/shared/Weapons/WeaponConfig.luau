--!strict
-- The shape of a weapon data file, and the validator every file must pass.
-- Weapons are data, not scripts (GDD, Weapon framework): adding a gun means
-- adding a file in Data/ that satisfies this type, not writing new code.

local Damage = require("../Combat/Damage")

local WeaponConfig = {}

export type WeaponClass =
	"AssaultRifle"
	| "BurstRifle"
	| "SMG"
	| "Sniper"
	| "Marksman"
	| "Shotgun"
	| "LMG"
	| "Pistol"
export type FireMode = "Auto" | "Semi" | "Burst" | "Bolt" | "Pump"
export type Slot = "Primary" | "Secondary"

-- The learnable recoil pattern that moves the aim point (GDD, Mechanics > Recoil).
-- Degrees per shot; positive pitch is up, positive yaw is right. The horizontal
-- list repeats, so each gun has its own fixed sideways drift.
export type RecoilProfile = {
	verticalDegrees: number,
	horizontalDegrees: { number },
	recoveryDegreesPerSecond: number,
	recoveryDelaySeconds: number, -- pause after the last shot before recovery starts
	adsMultiplier: number,
	crouchMultiplier: number,
	visualKickDegrees: number, -- camera roll and weapon motion only; never moves the bullet
}

-- Cone half-angles in degrees (GDD, Mechanics > Aiming down sights).
export type SpreadProfile = {
	hipDegrees: number,
	movingDegrees: number, -- added at full walk speed, scaled by speed
	airDegrees: number, -- added while airborne
	adsDegrees: number,
	crouchMultiplier: number,
}

export type Config = {
	id: string,
	displayName: string,
	class: WeaponClass,
	slot: Slot,
	damage: Damage.DamageProfile,
	pellets: number, -- 1 for everything except shotguns
	pelletSpreadDegrees: number?, -- shotguns: cone each pellet leaves within, around the aim
	fireRateRpm: number,
	fireModes: { FireMode },
	magazineSize: number,
	reserveAmmo: number,
	reloadTacticalSeconds: number,
	reloadEmptySeconds: number,
	adsSeconds: number,
	drawSeconds: number, -- weapon switch time, 0.3–0.9 s (GDD, Animation)
	sprintToFireSeconds: number, -- 0.12–0.35 s (GDD, Movement)
	moveSpeedMultiplier: number, -- 0.90 (LMG) to 1.05 (pistol)
	adsMoveSpeed: number, -- 9–11 studs/s
	adsZoom: number, -- field of view multiplier while aiming (iron sights)
	muzzleVelocity: number, -- studs/s
	maxRange: number, -- studs; the bullet is removed beyond this
	recoil: RecoilProfile,
	spread: SpreadProfile,
	burstCount: number?, -- required when fireModes has Burst
	burstCooldownSeconds: number?, -- pause after each burst
	reloadPerRoundSeconds: number?, -- set for shell-by-shell (pump) reloads
	noChamberedRound: boolean?, -- revolvers and open-bolt belt guns: a tactical reload gives no extra round
	blockedSlots: { string }?, -- attachment slots this weapon can't use (see Attachments)
	-- Set only on a built weapon (Attachments.build), never in a data file:
	attachments: { string }?,
	suppressed: boolean?,
	laser: boolean?,
	scopeGlint: boolean?,
	flashHidden: boolean?,
}

local VALID_CLASSES = {
	AssaultRifle = true,
	BurstRifle = true,
	SMG = true,
	Sniper = true,
	Marksman = true,
	Shotgun = true,
	LMG = true,
	Pistol = true,
}
local VALID_FIRE_MODES = { Auto = true, Semi = true, Burst = true, Bolt = true, Pump = true }
local VALID_SLOTS = { Primary = true, Secondary = true }

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function checkRange(problems: { string }, name: string, value: any, min: number, max: number)
	if not isFiniteNumber(value) then
		table.insert(problems, `{name} must be a finite number`)
	elseif value < min or value > max then
		table.insert(problems, `{name} must be between {min} and {max}, got {value}`)
	end
end

local function validateDamage(problems: { string }, damage: any)
	if type(damage) ~= "table" then
		table.insert(problems, "damage profile is missing")
		return
	end
	checkRange(problems, "damage.maxDamage", damage.maxDamage, 1, 300)
	checkRange(problems, "damage.minDamage", damage.minDamage, 1, 300)
	checkRange(problems, "damage.falloffStart", damage.falloffStart, 0, 2000)
	checkRange(problems, "damage.falloffEnd", damage.falloffEnd, 0, 4000)
	checkRange(problems, "damage.headMultiplier", damage.headMultiplier, 1, 3)
	if damage.stomachMultiplier ~= nil then
		checkRange(problems, "damage.stomachMultiplier", damage.stomachMultiplier, 0.5, 1)
	end
	if isFiniteNumber(damage.minDamage) and isFiniteNumber(damage.maxDamage) then
		if damage.minDamage > damage.maxDamage then
			table.insert(problems, "damage.minDamage must not exceed damage.maxDamage")
		end
	end
	if isFiniteNumber(damage.falloffStart) and isFiniteNumber(damage.falloffEnd) then
		if damage.falloffEnd <= damage.falloffStart then
			table.insert(problems, "damage.falloffEnd must be greater than damage.falloffStart")
		end
	end
end

local function validateFireModes(problems: { string }, fireModes: any)
	if type(fireModes) ~= "table" or #fireModes == 0 then
		table.insert(problems, "fireModes must list at least one mode")
		return
	end
	for _, mode in fireModes do
		if not VALID_FIRE_MODES[mode] then
			table.insert(problems, `unknown fire mode {tostring(mode)}`)
		end
	end
end

local function validateRecoil(problems: { string }, recoil: any)
	if type(recoil) ~= "table" then
		table.insert(problems, "recoil profile is missing")
		return
	end
	checkRange(problems, "recoil.verticalDegrees", recoil.verticalDegrees, 0, 10)
	checkRange(problems, "recoil.recoveryDegreesPerSecond", recoil.recoveryDegreesPerSecond, 0, 100)
	checkRange(problems, "recoil.recoveryDelaySeconds", recoil.recoveryDelaySeconds, 0, 2)
	checkRange(problems, "recoil.adsMultiplier", recoil.adsMultiplier, 0.1, 1.5)
	checkRange(problems, "recoil.crouchMultiplier", recoil.crouchMultiplier, 0.1, 1.5)
	checkRange(problems, "recoil.visualKickDegrees", recoil.visualKickDegrees, 0, 10)
	if type(recoil.horizontalDegrees) ~= "table" or #recoil.horizontalDegrees == 0 then
		table.insert(problems, "recoil.horizontalDegrees must list at least one value")
		return
	end
	for index, value in recoil.horizontalDegrees do
		checkRange(problems, `recoil.horizontalDegrees[{index}]`, value, -10, 10)
	end
end

local function validateSpread(problems: { string }, spread: any)
	if type(spread) ~= "table" then
		table.insert(problems, "spread profile is missing")
		return
	end
	checkRange(problems, "spread.hipDegrees", spread.hipDegrees, 0, 20)
	checkRange(problems, "spread.movingDegrees", spread.movingDegrees, 0, 20)
	checkRange(problems, "spread.airDegrees", spread.airDegrees, 0, 30)
	checkRange(problems, "spread.adsDegrees", spread.adsDegrees, 0, 10)
	checkRange(problems, "spread.crouchMultiplier", spread.crouchMultiplier, 0.1, 1.5)
end

-- Attachment slots (Attachments.SLOTS is this list; kept here so weapon data
-- can be checked without a require cycle).
WeaponConfig.ATTACHMENT_SLOTS =
	table.freeze({ "Optic", "Muzzle", "Barrel", "Underbarrel", "Stock", "Magazine", "Ammo" }) :: { string }

local function validateBlockedSlots(problems: { string }, blocked: unknown)
	if blocked == nil then
		return
	end
	if type(blocked) ~= "table" then
		table.insert(problems, "blockedSlots must be a list of slot names")
		return
	end
	for _, slot in blocked :: { unknown } do
		if type(slot) ~= "string" or not table.find(WeaponConfig.ATTACHMENT_SLOTS, slot) then
			table.insert(problems, `blockedSlots has an unknown slot {tostring(slot)}`)
		end
	end
end

local function validateModeExtras(problems: { string }, config: Config)
	if type(config.fireModes) == "table" and table.find(config.fireModes :: { string }, "Burst") then
		checkRange(problems, "burstCount", config.burstCount, 2, 5)
		checkRange(problems, "burstCooldownSeconds", config.burstCooldownSeconds, 0, 2)
	end
	if type(config.pellets) == "number" and config.pellets > 1 then
		checkRange(problems, "pelletSpreadDegrees", config.pelletSpreadDegrees, 0.5, 15)
	elseif config.pelletSpreadDegrees ~= nil then
		table.insert(problems, "pelletSpreadDegrees is only for weapons with more than one pellet")
	end
	if config.reloadPerRoundSeconds ~= nil then
		checkRange(problems, "reloadPerRoundSeconds", config.reloadPerRoundSeconds, 0.1, 2)
	end
	validateBlockedSlots(problems, config.blockedSlots)
	for _, flag in { "noChamberedRound", "suppressed", "laser", "scopeGlint", "flashHidden" } do
		local value = (config :: any)[flag]
		if value ~= nil and type(value) ~= "boolean" then
			table.insert(problems, `{flag} must be true, false or left out`)
		end
	end
end

-- Returns a list of problems; an empty list means the config is valid.
function WeaponConfig.validate(config: Config): { string }
	local problems: { string } = {}

	if type(config.id) ~= "string" or not string.match(config.id, "^[%w_]+$") then
		table.insert(problems, "id must be a non-empty word (letters, digits, underscore)")
	end
	if type(config.displayName) ~= "string" or config.displayName == "" then
		table.insert(problems, "displayName must be a non-empty string")
	end
	if not VALID_CLASSES[config.class] then
		table.insert(problems, `unknown class {tostring(config.class)}`)
	end
	if not VALID_SLOTS[config.slot] then
		table.insert(problems, `unknown slot {tostring(config.slot)}`)
	end

	validateDamage(problems, config.damage)
	validateFireModes(problems, config.fireModes)

	checkRange(problems, "pellets", config.pellets, 1, 16)
	checkRange(problems, "fireRateRpm", config.fireRateRpm, 20, 1500)
	checkRange(problems, "magazineSize", config.magazineSize, 1, 200)
	checkRange(problems, "reserveAmmo", config.reserveAmmo, 0, 1000)
	checkRange(problems, "reloadTacticalSeconds", config.reloadTacticalSeconds, 0.2, 10)
	checkRange(problems, "reloadEmptySeconds", config.reloadEmptySeconds, 0.2, 10)
	checkRange(problems, "adsSeconds", config.adsSeconds, 0.05, 1)
	checkRange(problems, "drawSeconds", config.drawSeconds, 0.3, 0.9)
	checkRange(problems, "sprintToFireSeconds", config.sprintToFireSeconds, 0.12, 0.35)
	checkRange(problems, "moveSpeedMultiplier", config.moveSpeedMultiplier, 0.9, 1.05)
	checkRange(problems, "adsMoveSpeed", config.adsMoveSpeed, 9, 11)
	checkRange(problems, "adsZoom", config.adsZoom, 0.1, 1)
	checkRange(problems, "muzzleVelocity", config.muzzleVelocity, 200, 6000)
	checkRange(problems, "maxRange", config.maxRange, 50, 4000)
	validateRecoil(problems, config.recoil)
	validateSpread(problems, config.spread)
	validateModeExtras(problems, config)

	return problems
end

return WeaponConfig
