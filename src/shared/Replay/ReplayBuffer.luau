--!strict
-- The last few seconds of a match, for the killcam: frames of poses in time
-- order, dropped once they are older than the window. Pure: what a "pose" is
-- belongs to the caller; at() only finds the two frames around a moment.

local ReplayBuffer = {}

export type Frame<P> = { read at: number, read poses: { [any]: P } }
export type Buffer<P> = { read window: number, frames: { Frame<P> } }

function ReplayBuffer.new(windowSeconds: number): Buffer<any>
	return { window = windowSeconds, frames = {} }
end

-- Adds a frame. Frames must arrive in time order; a late one is dropped.
function ReplayBuffer.push(buffer: Buffer<any>, frame: Frame<any>)
	local frames = buffer.frames
	local last = frames[#frames]
	if last and frame.at <= last.at then
		return
	end
	table.insert(frames, frame)
	local old = 0
	while frames[old + 1] and frames[old + 1].at < frame.at - buffer.window do
		old += 1
	end
	if old > 0 then
		table.move(frames, old + 1, #frames + old, 1)
	end
end

function ReplayBuffer.clear(buffer: Buffer<any>)
	table.clear(buffer.frames)
end

-- A copy that later pushes do not touch, so a replay can outlast the window.
function ReplayBuffer.copy(buffer: Buffer<any>): Buffer<any>
	return { window = buffer.window, frames = table.clone(buffer.frames) }
end

-- The poses of `key` just before and after time `at`, and how far between them
-- (0..1). Outside the recording it holds the first or last pose. Frames where
-- the key is missing (not spawned yet, already gone) are stepped over.
function ReplayBuffer.at(buffer: Buffer<any>, key: any, at: number): (any?, any?, number)
	local before: Frame<any>? = nil
	local after: Frame<any>? = nil
	for _, frame in buffer.frames do
		if frame.poses[key] ~= nil then
			if frame.at <= at then
				before = frame
			else
				after = frame
				break
			end
		end
	end
	if before and after then
		local alpha = (at - before.at) / (after.at - before.at)
		return before.poses[key], after.poses[key], alpha
	end
	local only = before or after
	if only then
		return only.poses[key], only.poses[key], 0
	end
	return nil, nil, 0
end

-- When `key` was first recorded, or nil.
function ReplayBuffer.firstSeen(buffer: Buffer<any>, key: any): number?
	for _, frame in buffer.frames do
		if frame.poses[key] ~= nil then
			return frame.at
		end
	end
	return nil
end

return ReplayBuffer
