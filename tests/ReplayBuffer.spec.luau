--!strict
-- ReplayBuffer: keeps only the last few seconds, finds the two frames around a
-- moment, and copes with characters that appear or vanish part-way through.

local ReplayBuffer = require("../src/shared/Replay/ReplayBuffer")
local T = require("./lib/TestKit")

local function filled(): any
	local buffer = ReplayBuffer.new(2)
	for i = 0, 40 do
		local poses: { [any]: number } = { killer = i }
		if i >= 30 then
			poses.late = i
		end
		ReplayBuffer.push(buffer, { at = i * 0.1, poses = poses })
	end
	return buffer
end

T.describe("ReplayBuffer", function()
	T.it("keeps the window and drops what is older", function()
		local buffer = filled()
		T.near(buffer.frames[1].at, 2, 1e-6)
		T.near(buffer.frames[#buffer.frames].at, 4, 1e-6)
		T.equal(#buffer.frames, 21)
	end)

	T.it("finds the frames either side and how far between them", function()
		local before, after, alpha = ReplayBuffer.at(filled(), "killer", 3.025)
		T.equal(before, 30)
		T.equal(after, 31)
		T.near(alpha, 0.25, 1e-6)
	end)

	T.it("holds the first and last pose outside the recording", function()
		local early = ReplayBuffer.at(filled(), "killer", 0)
		local late = ReplayBuffer.at(filled(), "killer", 99)
		T.equal(early, 20)
		T.equal(late, 40)
	end)

	T.it("returns nothing for someone who was never recorded", function()
		local before, after = ReplayBuffer.at(filled(), "nobody", 3)
		T.equal(before, nil)
		T.equal(after, nil)
		T.equal(ReplayBuffer.firstSeen(filled(), "nobody"), nil)
	end)

	T.it("knows when a late arrival was first seen", function()
		T.near(ReplayBuffer.firstSeen(filled(), "late") or -1, 3, 1e-6)
	end)

	T.it("ignores a frame that is not newer than the last", function()
		local buffer = filled()
		ReplayBuffer.push(buffer, { at = 3.5, poses = { killer = -1 } })
		T.equal(#buffer.frames, 21)
	end)

	T.it("copies so that a replay outlasts the window", function()
		local buffer = filled()
		local copy = ReplayBuffer.copy(buffer)
		ReplayBuffer.push(buffer, { at = 100, poses = {} })
		T.equal(#buffer.frames, 1)
		T.equal(#copy.frames, 21)
	end)
end)

return T.finish()
