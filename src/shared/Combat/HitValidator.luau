--!strict
-- Server-side checks on shots the client reports (GDD, Server-validated hits).
-- The client says where it fired from, in which direction and when, then later
-- which part its bullet hit and where. It never sends damage. This module
-- covers checks 2, 3 and 5; check 1 (weapon, ammo, rate) is FireControl plus a
-- rate limiter, and check 4 (line of sight) needs a raycast in the game.
-- Pure: all positions are passed in, so the rules are tested outside Studio.

local Ballistics = require("./Ballistics")
local PositionHistory = require("./PositionHistory")

local HitValidator = {}

local PELLET_MARGIN_DEGREES = 0.5

export type Tuning = {
	read maxRewindSeconds: number, -- how far back the server will look
	read futureSlackSeconds: number, -- clock skew allowed for times "ahead" of the server
	read maxPingSeconds: number, -- larger reported pings are clamped to this
	read interpolationSlackSeconds: number, -- how far behind the client draws other players
	read jitterSlackSeconds: number, -- frame and network jitter around the expected rewind
	read originMaxDistance: number, -- studs between the shooter's root and the muzzle
	read originLagSeconds: number, -- how far a runner is ahead of where the server sees them
	read originTopSpeed: number, -- fastest legal speed; no more than this is allowed for
	read originTopFall: number, -- the same for dropping off a ledge
	read pathToleranceStuds: number,
	read pathTolerancePerStud: number, -- extra path tolerance per stud of distance
	read targetToleranceStuds: number,
}

-- Starting values; tune with Studio's simulated lag (M2 Studio checklist).
HitValidator.DEFAULT_TUNING = table.freeze({
	maxRewindSeconds = 1.0,
	futureSlackSeconds = 0.1,
	maxPingSeconds = 0.5,
	interpolationSlackSeconds = 0.15,
	jitterSlackSeconds = 0.03,
	originMaxDistance = 4,
	originLagSeconds = 0.12,
	originTopSpeed = 33,
	originTopFall = 90,
	pathToleranceStuds = 0.5, -- client and server compute the same arc
	pathTolerancePerStud = 0.001,
	targetToleranceStuds = 1.0,
}) :: Tuning

export type Shot = {
	read origin: Vector3,
	read direction: Vector3, -- unit vector, after spread
	read firedAt: number, -- server clock (Workspace:GetServerTimeNow on the client)
}

export type ShotCheck = {
	read shot: Shot,
	read now: number,
	read ping: number,
	read shooterHistory: PositionHistory.History,
	read shooterSpeed: number?, -- along the ground, as the server sees it
	read shooterFall: number?, -- downwards, likewise
	read tuning: Tuning,
}

export type HitCheck = {
	read shot: Shot,
	read hitPosition: Vector3,
	read speed: number,
	read maxRange: number,
	read gravity: Vector3,
	read now: number,
	read ping: number,
	read targetHistory: PositionHistory.History,
	read partOffset: Vector3, -- hit part centre minus the target's root, measured now
	read partRadius: number,
	read tuning: Tuning,
}

local LARGE = 1e6

local function finite(value: number): boolean
	return value == value and value > -LARGE and value < LARGE
end

function HitValidator.isFiniteVector(v: Vector3): boolean
	return finite(v.X) and finite(v.Y) and finite(v.Z)
end

-- Times are Unix seconds (about 1.8e9), so no magnitude cap here (review H6).
local function finiteTime(value: number): boolean
	return value == value and value ~= math.huge and value ~= -math.huge
end

-- How old a report may be when it arrives: one trip, bounded (review H1).
local function oldestAllowed(now: number, ping: number, tuning: Tuning): number
	return now - math.min(tuning.maxRewindSeconds, ping + tuning.futureSlackSeconds)
end

local function clampPing(ping: number, tuning: Tuning): number
	if not finiteTime(ping) then
		return tuning.maxPingSeconds
	end
	return math.clamp(ping, 0, tuning.maxPingSeconds)
end

-- A speed the client may have made up, held to what the game allows. Anything
-- that is not a number counts as standing still.
local function legalSpeed(speed: number?, top: number): number
	return if speed and speed > 0 then math.min(speed, top) else 0
end

