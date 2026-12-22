--!strict
-- Server hit validation with lag compensation, simulated at 0, 100 and 200 ms
-- of ping (GDD testing table: "Shooting tests at 0, 100 and 200 ms of simulated
-- lag"; M2 done-when: hits register reliably at 100 ms).
--
-- Model: the server records a target strafing at sprint speed, 60 times a
-- second. The shooter's client draws that target one network trip plus an
-- interpolation delay behind the server, aims exactly at the head it sees and
-- fires. The server receives the hit one trip later and must accept it; shots
-- at places the target never was, from the wrong place, or off the bullet's
-- path must be rejected.

local roblox = require("@lune/roblox")
local HitValidator = require("../src/shared/Combat/HitValidator")
local HitZones = require("../src/shared/Combat/HitZones")
local PositionHistory = require("../src/shared/Combat/PositionHistory")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new
local GRAVITY = V(0, -196.2, 0)
local SPEED = 2600 -- Warden M5 muzzle velocity
local MAX_RANGE = 1200
local HEAD_OFFSET = V(0, 1.5, 0)
local HEAD_RADIUS = 1
local CLIENT_INTERPOLATION = 0.1 -- assumed render delay for other players
local TUNING = HitValidator.DEFAULT_TUNING
local SHOT_TIME = 2.0

-- Target strafes along X, 50 studs in front of the shooter, at 22 studs/s.
local function targetRoot(t: number): Vector3
	return V(-30 + 22 * t, 3, -50)
end
local SHOOTER_ROOT = V(0, 3, 0)

local function recordWorld(): (PositionHistory.History, PositionHistory.History)
	local target, shooter = PositionHistory.new(1.5), PositionHistory.new(1.5)
	for frame = 0, math.floor(2.4 * 60) do -- the server has recorded up to "now", just after the shot
		local t = frame / 60
		PositionHistory.record(target, t, targetRoot(t))
		PositionHistory.record(shooter, t, SHOOTER_ROOT)
	end
	return target, shooter
end

type Scenario = {
	shot: HitValidator.Shot,
	hitPosition: Vector3,
	now: number,
}

-- The client aims at the head where it sees it, `aimError` studs off.
local function playShot(ping: number, aimError: Vector3): Scenario
	local oneWay = ping / 2
	local seenAt = SHOT_TIME - oneWay - CLIENT_INTERPOLATION
	local aimPoint = targetRoot(seenAt) + HEAD_OFFSET + aimError
	local origin = SHOOTER_ROOT + V(0, 1.5, 0)
	local direction = (aimPoint - origin).Unit
	local distance = (aimPoint - origin).Magnitude
	local flight = distance / SPEED
	local hitPosition = origin + direction * SPEED * flight + GRAVITY * (0.5 * flight * flight)
	return {
		shot = { origin = origin, direction = direction, firedAt = SHOT_TIME },
		hitPosition = hitPosition,
		now = SHOT_TIME + flight + oneWay,
	}
end

local function check(
	scenario: Scenario,
	ping: number,
	history: PositionHistory.History,
	tuning: HitValidator.Tuning?
): (boolean, string?)
	local ok, reason = HitValidator.checkHit({
		shot = scenario.shot,
		hitPosition = scenario.hitPosition,
		speed = SPEED,
		maxRange = MAX_RANGE,
		gravity = GRAVITY,
		now = scenario.now,
		ping = ping,
		targetHistory = history,
		partOffset = HEAD_OFFSET,
		partRadius = HEAD_RADIUS,
		tuning = tuning or TUNING,
	})
	return ok, reason
end

T.describe("Lag-compensated hits", function()
	local targetHistory, shooterHistory = recordWorld()

	for _, pingMs in { 0, 100, 200 } do
		local ping = pingMs / 1000
		T.it(`accepts a clean headshot at {pingMs} ms ping`, function()
			local scenario = playShot(ping, V(0, 0, 0))
			local shotOk, shotReason = HitValidator.checkShot({
				shot = scenario.shot,
				now = SHOT_TIME + ping / 2,
				ping = ping,
				shooterHistory = shooterHistory,
				tuning = TUNING,
			})
			T.equal(shotOk, true)
			T.equal(shotReason, nil)
			local ok, reason = check(scenario, ping, targetHistory)
			T.equal(reason, nil)
			T.equal(ok, true)
		end)

		T.it(`rejects a hit 4 studs beside where the target ever was at {pingMs} ms`, function()
			local scenario = playShot(ping, V(0, 4, 0))
			local ok, reason = check(scenario, ping, targetHistory)
			T.equal(ok, false)
			T.equal(reason, "target was not there")
		end)

		-- Along the target's own path the rewind window must not widen the lane
		-- much (review finding H2): 5.5 studs ahead or behind is a miss.
		T.it(`rejects a hit 5.5 studs ahead of or behind the moving target at {pingMs} ms`, function()
			local _, ahead = check(playShot(ping, V(5.5, 0, 0)), ping, targetHistory)
			T.equal(ahead, "target was not there")
			local _, behind = check(playShot(ping, V(-5.5, 0, 0)), ping, targetHistory)
			T.equal(behind, "target was not there")
		end)

		T.it(`returns where the target's root was for an accepted hit at {pingMs} ms`, function()
			local scenario = playShot(ping, V(0, 0, 0))
			local ok, _, _, rootAtHit = HitValidator.checkHit({
				shot = scenario.shot,
				hitPosition = scenario.hitPosition,
				speed = SPEED,
				maxRange = MAX_RANGE,
				gravity = GRAVITY,
				now = scenario.now,
				ping = ping,
				targetHistory = targetHistory,
				partOffset = HEAD_OFFSET,
				partRadius = HEAD_RADIUS,
				tuning = TUNING,
			})
			T.equal(ok, true)
			local seen = targetRoot(SHOT_TIME - ping / 2 - CLIENT_INTERPOLATION)
			T.equal(((rootAtHit :: Vector3) - seen).Magnitude < 0.5, true)
		end)
	end

	T.it("without rewinding, the same 200 ms shot would be rejected (rewind is doing the work)", function()
		local noRewind = table.clone(TUNING) :: any
		noRewind.interpolationSlackSeconds = 0
		local scenario = playShot(0.2, V(0, 0, 0))
		local ok = check(scenario, 0, targetHistory, noRewind)
		T.equal(ok, false)
	end)

	T.it("rejects a hit that is not on the path of the shot fired (curving bullet)", function()
		local scenario = playShot(0.1, V(0, 0, 0))
		local bent: Scenario = {
			shot = { origin = scenario.shot.origin, direction = V(0, 0, -1), firedAt = SHOT_TIME },
			hitPosition = scenario.hitPosition,
			now = scenario.now,
		}
		local _, reason = check(bent, 0.1, targetHistory)
		T.equal(reason, "off the bullet's path")
	end)

	T.it("rejects a hit beyond the weapon's range", function()
		local origin = V(0, 4.5, 0)
		local far: Scenario = {
			shot = { origin = origin, direction = V(0, 0, -1), firedAt = SHOT_TIME },
			hitPosition = origin + V(0, 0, -1300),
			now = SHOT_TIME + 0.6,
		}
		local _, reason = check(far, 0.1, targetHistory)
		T.equal(reason, "out of range")
	end)

	T.it("rejects a hit behind the muzzle", function()
		local scenario = playShot(0, V(0, 0, 0))
		local behind: Scenario = {
			shot = scenario.shot,
			hitPosition = scenario.shot.origin - scenario.shot.direction * 20,
			now = scenario.now,
		}
		local _, reason = check(behind, 0, targetHistory)
		T.equal(reason, "behind the muzzle")
	end)
end)

T.describe("Shot checks", function()
	local _, shooterHistory = recordWorld()
	local base = {
		now = SHOT_TIME + 0.05,
		ping = 0.1,
		shooterHistory = shooterHistory,
		tuning = TUNING,
	}
	local function shotCheck(shot: HitValidator.Shot, now: number?): (boolean, string?)
		return HitValidator.checkShot({
			shot = shot,
			now = now or base.now,
			ping = base.ping,
			shooterHistory = base.shooterHistory,
			tuning = base.tuning,
		})
	end

	T.it("rejects an origin far from where the server saw the shooter", function()
		local _, reason = shotCheck({ origin = V(20, 4.5, 0), direction = V(0, 0, -1), firedAt = SHOT_TIME })
		T.equal(reason, "origin too far from shooter")
	end)

	T.it("allows a runner to be ahead of where the server sees them, but not far", function()
		local function from(x: number, speed: number?): boolean
			local ok = HitValidator.checkShot({
				shot = { origin = V(x, 1.5, 0), direction = V(0, 0, -1), firedAt = SHOT_TIME },
				now = base.now,
				ping = base.ping,
				shooterHistory = base.shooterHistory,
				shooterSpeed = speed,
				tuning = base.tuning,
			})
			return ok
		end
		local reach = 0
		while from(reach + 0.1) do
			reach += 0.1
		end
		T.equal(from(reach + 2, 0), false)
		T.equal(from(reach + 2, 22), true) -- sprinting
		T.equal(from(reach + 5, 1000), false) -- a made-up speed buys no more than the fastest legal one
		T.equal(from(reach + 2, 0 / 0), false)
	end)

	T.it("allows someone dropping off a ledge to be below where the server sees them", function()
		local function from(offset: any, fall: number?): boolean
			local ok = HitValidator.checkShot({
				shot = {
					origin = V(offset.X, 1.5 + offset.Y, 0),
					direction = V(0, 0, -1),
					firedAt = SHOT_TIME,
				},
				now = base.now,
				ping = base.ping,
				shooterHistory = base.shooterHistory,
				shooterFall = fall,
				tuning = base.tuning,
			})
			return ok
		end
		T.equal(from(V(0, -10, 0), 0), false)
		T.equal(from(V(0, -10, 0), 75), true)
		T.equal(from(V(0, 10, 0), 75), false) -- never above
		T.equal(from(V(10, 0, 0), 75), false) -- nor to the side
		T.equal(from(V(0, -40, 0), 5000), false) -- a made-up speed buys no more than the cap
		T.equal(from(V(0, -10, 0), 0 / 0), false)
	end)

	T.it("rejects a direction that is not a unit vector", function()
		local _, reason = shotCheck({ origin = V(0, 4.5, 0), direction = V(0, 0, -5), firedAt = SHOT_TIME })
		T.equal(reason, "direction not unit length")
	end)

	T.it("rejects NaN and infinite values", function()
		local _, reason =
			shotCheck({ origin = V(0 / 0, 4.5, 0), direction = V(0, 0, -1), firedAt = SHOT_TIME })
		T.equal(reason, "non-finite vector")
		local _, timeReason =
			shotCheck({ origin = V(0, 4.5, 0), direction = V(0, 0, -1), firedAt = math.huge })
		T.equal(timeReason, "non-finite time")
	end)

	T.it("rejects a shot stamped further back than the shooter's ping allows (review H1)", function()
		local ok, reason = HitValidator.checkShot({
			shot = { origin = V(0, 4.5, 0), direction = V(0, 0, -1), firedAt = SHOT_TIME - 0.6 },
			now = SHOT_TIME + 0.05,
			ping = 0.02,
			shooterHistory = shooterHistory,
			tuning = TUNING,
		})
		T.equal(ok, false)
		T.equal(reason, "too old")
	end)

	T.it("accepts server-clock timestamps in Unix seconds (review H6)", function()
		local epoch = 1.8e9
		local history = PositionHistory.new(1.5)
		for frame = 0, 120 do
			PositionHistory.record(history, epoch + frame / 60, SHOOTER_ROOT)
		end
		local ok, reason = HitValidator.checkShot({
			shot = { origin = V(0, 4.5, 0), direction = V(0, 0, -1), firedAt = epoch + 1.9 },
			now = epoch + 1.95,
			ping = 0.1,
			shooterHistory = history,
			tuning = TUNING,
		})
		T.equal(reason, nil)
		T.equal(ok, true)
	end)

	T.it("rejects shots stamped too far in the past or in the future", function()
		local _, old = shotCheck({ origin = V(0, 4.5, 0), direction = V(0, 0, -1), firedAt = SHOT_TIME - 2 })
		T.equal(old, "too old")
		local _, future =
			shotCheck({ origin = V(0, 4.5, 0), direction = V(0, 0, -1), firedAt = SHOT_TIME + 1 })
		T.equal(future, "fired in the future")
	end)
end)

T.describe("PositionHistory", function()
	T.it("interpolates between samples and keeps about its duration", function()
		local history = PositionHistory.new(1)
		for frame = 0, 180 do
			PositionHistory.record(history, frame / 60, V(frame, 0, 0))
		end
		local mid = PositionHistory.at(history, 2.5 + 1 / 120) :: Vector3
		T.near(mid.X, 150.5, 1e-6)
		T.equal(PositionHistory.at(history, 0.5), nil) -- dropped
		T.equal(#history.times <= 62, true)
	end)

	T.it("ignores out-of-order samples", function()
		local history = PositionHistory.new(1)
		PositionHistory.record(history, 1, V(1, 0, 0))
		PositionHistory.record(history, 0.5, V(9, 0, 0))
		T.equal(#history.times, 1)
	end)
end)

T.describe("HitZones", function()
	T.it("maps R15 parts to zones", function()
		T.equal(HitZones.forPartName("Head"), "Head")
		T.equal(HitZones.forPartName("UpperTorso"), "Torso")
		T.equal(HitZones.forPartName("LeftUpperLeg"), "Limb")
		T.equal(HitZones.forPartName("Handle"), "Limb")
	end)

	-- The client names the part; the server checks the hit's height against it
	-- and downgrades a claim that does not fit (review finding H3).
	local HEAD = { offset = V(0, 1.5, 0), size = V(1.2, 1.2, 1.2) }
	local TORSO = { offset = V(0, 0.2, 0), size = V(2, 1.6, 1) }

	T.it("keeps a head claim when the hit is at head height", function()
		T.equal(HitZones.resolve("Head", V(0.3, 1.7, 0), HEAD.offset, HEAD.size), "Head")
	end)

	T.it("downgrades a head claim for a hit at chest height to torso", function()
		T.equal(HitZones.resolve("Head", V(0, 0.4, 0), HEAD.offset, HEAD.size), "Torso")
	end)

	T.it("downgrades a torso claim for a hit at leg height to limb", function()
		T.equal(HitZones.resolve("UpperTorso", V(0, -1.6, 0), TORSO.offset, TORSO.size), "Limb")
	end)

	T.it("never upgrades a limb", function()
		T.equal(HitZones.resolve("LeftHand", V(0, 1.5, 0), V(0, 1.5, 0), V(1, 1, 1)), "Limb")
	end)
end)

T.describe("Shotgun pellets", function()
	local roblox = require("@lune/roblox")
	local CF = roblox.CFrame
	local forward = roblox.Vector3.new(0, 0, -1)
	local function tilted(degrees: number): Vector3
		return (CF.Angles(math.rad(degrees), 0, 0) * CF.new()).LookVector
	end

	T.it("accepts the weapon's pellet count inside its cone", function()
		local pellets = { forward, tilted(3), tilted(-3), tilted(6) }
		T.equal((HitValidator.checkPellets(pellets, 4, 4)), true)
	end)

	T.it("refuses the wrong number of pellets", function()
		T.equal((HitValidator.checkPellets({ forward, forward }, 8, 4)), false)
		T.equal((HitValidator.checkPellets({ forward, forward }, 1, 0)), false)
	end)

	T.it("refuses a pellet fanned outside the cone", function()
		local ok, reason = HitValidator.checkPellets({ forward, tilted(20) }, 2, 4)
		T.equal(ok, false)
		T.equal(reason, "pellets outside the weapon's cone")
	end)

	T.it("refuses a pellet that is not a unit vector", function()
		T.equal((HitValidator.checkPellets({ forward, forward * 3 }, 2, 4)), false)
	end)

	T.it("accepts a single bullet with no cone", function()
		T.equal((HitValidator.checkPellets({ forward }, 1, 0)), true)
	end)
end)

return T.finish()
