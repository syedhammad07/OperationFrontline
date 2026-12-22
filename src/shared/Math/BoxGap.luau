--!strict
-- How much of a straight line is clear before it enters an upright box. The
-- cameras use it for windows: bullets pass through the opening, so ray casts
-- say nothing about it once the glass is gone.

local BoxGap = {}

-- The share (0..1) of `offset` that can be walked from `from` before touching
-- the box, which is `margin` larger on every side. 0 for a start inside it.
function BoxGap.share(from: Vector3, offset: Vector3, centre: Vector3, size: Vector3, margin: number): number
	local enter, leave = 0, 1
	local starts = { from.X - centre.X, from.Y - centre.Y, from.Z - centre.Z }
	local steps = { offset.X, offset.Y, offset.Z }
	local halves = { size.X / 2 + margin, size.Y / 2 + margin, size.Z / 2 + margin }
	for axis = 1, 3 do
		local start, step, half = starts[axis], steps[axis], halves[axis]
		if step == 0 then
			if math.abs(start) >= half then
				return 1
			end
			continue
		end
		local a, b = (-half - start) / step, (half - start) / step
		enter = math.max(enter, math.min(a, b))
		leave = math.min(leave, math.max(a, b))
	end
	return if enter < leave then enter else 1
end

return BoxGap
