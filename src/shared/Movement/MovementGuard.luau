--!strict
-- The server's check on how far a player may move (AUDIT_2026-12-22, B-07:
-- teleports were accepted). Clients simulate their own characters, so the
-- server keeps a budget of distance instead of judging single frames: it fills
-- at a little over the fastest legal speed and holds enough for a lag spike to
-- arrive all at once. Overspending sends the player back to where they were.
-- Falling costs nothing. Pure; MovementService feeds it and acts on it.

local MovementGuard = {}

export type State = {
	read position: Vector3, -- the last place that was accepted
	read at: number,
	read flat: number, -- studs still allowed along the ground
	read climb: number, -- studs still allowed upwards
}

export type Limits = {
	read flatSpeed: number,
	read flatBurst: number,
	read climbSpeed: number,
	read climbBurst: number,
}

-- Tactical sprint is 26 studs/s and a slide starts at 30, times at most about
-- 1.1 for light guns. The burst covers a freeze of a second and a half at a sprint.
MovementGuard.LIMITS = table.freeze({
	flatSpeed = 34,
	flatBurst = 40,
	climbSpeed = 22,
	climbBurst = 12,
}) :: Limits

function MovementGuard.new(position: Vector3, at: number, limits: Limits?): State
	local use = limits or MovementGuard.LIMITS
	return table.freeze({ position = position, at = at, flat = use.flatBurst, climb = use.climbBurst })
end

-- Returns the new state and whether the move is allowed. After a refused move
-- the state keeps the old position: put the player back there.
function MovementGuard.step(state: State, position: Vector3, at: number, limits: Limits?): (State, boolean)
	local use = limits or MovementGuard.LIMITS
	local dt = math.max(0, at - state.at)
	local flat = math.min(use.flatBurst, state.flat + use.flatSpeed * dt)
	local climb = math.min(use.climbBurst, state.climb + use.climbSpeed * dt)
	local moved = position - state.position
	local across = math.sqrt(moved.X * moved.X + moved.Z * moved.Z)
	local up = math.max(0, moved.Y)
	-- "not <=" rather than ">", so a NaN position is refused too.
	if not (across <= flat and up <= climb) then
		return table.freeze({ position = state.position, at = at, flat = flat, climb = climb }), false
	end
	return table.freeze({ position = position, at = at, flat = flat - across, climb = climb - up }), true
end

return MovementGuard
