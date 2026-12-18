--!strict
-- Bullet spread (GDD, Mechanics > Aiming down sights): a hip-fire cone that
-- grows with movement and jumping and shrinks when crouched, blended to the
-- tight ADS cone as the player aims in. Pure: callers supply random numbers.

local WeaponConfig = require("../Weapons/WeaponConfig")

local Spread = {}

-- movingFraction is speed divided by walk speed (clamped to 0..1).
function Spread.coneDegrees(
	profile: WeaponConfig.SpreadProfile,
	aimProgress: number,
	movingFraction: number,
	grounded: boolean,
	crouched: boolean
): number
	local hip = profile.hipDegrees + profile.movingDegrees * math.clamp(movingFraction, 0, 1)
	if not grounded then
		hip += profile.airDegrees
	end
	if crouched then
		hip *= profile.crouchMultiplier
	end
	local aim = math.clamp(aimProgress, 0, 1)
	return hip + (profile.adsDegrees - hip) * aim
end

-- A point spread evenly over the cone's disc, from two uniform numbers in
-- [0, 1). Returns (pitch, yaw) offsets in radians.
function Spread.offset(coneDegrees: number, u: number, v: number): (number, number)
	if coneDegrees <= 0 then
		return 0, 0
	end
	local radius = math.rad(coneDegrees) * math.sqrt(u)
	local angle = 2 * math.pi * v
	return radius * math.cos(angle), radius * math.sin(angle)
end

return Spread
