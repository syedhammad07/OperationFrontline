--!strict
-- How much of a straight line is clear before it enters a ball. Tree crowns
-- cannot be found by ray casts (bullets must pass through them), so the
-- cameras measure them with this instead.

local SphereGap = {}

-- The share (0..1) of `offset` that can be walked from `from` before touching
-- the ball. A line that starts inside the ball counts as clear: there is
-- nowhere better to stand.
function SphereGap.share(from: Vector3, offset: Vector3, centre: Vector3, radius: number): number
	local length = offset.Magnitude
	if length == 0 then
		return 1
	end
	local toCentre = centre - from
	if toCentre.Magnitude <= radius then
		return 1
	end
	local along = toCentre:Dot(offset / length)
	if along <= 0 then
		return 1
	end
	local missSquared = toCentre:Dot(toCentre) - along * along
	local depthSquared = radius * radius - missSquared
	if depthSquared <= 0 then
		return 1
	end
	return math.min((along - math.sqrt(depthSquared)) / length, 1)
end

return SphereGap
