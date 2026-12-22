--!strict
-- Fire control: fire rate, fire modes, ammunition and reloads (GDD, Weapon
-- framework > Mechanics). The same rules run on the client (prediction) and on
-- the server (ammo it tracks), so they are tested once here.

local FireControl = require("../src/shared/Combat/FireControl")
local RateLimiter = require("../src/shared/Net/RateLimiter")
local Registry = require("../src/shared/Weapons/Registry")
local WeaponConfig = require("../src/shared/Weapons/WeaponConfig")
local T = require("./lib/TestKit")

local WARDEN = Registry.get("WardenM5") :: WeaponConfig.Config
local P9 = Registry.get("P9Service") :: WeaponConfig.Config

local HELD = { pressed = false, held = true }
local PRESS = { pressed = true, held = true }
local NONE = { pressed = false, held = false }

local function with(base: WeaponConfig.Config, changes: { [string]: any }): WeaponConfig.Config
	local copy: any = table.clone(base)
	for key, value in changes do
		copy[key] = value
	end
	return copy
end

-- Holds the trigger from t=0 for `seconds`, stepping at `fps`; returns shots fired.
local function holdFor(config: WeaponConfig.Config, seconds: number, fps: number): (number, FireControl.State)
	local state = FireControl.new(config)
	local shots = 0
	local frames = math.floor(seconds * fps + 0.5)
	for frame = 0, frames - 1 do
		local result
		state, result = FireControl.tryFire(state, config, frame / fps, if frame == 0 then PRESS else HELD)
		if result == "Fired" then
			shots += 1
		end
	end
	return shots, state
end

T.describe("FireControl fire rate", function()
	T.it("full auto fires at the weapon's rate (750 rpm = 12.5 per second)", function()
		local shots = holdFor(WARDEN, 2, 60)
		T.equal(shots, 25)
	end)

	T.it("keeps the same average rate at 30 fps and 144 fps", function()
		T.equal((holdFor(WARDEN, 2, 30)), 25)
		T.equal((holdFor(WARDEN, 2, 144)), 25)
	end)

	T.it("semi-auto fires once per trigger press, however long it is held", function()
		local shots = holdFor(P9, 1, 60)
		T.equal(shots, 1)
	end)

	T.it("semi-auto presses faster than the rate cap wait for it (450 rpm cap)", function()
		local state = FireControl.new(P9)
		local result
		state, result = FireControl.tryFire(state, P9, 0, PRESS)
		T.equal(result, "Fired")
		state, result = FireControl.tryFire(state, P9, 0.1, PRESS) -- cap interval is 0.133 s
		T.equal(result, "Blocked")
		state, result = FireControl.tryFire(state, P9, 0.13, HELD)
		T.equal(result, "Blocked")
		state, result = FireControl.tryFire(state, P9, 0.16, HELD) -- the early click counts
		T.equal(result, "Fired")
		state, result = FireControl.tryFire(state, P9, 0.5, HELD) -- but only once
		T.equal(result, "Idle")
	end)

	T.it("a click far too early, or left waiting too long, is forgotten", function()
		local slow = with(P9, { fireRateRpm = 60 })
		local state = FireControl.tryFire(FireControl.new(slow), slow, 0, PRESS)
		local early, result = FireControl.tryFire(state, slow, 0.3, PRESS)
		T.equal(result, "Blocked")
		early, result = FireControl.tryFire(early, slow, 1.01, HELD)
		T.equal(result, "Idle")
		local late = FireControl.tryFire(state, slow, 0.9, PRESS)
		late, result = FireControl.tryFire(late, slow, 1.5, HELD)
		T.equal(result, "Idle")
	end)

	T.it("does nothing while the trigger is up", function()
		local _, result = FireControl.tryFire(FireControl.new(WARDEN), WARDEN, 0, NONE)
		T.equal(result, "Idle")
	end)
end)

T.describe("FireControl fire modes", function()
	T.it("cycles through the weapon's modes in order (V on PC)", function()
		local state = FireControl.new(WARDEN)
		T.equal(state.mode, "Auto")
		state = FireControl.cycleMode(state, WARDEN)
		T.equal(state.mode, "Semi")
		state = FireControl.cycleMode(state, WARDEN)
		T.equal(state.mode, "Auto")
	end)

	T.it("a single-mode weapon stays in its mode", function()
		T.equal(FireControl.cycleMode(FireControl.new(P9), P9).mode, "Semi")
	end)

	T.it("burst fires exactly burstCount rounds per press, then pauses", function()
		local burst = with(WARDEN, {
			fireModes = { "Burst" },
			fireRateRpm = 900,
			burstCount = 3,
			burstCooldownSeconds = 0.25,
		})
		local shots = holdFor(burst, 1, 120) -- one press, held for a second
		T.equal(shots, 3)
	end)

	T.it("a burst finishes even if the trigger is released", function()
		local burst = with(WARDEN, { fireModes = { "Burst" }, burstCount = 3, burstCooldownSeconds = 0.2 })
		local state = FireControl.new(burst)
		local shots = 0
		for frame = 0, 59 do
			local result
			state, result = FireControl.tryFire(state, burst, frame / 60, if frame == 0 then PRESS else NONE)
			if result == "Fired" then
				shots += 1
			end
		end
		T.equal(shots, 3)
	end)
end)

