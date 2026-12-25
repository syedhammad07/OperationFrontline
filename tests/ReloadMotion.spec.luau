--!strict
-- How a reload plays out: the magazine leaves and returns, the hand is on it
-- while it moves, every sound plays exactly once, and it ends where it began.

local ReloadMotion = require("../src/shared/Weapons/ReloadMotion")
local T = require("./lib/TestKit")
local roblox = require("@lune/roblox")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local STEPS = 200
local KINDS: { ReloadMotion.Kind } = { "Tactical", "Empty", "PerRound" }

T.describe("Reload motion", function()
	T.it("starts and ends with the gun at rest", function()
		for _, kind in KINDS do
			for _, progress in { 0, 1 } do
				local pose = ReloadMotion.pose(kind, progress)
				T.equal(pose.magazine + pose.hand + pose.bolt + pose.tilt, 0)
			end
		end
	end)

	T.it("keeps every value between 0 and 1, moving smoothly", function()
		for _, kind in KINDS do
			local last = ReloadMotion.pose(kind, 0.001)
			for step = 1, STEPS - 1 do
				local pose = ReloadMotion.pose(kind, step / STEPS)
				for name, value in pose :: any do
					T.equal(value >= -1e-9 and value <= 1 + 1e-9, true)
					if math.abs(value - (last :: any)[name]) > 0.25 then
						error(`{kind}: {name} jumps at {step / STEPS}`)
					end
				end
				last = pose
			end
		end
	end)

	T.it("has the hand on the magazine whenever it is moving", function()
		for _, kind in { "Tactical", "Empty" } :: { ReloadMotion.Kind } do
			for step = 1, STEPS - 1 do
				local pose = ReloadMotion.pose(kind, step / STEPS)
				if pose.magazine > 0.02 then
					T.equal(pose.hand > 0.9, true)
				end
			end
		end
	end)

	T.it("keeps the hand on the magazine while it swings out", function()
		local grip = Vector3.new(0, -0.1, -1.2)
		local swung = CFrame.new(-0.12, -0.95, 0.2) * CFrame.Angles(0.5, 0, 0.2)
		for _, hold in { Vector3.new(0, -0.6, -0.3), Vector3.new(0, -0.7, -0.9), Vector3.new(0, 0.3, -0.5) } do
			local pose = { magazine = 1, hand = 1, bolt = 0, tilt = 0 }
			local hand = grip + ReloadMotion.handShift(hold - grip, hold, swung, pose)
			T.equal((hand - swung * hold).Magnitude < 1e-4, true)
		end
	end)

	T.it("only works the bolt when the gun was empty", function()
		local racked = 0
		for step = 1, STEPS - 1 do
			T.equal(ReloadMotion.pose("Tactical", step / STEPS).bolt, 0)
			racked = math.max(racked, ReloadMotion.pose("Empty", step / STEPS).bolt)
		end
		T.equal(racked > 0.9, true)
	end)

	T.it("plays each sound once, however the frames fall", function()
		for _, frames in { 3, 30, 200 } do
			local heard = {}
			for step = 1, frames do
				for _, sound in ReloadMotion.crossed("Empty", (step - 1) / frames, step / frames) do
					table.insert(heard, sound)
				end
			end
			T.equal(table.concat(heard, " "), "MagOut MagIn Rack")
		end
		T.equal(#ReloadMotion.crossed("PerRound", 0, 1), 1)
	end)
end)

return T.finish()
