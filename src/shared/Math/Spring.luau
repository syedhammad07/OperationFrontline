--!strict
-- Damped spring on one number, solved exactly rather than integrated, so the
-- motion is identical at any frame rate and stable through frame hitches.
-- Used for camera bob, weapon sway, slide roll and landing dip.

local Spring = {}

export type Params = {
	frequency: number, -- natural frequency in Hz (higher = snappier)
	damping: number, -- 1 = no overshoot, below 1 = bouncy, above 1 = sluggish
}

export type State = {
	position: number,
	velocity: number,
}

local CRITICAL_TOLERANCE = 1e-4

function Spring.rest(position: number): State
	return { position = position, velocity = 0 }
end

function Spring.impulse(state: State, velocity: number): State
	return { position = state.position, velocity = state.velocity + velocity }
end

local function underDamped(x0: number, v0: number, omega: number, zeta: number, t: number): (number, number)
	local a = zeta * omega
	local b = omega * math.sqrt(1 - zeta * zeta)
	local decay = math.exp(-a * t)
	local cosBT, sinBT = math.cos(b * t), math.sin(b * t)
	local x = decay * (x0 * cosBT + (v0 + a * x0) / b * sinBT)
	local v = decay * (v0 * cosBT - (a * v0 + omega * omega * x0) / b * sinBT)
	return x, v
end

local function criticallyDamped(x0: number, v0: number, omega: number, t: number): (number, number)
	local decay = math.exp(-omega * t)
	local c = v0 + omega * x0
	return (x0 + c * t) * decay, (v0 - omega * c * t) * decay
end

local function overDamped(x0: number, v0: number, omega: number, zeta: number, t: number): (number, number)
	local root = math.sqrt(zeta * zeta - 1)
	local r1 = -omega * (zeta - root)
	local r2 = -omega * (zeta + root)
	local c2 = (v0 - r1 * x0) / (r2 - r1)
	local c1 = x0 - c2
	local e1, e2 = math.exp(r1 * t), math.exp(r2 * t)
	return c1 * e1 + c2 * e2, c1 * r1 * e1 + c2 * r2 * e2
end

-- Advances the spring towards `target` by `dt` seconds.
function Spring.step(state: State, target: number, params: Params, dt: number): State
	local omega = 2 * math.pi * params.frequency
	local zeta = params.damping
	local x0 = state.position - target
	local x, v
	if math.abs(zeta - 1) < CRITICAL_TOLERANCE then
		x, v = criticallyDamped(x0, state.velocity, omega, dt)
	elseif zeta < 1 then
		x, v = underDamped(x0, state.velocity, omega, zeta, dt)
	else
		x, v = overDamped(x0, state.velocity, omega, zeta, dt)
	end
	return { position = target + x, velocity = v }
end

return Spring