T.describe("FireControl ammunition", function()
	T.it("spawns with a full magazine and the weapon's reserve", function()
		local state = FireControl.new(WARDEN)
		T.equal(state.magazine, 30)
		T.equal(state.reserve, 120)
	end)

	T.it("each shot uses one round; an empty magazine reports Empty", function()
		local shots, state = holdFor(WARDEN, 5, 60)
		T.equal(shots, 30)
		T.equal(state.magazine, 0)
		local _, result = FireControl.tryFire(state, WARDEN, 10, PRESS)
		T.equal(result, "Empty")
	end)
end)

T.describe("FireControl.resupply", function()
	T.it("adds a spare magazine, up to what the weapon starts with", function()
		local empty = with(FireControl.new(WARDEN) :: any, { magazine = 3, reserve = 0 }) :: any
		local once = FireControl.resupply(empty, WARDEN)
		T.equal(once.reserve, WARDEN.magazineSize)
		T.equal(once.magazine, 3)
		T.equal(FireControl.resupply(FireControl.new(WARDEN), WARDEN).reserve, WARDEN.reserveAmmo)
	end)
end)

T.describe("FireControl reloads", function()
	local function fired(config: WeaponConfig.Config, count: number): FireControl.State
		local state = FireControl.new(config)
		for index = 1, count do
			state = FireControl.tryFire(state, config, index, PRESS)
		end
		return state
	end

	T.it("tactical reload takes 2.1 s and keeps one chambered (31 rounds)", function()
		local state = FireControl.startReload(fired(WARDEN, 10), WARDEN, 100)
		T.equal(state.reload and state.reload.kind, "Tactical")
		T.equal(FireControl.update(state, WARDEN, 102.0).magazine, 20) -- not done yet
		local done = FireControl.update(state, WARDEN, 102.1)
		T.equal(done.magazine, 31)
		T.equal(done.reserve, 120 - 11)
		T.equal(done.reload, nil)
	end)

	T.it("empty reload takes 2.7 s and loads a plain magazine (30 rounds)", function()
		local state = FireControl.startReload(fired(WARDEN, 30), WARDEN, 100)
		T.equal(state.reload and state.reload.kind, "Empty")
		T.equal(FireControl.update(state, WARDEN, 102.6).magazine, 0)
		local done = FireControl.update(state, WARDEN, 102.7)
		T.equal(done.magazine, 30)
		T.equal(done.reserve, 90)
	end)

	T.it("a reload with a small reserve loads only what is left", function()
		local state: any = table.clone(fired(WARDEN, 30))
		state.reserve = 7
		local done = FireControl.update(FireControl.startReload(state, WARDEN, 0), WARDEN, 3)
		T.equal(done.magazine, 7)
		T.equal(done.reserve, 0)
	end)

	T.it("cannot reload with no reserve, or when already topped up", function()
		local state: any = table.clone(fired(WARDEN, 5))
		state.reserve = 0
		T.equal(FireControl.startReload(state, WARDEN, 0).reload, nil)
		local full: any = table.clone(FireControl.new(WARDEN))
		full.magazine = 31
		T.equal(FireControl.startReload(full, WARDEN, 0).reload, nil)
	end)

	T.it("cannot fire while reloading", function()
		local state = FireControl.startReload(fired(WARDEN, 10), WARDEN, 100)
		local _, result = FireControl.tryFire(state, WARDEN, 101, PRESS)
		T.equal(result, "Blocked")
	end)

	T.it("cancelling a reload (sprint or switch) keeps the old magazine", function()
		local state = FireControl.cancelReload(FireControl.startReload(fired(WARDEN, 10), WARDEN, 100))
		T.equal(state.reload, nil)
		T.equal(FireControl.update(state, WARDEN, 200).magazine, 20)
	end)

	T.it("shell-by-shell reload adds one round per interval and can be interrupted by firing", function()
		local pump = with(WARDEN, {
			fireModes = { "Pump" },
			magazineSize = 6,
			fireRateRpm = 70,
			reloadPerRoundSeconds = 0.5,
		})
		local state = FireControl.new(pump)
		state = FireControl.tryFire(state, pump, 0, PRESS)
		state = FireControl.tryFire(state, pump, 1, PRESS)
		state = FireControl.tryFire(state, pump, 2, PRESS) -- 3 left
		state = FireControl.startReload(state, pump, 10)
		T.equal(state.reload and state.reload.kind, "PerRound")
		T.equal(FireControl.update(state, pump, 11.0).magazine, 5) -- two shells in 1 s
		T.equal(FireControl.update(state, pump, 20).magazine, 6) -- stops when full, no +1
		local interrupted, result =
			FireControl.tryFire(FireControl.update(state, pump, 10.6), pump, 10.6, PRESS)
		T.equal(result, "Fired")
		T.equal(interrupted.reload, nil)
		T.equal(interrupted.magazine, 3)
	end)
end)

