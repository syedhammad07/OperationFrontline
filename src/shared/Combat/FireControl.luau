--!strict
-- Fire control for one weapon: fire rate, fire modes, magazine, reserve and
-- reloads (GDD, Weapon framework > Mechanics). Pure: every function takes the
-- current time and returns a new state. The client runs it to predict, and the
-- server runs it to track the ammo it trusts.

local WeaponConfig = require("../Weapons/WeaponConfig")

local FireControl = {}

export type ReloadKind = "Tactical" | "Empty" | "PerRound"
export type Reload = { read kind: ReloadKind, read endsAt: number }

export type State = {
	read magazine: number,
	read reserve: number,
	read mode: WeaponConfig.FireMode,
	read nextShotAt: number,
	read burstLeft: number,
	read reload: Reload?,
	read queuedUntil: number?, -- a click made just before the gun was ready still counts until then
}

export type Trigger = { read pressed: boolean, read held: boolean }

-- Fired: a round left the barrel. Empty: trigger pulled on an empty magazine.
-- Blocked: too soon, or reloading. Idle: the trigger did not ask to fire.
export type FireResult = "Fired" | "Empty" | "Blocked" | "Idle"

local TIME_EPSILON = 1e-9
-- A click this close to the next shot is remembered and fires when the gun is
-- ready. It feels better, and it means a player clicking fast reaches the same
-- rate as a cheat that holds the trigger of a single-shot gun (KI-024).
local CLICK_BUFFER_SECONDS = 0.2
local LONG_RUN_TOLERANCE = 1.02
local QUEUE_GRACE_SECONDS = 0.1 -- a slow frame may come this late
local CLEAR = table.freeze({}) -- marks a field to remove in copy()

local function copy(state: State, changes: { [string]: any }): State
	local nextState: any = table.clone(state)
	for key, value in changes do
		nextState[key] = if value == CLEAR then nil else value
	end
	return nextState
end

local function shotInterval(config: WeaponConfig.Config): number
	return 60 / config.fireRateRpm
end

-- The most shots per second the weapon can keep up, in its fastest mode. A
-- burst weapon pauses after every burst, so its long-run rate is lower than
-- its rate inside a burst; the server's fire budget uses this (KI-014).
function FireControl.sustainedShotsPerSecond(config: WeaponConfig.Config): number
	local interval = shotInterval(config)
	local best = 0
	for _, mode in config.fireModes do
		local rate = 1 / interval
		if mode == "Burst" then
			local count = config.burstCount or 1
			rate = count / (count * interval + (config.burstCooldownSeconds or 0))
		end
		best = math.max(best, rate)
	end
	return best
end

-- A second, long-run limit: nobody keeps up more than the weapon's own rate.
-- `hitchSeconds` of shots may arrive bunched together after a network stall.
function FireControl.longRunBudget(config: WeaponConfig.Config, hitchSeconds: number): FireBudget
	local rate = FireControl.sustainedShotsPerSecond(config)
	local burst = if table.find(config.fireModes :: { string }, "Burst") then config.burstCount or 1 else 1
	return { capacity = burst + 2 + rate * hitchSeconds, refillPerSecond = rate * LONG_RUN_TOLERANCE }
end

export type FireBudget = { capacity: number, refillPerSecond: number }

-- The server's token bucket for one weapon: refills at the sustained rate plus
-- `tolerance`, and holds `slack` bunched shots on top of one whole burst, so a
-- lag spike that squeezes two bursts together is not refused.
function FireControl.serverBudget(config: WeaponConfig.Config, tolerance: number, slack: number): FireBudget
	local burst = if table.find(config.fireModes :: { string }, "Burst") then config.burstCount or 1 else 1
	return {
		capacity = burst - 1 + slack,
		refillPerSecond = FireControl.sustainedShotsPerSecond(config) * tolerance,
	}
end

function FireControl.new(config: WeaponConfig.Config): State
	return {
		magazine = config.magazineSize,
		reserve = config.reserveAmmo,
		mode = config.fireModes[1],
		nextShotAt = -math.huge,
		burstLeft = 0,
		reload = nil,
	}
end

-- Rounds a completed reload would leave in the weapon. A tactical reload keeps
-- one round chambered (magazine + 1); shell-by-shell reloads, revolvers and
-- open-bolt belt guns have no chamber bonus.
function FireControl.reloadTarget(state: State, config: WeaponConfig.Config): number
	if config.reloadPerRoundSeconds == nil and not config.noChamberedRound and state.magazine > 0 then
		return config.magazineSize + 1
	end
	return config.magazineSize
end

function FireControl.isReloading(state: State): boolean
	return state.reload ~= nil
end

function FireControl.startReload(state: State, config: WeaponConfig.Config, now: number): State
	if state.reload or state.reserve <= 0 or state.magazine >= FireControl.reloadTarget(state, config) then
		return state
	end
	local perRound = config.reloadPerRoundSeconds
	local reload: Reload
	if perRound then
		reload = { kind = "PerRound", endsAt = now + perRound }
	elseif state.magazine > 0 then
		reload = { kind = "Tactical", endsAt = now + config.reloadTacticalSeconds }
	else
		reload = { kind = "Empty", endsAt = now + config.reloadEmptySeconds }
	end
	return copy(state, { reload = reload, burstLeft = 0, queuedUntil = CLEAR })
end

function FireControl.cancelReload(state: State): State
	if not state.reload then
		return state
	end
	return copy(state, { reload = CLEAR })
