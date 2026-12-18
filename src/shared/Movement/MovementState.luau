--!strict
-- Pure movement state machine: walk, crouch, sprint, tactical sprint, slide,
-- jump and landing, following the GDD movement table. It never touches Roblox;
-- the client MovementController feeds it input and applies its output to the
-- Humanoid. Each step returns a new state table and never mutates the old one.
-- All timing uses accumulated simulated time, so results do not depend on frame rate.

local MovementConfig = require("./MovementConfig")

local MovementState = {}

type Config = MovementConfig.Config

export type Stance = "Walk" | "Crouch" | "Sprint" | "TacticalSprint" | "Slide" | "Air"

export type Input = {
	moveMagnitude: number, -- 0..1, length of the move vector
	sprintHeld: boolean,
	sprintPressed: boolean, -- true only on the frame sprint goes down
	crouchActive: boolean, -- after hold/toggle is applied by the input layer
	crouchPressed: boolean, -- true only on the frame crouch goes down
	jumpPressed: boolean,
	grounded: boolean,
	aiming: boolean,
}

export type WeaponHandling = {
	moveSpeedMultiplier: number,
	adsMoveSpeed: number,
	sprintToFireSeconds: number,
}

export type State = {
	stance: Stance,
	time: number,
	speed: number,
	tacticalCharge: number, -- 0..1
	slideElapsed: number,
	slideCooldownUntil: number,
	lastJumpAt: number,
	landingSlowUntil: number,
	sprintEndedAt: number,
	sprintEndedTactical: boolean,
	tacticalThisSprint: boolean, -- tactical at any point since this sprint began
	airTime: number, -- seconds the input has read 'not grounded'
	lastSprintReleaseAt: number,
	sprintWasHeld: boolean,
	wasGrounded: boolean,
}

export type Output = {
	stance: Stance,
	speed: number, -- apply to Humanoid.WalkSpeed
	wantsJump: boolean,
	landed: boolean,
}

local NEVER = -math.huge

function MovementState.new(): State
	return {
		stance = "Walk",
		time = 0,
		speed = 0,
		tacticalCharge = 1,
		slideElapsed = 0,
		slideCooldownUntil = NEVER,
		lastJumpAt = NEVER,
		landingSlowUntil = NEVER,
		sprintEndedAt = NEVER,
		sprintEndedTactical = false,
		tacticalThisSprint = false,
		airTime = 0,
		lastSprintReleaseAt = NEVER,
		sprintWasHeld = false,
		wasGrounded = true,
	}
end

local function isSprinting(stance: Stance): boolean
	return stance == "Sprint" or stance == "TacticalSprint"
end

local function canSprint(input: Input, config: Config): boolean
	return input.sprintHeld
		and input.grounded
		and not input.aiming
		and not input.crouchActive
		and input.moveMagnitude >= config.sprintMinInput
end

-- Decides the next stance from the previous state and this frame's input.
local function nextStance(prev: State, input: Input, config: Config, now: number): Stance
	if not input.grounded then
		return "Air"
	end
	if prev.stance == "Slide" and prev.slideElapsed < config.slideDuration then
		return "Slide"
	end
	local startsSlide = isSprinting(prev.stance) and input.crouchPressed and now >= prev.slideCooldownUntil
	if startsSlide then
		return "Slide"
	end
	if input.crouchActive then
		return "Crouch"
	end
	if not canSprint(input, config) then
		return "Walk"
	end
	if prev.stance == "TacticalSprint" and prev.tacticalCharge > 0 then
		return "TacticalSprint"
	end
	local doubleTapped = input.sprintPressed and now - prev.lastSprintReleaseAt <= config.doubleTapWindow
	if doubleTapped and prev.tacticalCharge >= 1 then
		return "TacticalSprint"
	end
	return "Sprint"
end

local function baseSpeed(stance: Stance, input: Input, weapon: WeaponHandling, config: Config): number
	if input.moveMagnitude <= 0.01 then
		return 0
	end
	local weight = weapon.moveSpeedMultiplier
	if stance == "TacticalSprint" then
		return config.tacticalSprintSpeed * weight
	elseif stance == "Sprint" then
		return config.sprintSpeed * weight
	elseif stance == "Crouch" then
		local crouch = config.crouchSpeed * weight
		return if input.aiming then math.min(crouch, weapon.adsMoveSpeed) else crouch
	end
	return if input.aiming then weapon.adsMoveSpeed else config.walkSpeed * weight
end

