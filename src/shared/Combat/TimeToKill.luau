--!strict
-- How fast a whole weapon kills, not just one bullet: its own rate of fire, the
-- pause between bursts, and the share of a shotgun's pellets that still land at
-- a distance. Used by the balance table (scripts/balance) and by the tests that
-- keep every gun inside the limits the game was tuned to.

local Damage = require("./Damage")
local WeaponConfig = require("../Weapons/WeaponConfig")

local TimeToKill = {}

export type Kill = {
	read shots: number, -- trigger pulls (or rounds) needed
	read seconds: number, -- from the first hit to the killing one
}

local SECONDS_PER_MINUTE = 60
local BODY_RADIUS = 1.1 -- studs: a soldier's chest and arms, seen from the front

-- Pellets of one blast that land, spread evenly over the cone.
local function pelletsLanding(config: WeaponConfig.Config, distance: number): number
	local spread = config.pelletSpreadDegrees
	if config.pellets <= 1 or not spread then
		return config.pellets
	end
	local coneRadius = math.tan(math.rad(spread)) * distance
	local share = if coneRadius <= BODY_RADIUS then 1 else (BODY_RADIUS / coneRadius) ^ 2
	return math.max(1, math.floor(config.pellets * share + 0.5))
end

-- When round `index` (1 is the first) leaves the barrel, in seconds.
local function roundTime(config: WeaponConfig.Config, index: number): number
	local interval = SECONDS_PER_MINUTE / config.fireRateRpm
	local burst = config.burstCount
	if config.fireModes[1] ~= "Burst" or not burst then
		return (index - 1) * interval
	end
	local pauses = (index - 1) // burst
	return (index - 1) * interval + pauses * (config.burstCooldownSeconds or 0)
end

function TimeToKill.at(config: WeaponConfig.Config, distance: number, zone: Damage.HitZone): Kill
	local perShot = Damage.forHit(config.damage, distance, zone) * pelletsLanding(config, distance)
	local shots = math.ceil(Damage.PLAYER_HEALTH / perShot)
	return { shots = shots, seconds = roundTime(config, shots) }
end

return TimeToKill