T.describe("FireControl.serverConsume", function()
	T.it("accepts a shot with ammo and removes one round", function()
		local state, ok = FireControl.serverConsume(FireControl.new(WARDEN), WARDEN, 0, 0.1)
		T.equal(ok, true)
		T.equal(state.magazine, 29)
	end)

	T.it("rejects a shot with an empty magazine", function()
		local state: any = table.clone(FireControl.new(WARDEN))
		state.magazine = 0
		local _, ok, reason = FireControl.serverConsume(state, WARDEN, 0, 0.1)
		T.equal(ok, false)
		T.equal(reason, "empty")
	end)

	T.it(
		"rejects a shot mid-reload but allows one just before the server's reload ends (latency tolerance)",
		function()
			local state: any = table.clone(FireControl.new(WARDEN))
			state.magazine = 5
			state = FireControl.startReload(state, WARDEN, 100) -- ends at 102.1
			local _, early = FireControl.serverConsume(state, WARDEN, 101, 0.1)
			T.equal(early, false)
			local after, onTime = FireControl.serverConsume(state, WARDEN, 102.05, 0.1)
			T.equal(onTime, true)
			T.equal(after.magazine, 30) -- 31 loaded, one fired
		end
	)
end)

T.describe("FireControl.sustainedShotsPerSecond (server fire-rate budget)", function()
	T.it("is the plain rate for automatic and semi-automatic weapons", function()
		T.near(FireControl.sustainedShotsPerSecond(WARDEN), 750 / 60, 1e-9)
		T.near(FireControl.sustainedShotsPerSecond(P9), 450 / 60, 1e-9)
	end)

	T.it(
		"counts the pause after each burst, so burst weapons can't fire at the in-burst rate (KI-014)",
		function()
			local ridgeback = Registry.get("RidgebackBR") :: WeaponConfig.Config
			local interval = 60 / ridgeback.fireRateRpm
			local count = ridgeback.burstCount :: number
			local cycle = count * interval + (ridgeback.burstCooldownSeconds :: number)
			T.near(FireControl.sustainedShotsPerSecond(ridgeback), count / cycle, 1e-9)
			T.equal(FireControl.sustainedShotsPerSecond(ridgeback) < ridgeback.fireRateRpm / 60, true)
		end
	)

	T.it("matches the most a player pressing every frame can fire over 10 seconds", function()
		local ridgeback = with(Registry.get("RidgebackBR") :: WeaponConfig.Config, { magazineSize = 200 })
		local state = FireControl.new(ridgeback)
		local shots = 0
		for frame = 0, 10 * 240 - 1 do
			local result
			state, result = FireControl.tryFire(state, ridgeback, frame / 240, PRESS)
			if result == "Fired" then
				shots += 1
			end
		end
		local expected = FireControl.sustainedShotsPerSecond(ridgeback) * 10
		T.equal(math.abs(shots - expected) <= ridgeback.burstCount :: number, true)
	end)
end)

T.describe("Chamber rule", function()
	T.it("a revolver reloads to 6, never 7", function()
		local mag44 = Registry.get("Mag44") :: WeaponConfig.Config
		local state = FireControl.new(mag44)
		state = table.clone(state) :: any
		state.magazine = 3
		T.equal(FireControl.reloadTarget(state, mag44), 6)
		local reloading = FireControl.startReload(state, mag44, 0)
		local done = FireControl.update(reloading, mag44, 2.7)
		T.equal(done.magazine, 6)
	end)

	T.it("the belt-fed LMG reloads to exactly 100", function()
		local hammer = Registry.get("HammerLMG") :: WeaponConfig.Config
		local state = table.clone(FireControl.new(hammer)) :: any
		state.magazine = 40
		T.equal(FireControl.reloadTarget(state, hammer), 100)
	end)

	T.it("a rifle still keeps one chambered", function()
		local state = table.clone(FireControl.new(WARDEN)) :: any
		state.magazine = 10
		T.equal(FireControl.reloadTarget(state, WARDEN), 31)
	end)
end)

