--!strict
-- How two feet walk, run and stand. A foot on the ground is locked to one spot
-- in the world until it is lifted, so it cannot slide, whatever the speed. The
-- stride is driven by the distance the body has really covered, not by a clock.
-- Pure: positions in, positions out. Locomotion turns the result into joints.

local Gait = {}

export type Stride = {
	length: number, -- studs covered by one full cycle (both feet)
	duty: number, -- share of the cycle a foot spends on the ground
	sweep: number, -- studs the body passes over a planted foot
	lift: number, -- how high the ankle swings
	run: number, -- 0 walking → 1 running
}
export type Foot = {
	planted: boolean,
	position: Vector3, -- of the sole, in the world
	yaw: number, -- which way the toes point
	pitch: number, -- toes down when positive
	from: Vector3, -- where the swing began
	fromYaw: number,
	progress: number, -- of the swing, 0 → 1
	side: number, -- -1 left, 1 right
	offset: number, -- of the cycle, 0 or 0.5
}
export type Feet = { phase: number, moving: boolean, feet: { Foot } }
export type Body = {
	hips: Vector3, -- on the ground, straight below the hips
	forward: number, -- the yaw the hips face
	velocity: Vector3, -- along the ground
	travelled: number, -- studs since the last step
}
-- The ground under a point (or the point itself where there is none).
export type Ground = (point: Vector3) -> Vector3

Gait.MOVING_SPEED = 1.2 -- studs per second; slower counts as standing
local SWEEP = 1.8
local LONGEST_STRIDE = 11
local FRONT_SHARE = 0.38 -- of the sweep that is ahead of the hips at touchdown
local STANCE_WIDTH = 0.52 -- from the middle, standing
local RUN_WIDTH = 0.3
local STEP_SECONDS = 0.24 -- one step to straighten up when standing
local REST_DISTANCE = 0.38 -- a standing foot further than this from its place moves
local REST_TURN = math.rad(38)
local OVERREACH = 1.55 -- a planted foot this far from the hips has to lift
local HEEL_PITCH = math.rad(48) -- how far the heel comes up before the foot leaves
local KICK_PITCH = math.rad(72)
local LANDING_PITCH = math.rad(-14)

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function directionOf(yaw: number): (Vector3, Vector3)
	-- Matches CFrame.Angles(0, yaw, 0): forward is -z.
	local forward = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	return forward, Vector3.new(-forward.Z, 0, forward.X)
end

