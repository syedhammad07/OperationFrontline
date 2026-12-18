--!strict
-- Field of view rules (GDD, Camera): 70 by default, adjustable 60–100 in
-- Settings, and aiming zoom is a multiplier on the player's chosen value.

local FieldOfView = {}

FieldOfView.DEFAULT = 70
FieldOfView.MIN = 60
FieldOfView.MAX = 100

function FieldOfView.clamp(value: number): number
	if value ~= value or value == math.huge or value == -math.huge then
		return FieldOfView.DEFAULT
	end
	return math.clamp(value, FieldOfView.MIN, FieldOfView.MAX)
end

-- Field of view while aiming, for a weapon or optic zoom multiplier in (0, 1].
function FieldOfView.aiming(chosen: number, zoomMultiplier: number): number
	if not (zoomMultiplier > 0 and zoomMultiplier <= 1) then
		error(`zoom multiplier must be in (0, 1], got {zoomMultiplier}`, 2)
	end
	return FieldOfView.clamp(chosen) * zoomMultiplier
end

return FieldOfView