-- Checks a shot when it is fired: sane values, a believable time, and an
-- origin near where the server saw the shooter (check 2).
function HitValidator.checkShot(check: ShotCheck): (boolean, string?)
	local shot, tuning = check.shot, check.tuning
	if not HitValidator.isFiniteVector(shot.origin) or not HitValidator.isFiniteVector(shot.direction) then
		return false, "non-finite vector"
	end
	if math.abs(shot.direction.Magnitude - 1) > 0.02 then
		return false, "direction not unit length"
	end
	if not finiteTime(shot.firedAt) then
		return false, "non-finite time"
	end
	if shot.firedAt > check.now + tuning.futureSlackSeconds then
		return false, "fired in the future"
	end
	local ping = clampPing(check.ping, tuning)
	if shot.firedAt < oldestAllowed(check.now, ping, tuning) then
		return false, "too old"
	end
	-- The shooter's own movement reaches the server one trip late, so look
	-- from just before the shot to a full ping after it.
	local slack = tuning.interpolationSlackSeconds
	local distance, seenAt = PositionHistory.closestDistance(
		check.shooterHistory,
		shot.origin,
		shot.firedAt - slack,
		shot.firedAt + ping + slack
	)
	if distance == nil or seenAt == nil then
		return false, "no shooter history"
	end
	local ahead = legalSpeed(check.shooterSpeed, tuning.originTopSpeed) * tuning.originLagSeconds
	-- Someone dropping off a ledge is below where the server has them, by more
	-- than they could run in that time: forgive that much, and only downwards.
	local fall = legalSpeed(check.shooterFall, tuning.originTopFall) * tuning.originLagSeconds
	local below = math.clamp(seenAt.Y - shot.origin.Y, 0, fall)
	local offset = shot.origin - seenAt
	local height = offset.Y + below
	local away = math.sqrt(offset.X * offset.X + height * height + offset.Z * offset.Z)
	if not (away <= tuning.originMaxDistance + ahead) then
		return false, "origin too far from shooter"
	end
	return true, nil
end

-- Checks a shot's pellet directions (shotguns send several, everything else
-- one): the weapon's exact pellet count, all finite unit vectors, and every
-- pellet within the weapon's cone of the first one (two cone widths apart at
-- most, plus a small margin), so a client cannot fan pellets across a room.
function HitValidator.checkPellets(
	directions: { Vector3 },
	expectedCount: number,
	pelletSpreadDegrees: number
): (boolean, string?)
	if #directions ~= expectedCount then
		return false, "wrong pellet count"
	end
	local first = directions[1]
	local maxAngle = math.rad(2 * pelletSpreadDegrees + PELLET_MARGIN_DEGREES)
	for _, direction in directions do
		if not HitValidator.isFiniteVector(direction) or math.abs(direction.Magnitude - 1) > 0.02 then
			return false, "direction not unit length"
		end
		local cosine = math.clamp(direction:Dot(first), -1, 1)
		if math.acos(cosine) > maxAngle then
			return false, "pellets outside the weapon's cone"
		end
	end
	return true, nil
end

-- Checks a reported hit against the recorded shot: on the bullet's path
-- (check 5), within range, and where the target was when the bullet arrived
-- (check 3, rewinding by the shooter's ping). Also returns the impact time and
-- where the target's root was recorded at that moment.
--
-- Rewind window (review H2): the client draws others half a ping to a full
-- ping late (Roblox's ping may be round trip or one way: KI-017) plus up to
-- the interpolation delay. Only that span is searched, so the accepted lane
-- along a moving target's path stays narrow.
function HitValidator.checkHit(check: HitCheck): (boolean, string?, number?, Vector3?)
	local shot, tuning = check.shot, check.tuning
	if not HitValidator.isFiniteVector(check.hitPosition) then
		return false, "non-finite hit", nil, nil
	end
	local miss, flightTime, along =
		Ballistics.pathError(shot.origin, shot.direction, check.speed, check.gravity, check.hitPosition)
	if flightTime < 0 then
		return false, "behind the muzzle", nil, nil
	end
	if along > check.maxRange then
		return false, "out of range", nil, nil
	end
	if miss > tuning.pathToleranceStuds + along * tuning.pathTolerancePerStud then
		return false, "off the bullet's path", nil, nil
	end
	local hitAt = shot.firedAt + flightTime
	local ping = clampPing(check.ping, tuning)
	if hitAt > check.now + tuning.futureSlackSeconds then
		return false, "hit in the future", nil, nil
	end
	if hitAt < oldestAllowed(check.now, ping, tuning) then
		return false, "too old", nil, nil
	end
	local rootPoint = check.hitPosition - check.partOffset
	local distance, rootAtHit = PositionHistory.closestDistance(
		check.targetHistory,
		rootPoint,
		hitAt - ping - tuning.interpolationSlackSeconds,
		hitAt - ping / 2 + tuning.jitterSlackSeconds
	)
	if distance == nil then
		return false, "no target history", nil, nil
	end
	if distance > check.partRadius + tuning.targetToleranceStuds then
		return false, "target was not there", nil, nil
	end
	return true, nil, hitAt, rootAtHit
end

return HitValidator
