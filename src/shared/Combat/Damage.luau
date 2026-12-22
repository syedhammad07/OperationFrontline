--!strict
-- Shared damage model: range falloff, hit-zone multipliers and kill maths.
-- Pure functions with no Roblox dependencies, so the server, the client (for
-- predicted hit markers) and the Lune unit tests all use the same code.
-- The server is the only side whose result is ever applied to health.

local Damage = {}

export type HitZone = "Head" | "Torso" | "Stomach" | "Limb"

export type DamageProfile = {
	maxDamage: number, -- damage at or inside falloffStart (studs)
	minDamage: number, -- damage at or beyond falloffEnd (studs)
	falloffStart: number,
	falloffEnd: number,
	headMultiplier: number, -- 1.4 rifles, 1.5 pistols, 2.0 snipers (GDD)
	-- Below the ribs. Left out (1.0) for most guns; snipers set it under 1, so a
	-- one-shot kill needs the chest or the head.
	stomachMultiplier: number?,
}

local PLAYER_HEALTH = 100
local TORSO_MULTIPLIER = 1.0
local LIMB_MULTIPLIER = 0.9
local SECONDS_PER_MINUTE = 60

Damage.PLAYER_HEALTH = PLAYER_HEALTH
Damage.REGEN_DELAY_SECONDS = 5 -- GDD, Health: regenerates after 5 s without damage
Damage.REGEN_PER_SECOND = 20 -- placeholder; the GDD gives no rate

local function assertValidDistance(distance: number)
	if distance ~= distance or distance < 0 or distance == math.huge then
		error(`invalid distance: {distance}`, 3)
	end
end

local function zoneMultiplier(profile: DamageProfile, zone: HitZone): number
	if zone == "Head" then
		return profile.headMultiplier
	elseif zone == "Torso" then
		return TORSO_MULTIPLIER
	elseif zone == "Stomach" then
		return profile.stomachMultiplier or TORSO_MULTIPLIER
	elseif zone == "Limb" then
		return LIMB_MULTIPLIER
	end
	error(`unknown hit zone: {zone}`, 3)
end

-- Base damage at a distance, before the hit-zone multiplier.
function Damage.atDistance(profile: DamageProfile, distance: number): number
	assertValidDistance(distance)
	if distance <= profile.falloffStart then
		return profile.maxDamage
	end
	if distance >= profile.falloffEnd then
		return profile.minDamage
	end
	local t = (distance - profile.falloffStart) / (profile.falloffEnd - profile.falloffStart)
	return profile.maxDamage + (profile.minDamage - profile.maxDamage) * t
end

-- Final damage for one bullet hitting one zone.
function Damage.forHit(profile: DamageProfile, distance: number, zone: HitZone): number
	return Damage.atDistance(profile, distance) * zoneMultiplier(profile, zone)
end

-- Bullets needed to bring a full-health player to zero.
function Damage.shotsToKill(profile: DamageProfile, distance: number, zone: HitZone): number
	return math.ceil(PLAYER_HEALTH / Damage.forHit(profile, distance, zone))
end

-- Seconds from the first bullet to the killing bullet at a given fire rate.
function Damage.timeToKill(profile: DamageProfile, rpm: number, distance: number, zone: HitZone): number
	local shots = Damage.shotsToKill(profile, distance, zone)
	return (shots - 1) * SECONDS_PER_MINUTE / rpm
end

-- Health after `dt` seconds of regeneration. The dead stay dead.
function Damage.regenerate(health: number, maxHealth: number, secondsSinceDamage: number, dt: number): number
	if health <= 0 or health >= maxHealth or secondsSinceDamage < Damage.REGEN_DELAY_SECONDS then
		return health
	end
	return math.min(maxHealth, health + Damage.REGEN_PER_SECOND * dt)
end

return Damage
