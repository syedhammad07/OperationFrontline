--!strict
-- The recoil pattern that moves the aim point (GDD, Mechanics > Recoil). Each
-- shot adds the weapon's fixed vertical climb and the next value from its
-- sideways list; after a short pause the offset returns towards zero. Pure:
-- degrees in, degrees out. Visual kick (camera roll, weapon motion) is separate
-- and never changes where bullets go.

local WeaponConfig = require("../Weapons/WeaponConfig")

local Recoil = {}

export type State = {
	read pitch: number, -- degrees, positive is up
	read yaw: number, -- degrees, positive is right
	read shotIndex: number,
	read lastShotAt: number,
}

function Recoil.new(): State
	return { pitch = 0, yaw = 0, shotIndex = 0, lastShotAt = -math.huge }
end

local function multiplier(profile: WeaponConfig.RecoilProfile, aimProgress: number, crouched: boolean): number
	local aim = math.clamp(aimProgress, 0, 1)
	local scale = 1 + (profile.adsMultiplier - 1) * aim
	if crouched then
		scale *= profile.crouchMultiplier
	end
	return scale
end

function Recoil.kick(
	state: State,
	profile: WeaponConfig.RecoilProfile,
	now: number,
	aimProgress: number,
	crouched: boolean
): State
	local scale = multiplier(profile, aimProgress, crouched)
	local pattern = profile.horizontalDegrees
	local sideways = pattern[state.shotIndex % #pattern + 1]
	return {
		pitch = state.pitch + profile.verticalDegrees * scale,
		yaw = state.yaw + sideways * scale,
		shotIndex = state.shotIndex + 1,
		lastShotAt = now,
	}
end

-- Moves the offset straight back towards zero at a fixed angular speed, once
-- the recovery delay after the last shot has passed. Linear, so the result is
-- the same at any frame rate.
function Recoil.recover(state: State, profile: WeaponConfig.RecoilProfile, now: number, dt: number): State
	local sinceDelay = now - state.lastShotAt - profile.recoveryDelaySeconds
	if sinceDelay <= 0 or (state.pitch == 0 and state.yaw == 0) then
		return state
	end
	local activeTime = math.min(dt, sinceDelay)
	local amount = profile.recoveryDegreesPerSecond * activeTime
	local size = math.sqrt(state.pitch * state.pitch + state.yaw * state.yaw)
	if size <= amount then
		return { pitch = 0, yaw = 0, shotIndex = 0, lastShotAt = state.lastShotAt }
	end
	local keep = (size - amount) / size
	return {
		pitch = state.pitch * keep,
		yaw = state.yaw * keep,
		shotIndex = state.shotIndex,
		lastShotAt = state.lastShotAt,
	}
end

return Recoil
