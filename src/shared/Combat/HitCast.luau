--!strict
-- The raycast every bullet and every bot sight line uses.
--
-- Roblox Humanoids switch CanCollide off on the head and limbs (only the
-- root and the two torso parts stay solid), so a ray that respects CanCollide
-- passes straight through heads, arms and legs. Ignoring CanCollide instead
-- would let non-solid decoration (glass, signs, light fittings) stop bullets.
-- So the cast ignores CanCollide, treats body parts as solid, and steps past
-- anything else that is not solid by adding it to the filter and carrying on.
-- Accessories are already left out: SoldierService sets CanQuery off on them.

local HitCast = {}

HitCast.MAX_PASSES = 8 -- non-solid parts skipped on one cast before giving up
local MIN_REMAINING = 1e-3

-- A direct child of a model that has a Humanoid: head, torso, arm, leg, root.
function HitCast.isBodyPart(part: any): boolean
	local parent = part.Parent
	return parent ~= nil and parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid") ~= nil
end

-- Whether a ray stops at this part.
function HitCast.stops(part: any): boolean
	return part.CanCollide == true or HitCast.isBodyPart(part)
end

-- Casts from origin along direction (whose length is the range) and returns
-- the first part that stops it, or nil. params.RespectCanCollide is switched
-- off, and parts skipped on the way are added to its filter, so a caller that
-- reuses params (a bullet stepped every frame) skips them again for free.
-- world is Workspace (anything with :Raycast); typed loosely so tests can fake it.
function HitCast.cast(world: any, origin: Vector3, direction: Vector3, params: any): RaycastResult?
	params.RespectCanCollide = false
	local from, remaining = origin, direction
	for _ = 1, HitCast.MAX_PASSES do
		local result = world:Raycast(from, remaining, params)
		if not result or HitCast.stops(result.Instance) then
			return result
		end
		params:AddToFilter(result.Instance)
		remaining -= result.Position - from
		from = result.Position
		if remaining.Magnitude < MIN_REMAINING or remaining:Dot(direction) <= 0 then
			return nil
		end
	end
	return nil
end

return HitCast