-- Exponential approach: reaches 95% of the gap in speedBlendSeconds at any frame rate.
local function blend(current: number, target: number, dt: number, config: Config): number
	local tau = config.speedBlendSeconds / 3
	return target + (current - target) * math.exp(-dt / tau)
end

local function nextSpeed(
	prev: State,
	stance: Stance,
	slideElapsed: number,
	input: Input,
	weapon: WeaponHandling,
	config: Config,
	now: number,
	dt: number
): number
	if stance == "Slide" then
		local t = math.clamp(slideElapsed / config.slideDuration, 0, 1)
		return config.slideStartSpeed + (config.slideEndSpeed - config.slideStartSpeed) * t
	end
	if stance == "Air" then
		return prev.speed -- keep take-off momentum; no air acceleration
	end
	local target = baseSpeed(stance, input, weapon, config)
	if now < prev.landingSlowUntil then
		target *= config.landingSlowMultiplier
	end
	return blend(prev.speed, target, dt, config)
end

function MovementState.step(
	prev: State,
	input: Input,
	weapon: WeaponHandling,
	config: Config,
	dt: number
): (State, Output)
	local now = prev.time + dt
	-- Grace window: a short "not grounded" reading counts as grounded, unless
	-- the player has just jumped.
	local airTime = if input.grounded then 0 else prev.airTime + dt
	local jumpedRecently = now - prev.lastJumpAt < config.jumpCooldown
	local graceGrounded = not input.grounded and airTime < config.groundGraceSeconds and not jumpedRecently
	if graceGrounded then
		local adjusted = table.clone(input)
		adjusted.grounded = true
		input = adjusted
	end
	local stance = nextStance(prev, input, config, now)

	local slideElapsed = if stance == "Slide" and prev.stance == "Slide" then prev.slideElapsed + dt else 0
	local slideCooldownUntil = prev.slideCooldownUntil
	if prev.stance == "Slide" and stance ~= "Slide" then
		slideCooldownUntil = now + config.slideCooldown
	end

	local landed = input.grounded and not prev.wasGrounded
	local landingSlowUntil = if landed then now + config.landingSlowDuration else prev.landingSlowUntil

	local wantsJump = input.jumpPressed
		and input.grounded
		and not graceGrounded
		and now - prev.lastJumpAt >= config.jumpCooldown

	local tacticalCharge = if stance == "TacticalSprint"
		then math.max(0, prev.tacticalCharge - dt / config.tacticalSprintDuration)
		else math.min(1, prev.tacticalCharge + dt / config.tacticalSprintRecharge)

	local sprintEnded = isSprinting(prev.stance) and not isSprinting(stance)
	local tacticalThisSprint = isSprinting(stance)
		and (stance == "TacticalSprint" or (isSprinting(prev.stance) and prev.tacticalThisSprint))

	local nextState: State = {
		stance = stance,
		time = now,
		speed = nextSpeed(prev, stance, slideElapsed, input, weapon, config, now, dt),
		tacticalCharge = tacticalCharge,
		slideElapsed = slideElapsed,
		slideCooldownUntil = slideCooldownUntil,
		lastJumpAt = if wantsJump then now else prev.lastJumpAt,
		landingSlowUntil = landingSlowUntil,
		sprintEndedAt = if sprintEnded then now else prev.sprintEndedAt,
		sprintEndedTactical = if sprintEnded then prev.tacticalThisSprint else prev.sprintEndedTactical,
		tacticalThisSprint = tacticalThisSprint,
		airTime = airTime,
		lastSprintReleaseAt = if prev.sprintWasHeld and not input.sprintHeld
			then now
			else prev.lastSprintReleaseAt,
		sprintWasHeld = input.sprintHeld,
		wasGrounded = input.grounded,
	}

	return nextState,
		{
			stance = stance,
			speed = nextState.speed,
			wantsJump = wantsJump,
			landed = landed,
		}
end

-- Whether the weapon may fire this frame, given movement. M2's weapon code
-- asks this; the server repeats the same check with its own state in M3.
function MovementState.canFire(state: State, weapon: WeaponHandling, config: Config): boolean
	if isSprinting(state.stance) then
		return false
	end
	if state.stance == "Slide" then
		return state.slideElapsed >= config.slideDuration - config.slideFireWindow
	end
	local delay = weapon.sprintToFireSeconds
	if state.sprintEndedTactical then
		delay *= config.tacticalSprintToFireMultiplier
	end
	return state.time - state.sprintEndedAt >= delay
end

return MovementState