T.describe("FireControl.serverBudget", function()
	-- The values CombatService passes (FIRE_RATE_TOLERANCE, FIRE_BURST).
	local TOLERANCE, SLACK = 1.15, 3

	-- Feeds shot arrival times through a limiter built from the budget.
	local function refusals(config: WeaponConfig.Config, arrivals: { number }): number
		local limiter = RateLimiter.new(FireControl.serverBudget(config, TOLERANCE, SLACK))
		local refused = 0
		for _, t in arrivals do
			if not RateLimiter.tryConsume(limiter, "p", t) then
				refused += 1
			end
		end
		return refused
	end

	T.it("holds a whole burst plus slack", function()
		local ridgeback = Registry.get("RidgebackBR") :: WeaponConfig.Config
		T.equal(FireControl.serverBudget(ridgeback, TOLERANCE, SLACK).capacity, 5)
		T.equal(FireControl.serverBudget(WARDEN, TOLERANCE, SLACK).capacity, 3)
	end)

	-- Fires for `seconds` with uneven human clicks, each shot arriving with lag.
	local function humanArrivals(config: WeaponConfig.Config, clicksPerSecond: number, seconds: number)
		local random = 12345
		local function roll(): number
			random = (random * 1103515245 + 12345) % 2147483648
			return random / 2147483648
		end
		local free = with(config, { magazineSize = 10000 })
		local state = FireControl.new(free)
		local nextClick, arrivals, last = 0, {}, 0
		for frame = 0, seconds * 60 do
			local t = frame / 60
			local pressed = t >= nextClick
			if pressed then
				nextClick = t + (0.7 + 0.6 * roll()) / clicksPerSecond
			end
			local result
			state, result = FireControl.tryFire(state, free, t, { pressed = pressed, held = pressed })
			if result == "Fired" then
				last = math.max(last, t + 0.05 + 0.08 * roll()) -- remotes arrive in order
				table.insert(arrivals, last)
			end
		end
		return arrivals
	end

	local function longRunRefusals(config: WeaponConfig.Config, arrivals: { number }): number
		local limiter = RateLimiter.new(FireControl.longRunBudget(config, 0.5))
		local refused = 0
		for _, t in arrivals do
			if not RateLimiter.tryConsume(limiter, "p", t) then
				refused += 1
			end
		end
		return refused
	end

	T.it("never refuses honest clicking on any single-shot gun, however fast", function()
		for _, config in Registry.all() do
			if table.find(config.fireModes :: { string }, "Auto") then
				continue
			end
			for _, clicks in { 3, 6, 9, 14 } do
				local arrivals = humanArrivals(config, clicks, 60)
				T.equal(refusals(config, arrivals), 0)
				T.equal(longRunRefusals(config, arrivals), 0)
			end
		end
	end)

	T.it("fast honest clicking gets nearly the full rate, so a held trigger gains little", function()
		local raptor = Registry.get("Raptor12") :: WeaponConfig.Config
		local possible = 60 * raptor.fireRateRpm / 60
		T.equal(#humanArrivals(raptor, 7, 60) > possible * 0.93, true)
	end)

	T.it("holds a cheat to the gun's own rate in the long run", function()
		local arrivals = {}
		for shot = 0, 599 do
			table.insert(arrivals, shot * 60 / (P9.fireRateRpm * 1.14)) -- inside the short-run limit
		end
		T.equal(refusals(P9, arrivals), 0)
		local landed = #arrivals - longRunRefusals(P9, arrivals)
		T.equal(landed <= arrivals[#arrivals] * P9.fireRateRpm / 60 * 1.02 + 8, true)
	end)

	T.it("accepts burst after burst when lag bunches them together by 60 ms either way", function()
		local ridgeback = Registry.get("RidgebackBR") :: WeaponConfig.Config
		local interval = 60 / ridgeback.fireRateRpm
		local cycle = 3 * interval + (ridgeback.burstCooldownSeconds :: number)
		for _, jitter in { -0.06, 0.06 } do
			local arrivals = {}
			for burst = 0, 9 do
				-- every other burst arrives late or early by the jitter
				local start = burst * cycle + (if burst % 2 == 1 then jitter else 0)
				for shot = 0, 2 do
					table.insert(arrivals, start + shot * interval)
				end
			end
			T.equal(refusals(ridgeback, arrivals), 0)
		end
	end)

	T.it("refuses a cheat firing the burst rifle at its in-burst rate without pauses", function()
		local ridgeback = Registry.get("RidgebackBR") :: WeaponConfig.Config
		local arrivals = {}
		for shot = 0, 59 do
			table.insert(arrivals, shot * 60 / ridgeback.fireRateRpm)
		end
		T.equal(refusals(ridgeback, arrivals) > 10, true)
	end)
end)

return T.finish()
