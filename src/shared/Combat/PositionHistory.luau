--!strict
-- About one second of recent positions for one character, so the server can
-- rewind and check where a target (or the shooter) was when a shot happened
-- (GDD, Server-validated hits, check 3: lag compensation).
--
-- Deliberately mutable: the server records every target every frame, and a new
-- table per sample would be pure garbage. The history owns its arrays; callers
-- only record and query.

local PositionHistory = {}

export type History = {
	duration: number,
	times: { number },
	positions: { Vector3 },
}

function PositionHistory.new(durationSeconds: number): History
	assert(durationSeconds > 0, "duration must be positive")
	return { duration = durationSeconds, times = {}, positions = {} }
end

-- Adds a sample. Samples must arrive in time order; an older one is ignored.
function PositionHistory.record(history: History, time: number, position: Vector3)
	local times, positions = history.times, history.positions
	local count = #times
	if count > 0 and time <= times[count] then
		return
	end
	table.insert(times, time)
	table.insert(positions, position)
	-- Keep one sample older than the window, so its start can be interpolated.
	while #times > 2 and times[2] < time - history.duration do
		table.remove(times, 1)
		table.remove(positions, 1)
	end
end

function PositionHistory.clear(history: History)
	table.clear(history.times)
	table.clear(history.positions)
end

function PositionHistory.oldest(history: History): number?
	return history.times[1]
end

-- Position at `time`, interpolated between samples; nil outside the history.
function PositionHistory.at(history: History, time: number): Vector3?
	local times, positions = history.times, history.positions
	local count = #times
	if count == 0 or time < times[1] or time > times[count] then
		return nil
	end
	for index = 2, count do
		if time <= times[index] then
			local t0, t1 = times[index - 1], times[index]
			local alpha = (time - t0) / (t1 - t0)
			return positions[index - 1] + (positions[index] - positions[index - 1]) * alpha
		end
	end
	return positions[count]
end

local function closestOnSegment(point: Vector3, a: Vector3, b: Vector3): Vector3
	local segment = b - a
	local lengthSquared = segment:Dot(segment)
	if lengthSquared < 1e-12 then
		return a
	end
	local t = math.clamp((point - a):Dot(segment) / lengthSquared, 0, 1)
	return a + segment * t
end

-- The closest the recorded path came to `point` between two times, and the
-- recorded position at that closest approach. The window is clipped to the
-- recorded range; nil if it misses the history entirely.
function PositionHistory.closestDistance(
	history: History,
	point: Vector3,
	fromTime: number,
	toTime: number
): (number?, Vector3?)
	local times, positions = history.times, history.positions
	local count = #times
	if count == 0 then
		return nil, nil
	end
	local startTime = math.max(fromTime, times[1])
	local endTime = math.min(toTime, times[count])
	if startTime > endTime then
		return nil, nil
	end
	local previous = PositionHistory.at(history, startTime) :: Vector3
	local bestPoint = previous
	local best = (point - previous).Magnitude
	local function consider(a: Vector3, b: Vector3)
		local candidate = closestOnSegment(point, a, b)
		local distance = (point - candidate).Magnitude
		if distance < best then
			best, bestPoint = distance, candidate
		end
	end
	for index = 1, count do
		if times[index] > startTime and times[index] < endTime then
			consider(previous, positions[index])
			previous = positions[index]
		end
	end
	consider(previous, PositionHistory.at(history, endTime) :: Vector3)
	return best, bestPoint
end

return PositionHistory