end

local function finishPerRound(state: State, config: WeaponConfig.Config, reload: Reload, now: number): State
	local perRound = config.reloadPerRoundSeconds :: number
	local magazine, reserve, endsAt = state.magazine, state.reserve, reload.endsAt
	-- Loop so a long frame still loads every shell that was due.
	while endsAt <= now + TIME_EPSILON and magazine < config.magazineSize and reserve > 0 do
		magazine += 1
		reserve -= 1
		endsAt += perRound
	end
	local done = magazine >= config.magazineSize or reserve <= 0
	return copy(state, {
		magazine = magazine,
		reserve = reserve,
		reload = if done then CLEAR else { kind = reload.kind, endsAt = endsAt },
	})
end

-- Completes a reload whose time has come. Call every frame (tryFire does too).
function FireControl.update(state: State, config: WeaponConfig.Config, now: number): State
	local reload = state.reload
	if not reload or now + TIME_EPSILON < reload.endsAt then
		return state
	end
	if reload.kind == "PerRound" then
		return finishPerRound(state, config, reload, now)
	end
	local target = FireControl.reloadTarget(state, config)
	local loaded = math.min(target - state.magazine, state.reserve)
	return copy(
		state,
		{ magazine = state.magazine + loaded, reserve = state.reserve - loaded, reload = CLEAR }
	)
end

-- One spare magazine, never more than the weapon starts with.
function FireControl.resupply(state: State, config: WeaponConfig.Config): State
	return copy(state, { reserve = math.min(config.reserveAmmo, state.reserve + config.magazineSize) })
end

function FireControl.cycleMode(state: State, config: WeaponConfig.Config): State
	local modes = config.fireModes
	local index = table.find(modes, state.mode) or 0
	local nextMode = modes[index % #modes + 1]
	if nextMode == state.mode then
		return state
	end
	return copy(state, { mode = nextMode, burstLeft = 0, queuedUntil = CLEAR })
end

local function wantsToFire(state: State, trigger: Trigger, now: number): boolean
	if state.burstLeft > 0 then
		return true -- a burst always finishes once started
	end
	if state.mode == "Auto" then
		return trigger.held
	end
	local queuedUntil = state.queuedUntil
	return trigger.pressed or (queuedUntil ~= nil and now <= queuedUntil)
end

-- Remembers a click that came slightly too early (never for full auto).
local function queueClick(state: State, now: number, trigger: Trigger): State
	local early = state.nextShotAt - now
	if not trigger.pressed or state.mode == "Auto" or state.burstLeft > 0 or early > CLICK_BUFFER_SECONDS then
		return state
	end
	return copy(state, { queuedUntil = state.nextShotAt + QUEUE_GRACE_SECONDS })
end

-- Next shot time. Lateness of up to one interval carries over, so the average
-- rate is exact at any frame rate.
local function scheduleAfter(state: State, config: WeaponConfig.Config, now: number): number
	local interval = shotInterval(config)
	local base = if now - state.nextShotAt < interval then state.nextShotAt else now
	return base + interval
end

local function fireOnce(state: State, config: WeaponConfig.Config, now: number): State
	local nextShotAt = scheduleAfter(state, config, now)
	local burstLeft = 0
	if state.mode == "Burst" then
		local burstCount = config.burstCount or 1
		burstLeft = if state.burstLeft > 0 then state.burstLeft - 1 else burstCount - 1
		if burstLeft == 0 then
			nextShotAt += config.burstCooldownSeconds or 0
		end
	end
	local magazine = state.magazine - 1
	if magazine == 0 then
		burstLeft = 0
	end
	return copy(state, {
		magazine = magazine,
		nextShotAt = nextShotAt,
		burstLeft = burstLeft,
		queuedUntil = CLEAR,
	})
end

function FireControl.tryFire(
	state: State,
	config: WeaponConfig.Config,
	now: number,
	trigger: Trigger
): (State, FireResult)
	state = FireControl.update(state, config, now)
	if not wantsToFire(state, trigger, now) then
		return state, "Idle"
	end
	local reload = state.reload
	if reload then
		-- Only a shell-by-shell reload can be interrupted by firing.
		if reload.kind ~= "PerRound" or state.magazine == 0 or not trigger.pressed then
			return state, "Blocked"
		end
		state = FireControl.cancelReload(state)
	end
	if state.magazine <= 0 then
		return copy(state, { burstLeft = 0, queuedUntil = CLEAR }), "Empty"
	end
	if now + TIME_EPSILON < state.nextShotAt then
		return queueClick(state, now, trigger), "Blocked"
	end
	return fireOnce(state, config, now), "Fired"
end

-- Server side: one reported shot. Rate is checked separately (token bucket);
-- this checks the ammo the server tracks. `tolerance` lets a shot arrive
-- slightly before the server's own reload timer ends, to absorb latency jitter.
function FireControl.serverConsume(
	state: State,
	config: WeaponConfig.Config,
	now: number,
	tolerance: number
): (State, boolean, string?)
	state = FireControl.update(state, config, now + tolerance)
	if state.reload then
		if state.reload.kind ~= "PerRound" or state.magazine == 0 then
			return state, false, "reloading"
		end
		state = FireControl.cancelReload(state)
	end
	if state.magazine <= 0 then
		return state, false, "empty"
	end
	return copy(state, { magazine = state.magazine - 1 }), true, nil
end

return FireControl