function Gait.turnBetween(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

function Gait.stride(speed: number): Stride
	local length = math.clamp(2.2 + 0.36 * speed, 2.6, LONGEST_STRIDE)
	local run = math.clamp((speed - 8) / 7, 0, 1)
	return {
		length = length,
		duty = math.min(SWEEP / length, 0.6),
		sweep = math.min(SWEEP, length * 0.6),
		lift = 0.22 + 0.62 * run + 0.012 * math.max(speed - 15, 0),
		run = run,
	}
end

-- Which way the hips turn when moving `angle` radians off the way the soldier
-- faces: into the movement, or away from it when backing up.
function Gait.hipTurn(angle: number, wasBackwards: boolean): (number, boolean)
	local limit = if wasBackwards then math.rad(85) else math.rad(105)
	local backwards = math.abs(angle) > limit
	local turn = if backwards then Gait.turnBetween(math.pi, angle) else angle
	return math.clamp(turn, -math.rad(50), math.rad(50)), backwards
end

function Gait.new(hips: Vector3, yaw: number): Feet
	local _, right = directionOf(yaw)
	local feet: { Foot } = {}
	for index, side in { -1, 1 } do
		local at = hips + right * side * STANCE_WIDTH
		table.insert(feet, {
			planted = true,
			position = at,
			yaw = yaw,
			pitch = 0,
			from = at,
			fromYaw = yaw,
			progress = 0,
			side = side,
			offset = (index - 1) * 0.5,
		})
	end
	return { phase = 0, moving = false, feet = feet }
end

-- Puts both feet straight under the body, flat on the ground (landing, sliding).
function Gait.place(state: Feet, hips: Vector3, yaw: number)
	local _, right = directionOf(yaw)
	for _, foot in state.feet do
		foot.planted = true
		foot.position = hips + right * foot.side * RUN_WIDTH
		foot.yaw = yaw
		foot.pitch = 0
	end
end

local function liftOff(foot: Foot)
	foot.planted = false
	foot.from = foot.position
	foot.fromYaw = foot.yaw
	foot.progress = 0
end

-- Moves a swinging foot towards `target`; lands it when the swing is over.
local function swing(foot: Foot, target: Vector3, yaw: number, stride: Stride, standing: boolean)
	local t = foot.progress
	if t >= 1 then
		foot.planted = true
		foot.position = target
		foot.yaw = yaw
		foot.pitch = 0
		return
	end
	local eased = t * t * (3 - 2 * t)
	local lift = if standing then 0.22 else stride.lift
	-- Runners pull the heel up early in the swing; walkers barely do.
	local arc = math.sin(math.pi * t ^ (1 - 0.35 * stride.run))
	foot.position = foot.from:Lerp(target, eased) + Vector3.new(0, lift * arc, 0)
	foot.yaw = foot.fromYaw + Gait.turnBetween(foot.fromYaw, yaw) * eased
	if standing then
		foot.pitch = 0.25 * math.sin(math.pi * t)
		return
	end
	local kick = HEEL_PITCH + (KICK_PITCH - HEEL_PITCH) * stride.run
	local early, late = math.max(1 - t / 0.75, 0), math.max((t - 0.6) / 0.4, 0)
	foot.pitch = kick * early * math.min(1, 0.7 + t * 2) + LANDING_PITCH * late
end

local function walk(state: Feet, body: Body, stride: Stride, ground: Ground)
	local direction = flat(body.velocity).Unit
	local _, right = directionOf(body.forward)
	local advance = body.travelled / stride.length
	state.phase = (state.phase + advance) % 1
	local width = STANCE_WIDTH + (RUN_WIDTH - STANCE_WIDTH) * math.max(stride.run, 0.4)
	for _, foot in state.feet do
		local cycle = (state.phase + foot.offset) % 1
		local onGround = cycle < stride.duty
		if foot.planted then
			local reach = flat(foot.position - body.hips).Magnitude
			if not onGround or reach > OVERREACH then
				liftOff(foot)
			else
				local late = math.clamp((cycle / stride.duty - 0.45) / 0.55, 0, 1)
				foot.pitch = HEEL_PITCH * late * late
			end
		end
		if not foot.planted then
			local remaining = if onGround then 0 else 1 - cycle
			foot.progress = if onGround
				then math.min(1, foot.progress + 0.25) -- started out of step: catch up
				else math.min(1, foot.progress + (1 - foot.progress) * advance / (remaining + advance))
			local landing = body.hips
				+ direction * (remaining * stride.length + stride.sweep * FRONT_SHARE)
				+ right * foot.side * width
			swing(foot, ground(landing), body.forward, stride, false)
		end
	end
end

local function stand(state: Feet, body: Body, stride: Stride, dt: number, ground: Ground)
	local _, right = directionOf(body.forward)
	local swinging = false
	for _, foot in state.feet do
		swinging = swinging or not foot.planted
	end
	for _, foot in state.feet do
		local place = body.hips + right * foot.side * STANCE_WIDTH
		local toes = body.forward - foot.side * math.rad(10) -- toes a little outwards
		if foot.planted then
			foot.pitch *= math.exp(-14 * dt)
			local away = flat(foot.position - place).Magnitude
			local turned = math.abs(Gait.turnBetween(foot.yaw, toes))
			if not swinging and (away > REST_DISTANCE or turned > REST_TURN) then
				swinging = true
				liftOff(foot)
			end
		end
		if not foot.planted then
			foot.progress = math.min(1, foot.progress + dt / STEP_SECONDS)
			swing(foot, ground(place), toes, stride, true)
		end
	end
end

-- Advances both feet by one frame. Changes `state` in place: this runs for
-- every soldier every frame.
function Gait.step(state: Feet, body: Body, dt: number, ground: Ground): Stride
	local speed = flat(body.velocity).Magnitude
	local stride = Gait.stride(speed)
	local moving = speed > Gait.MOVING_SPEED
	if moving and not state.moving then
		-- Set off with the foot that is furthest behind.
		local direction = flat(body.velocity).Unit
		local left = (state.feet[1].position - body.hips):Dot(direction)
		local rightFoot = (state.feet[2].position - body.hips):Dot(direction)
		state.phase = (stride.duty - (if left <= rightFoot then 0 else 0.5)) % 1
	end
	state.moving = moving
	if moving then
		walk(state, body, stride, ground)
	else
		stand(state, body, stride, dt, ground)
	end
	return stride
end

-- How far the hips drop (studs) at this point of the cycle: walkers rise over
-- the planted leg, runners sink on it and rise in the air between steps.
function Gait.hipDrop(state: Feet, stride: Stride): number
	if not state.moving then
		return 0.05
	end
	local size = -0.035 + 0.105 * stride.run
	local wave = math.cos(4 * math.pi * (state.phase - stride.duty / 2))
	return 0.1 + 0.07 * stride.run + size * wave
end

return Gait
