--!strict
-- Bullet flight with muzzle velocity and gravity drop (GDD, Mechanics >
-- Shooting). Takes Roblox Vector3 values but never calls the Vector3 global,
-- so Lune tests can pass in their own Vector3s. Callers pass gravity as a
-- vector (from Workspace.Gravity), so a map with different gravity just works.

local Ballistics = {}

function Ballistics.positionAt(origin: Vector3, velocity: Vector3, gravity: Vector3, t: number): Vector3
	return origin + velocity * t + gravity * (0.5 * t * t)
end

-- Vertical drop after travelling `distance` studs, for quick range checks.
function Ballistics.dropAt(distance: number, speed: number, gravityMagnitude: number): number
	local t = distance / speed
	return 0.5 * gravityMagnitude * t * t
end

-- Time at which the bullet's progress along its firing direction reaches
-- `along` studs. Solves along = speed*t + 0.5*(g·d)*t², taking the first
-- positive root, and falls back to the straight-line time.
local function timeAlong(along: number, speed: number, gravityAlong: number): number
	local a = 0.5 * gravityAlong
	if math.abs(a) < 1e-9 then
		return along / speed
	end
	local discriminant = speed * speed + 4 * a * along
	if discriminant < 0 then
		return along / speed
	end
	return (-speed + math.sqrt(discriminant)) / (2 * a)
end

-- How far `point` is from the bullet's path. Returns the miss distance, the
-- flight time at the closest point, and the distance along the firing
-- direction. Used by the server to check that a reported hit lies on the path
-- of the shot the client said it fired (no curving bullets).
function Ballistics.pathError(
	origin: Vector3,
	direction: Vector3,
	speed: number,
	gravity: Vector3,
	point: Vector3
): (number, number, number)
	local along = (point - origin):Dot(direction)
	local t = timeAlong(along, speed, gravity:Dot(direction))
	local expected = Ballistics.positionAt(origin, direction * speed, gravity, t)
	return (point - expected).Magnitude, t, along
end

return Ballistics
