--!strict
-- ArmReach: the forearm ends on the target, bones keep their length, the elbow
-- bends the way it is told, and a target out of reach straightens the arm.

local T = require("./lib/TestKit")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local V = roblox.Vector3.new
local source = fs.readFile("src/shared/Math/ArmReach.luau")
local ArmReach = luau.load(luau.compile(source), {
	debugName = "ArmReach",
	environment = { Vector3 = roblox.Vector3, CFrame = roblox.CFrame, math = math } :: any,
})() :: any

local SHOULDER = V(1, 0.5, 0)
local UPPER, LOWER = 0.9, 1.2

local function handOf(lower: any): any
	return lower * V(0, -LOWER, 0)
end

T.describe("ArmReach", function()
	T.it("puts the hand on a target within reach", function()
		local target = V(0.45, 0.1, -1.2)
		local upper, lower = ArmReach.solve(SHOULDER, target, UPPER, LOWER, V(0, -1, 0))
		T.near((handOf(lower) - target).Magnitude, 0, 1e-3)
		T.near((upper * V(0, -UPPER, 0) - lower.Position).Magnitude, 0, 1e-3)
		T.near((upper.Position - SHOULDER).Magnitude, 0, 1e-6)
	end)

	T.it("bends the elbow towards the pole", function()
		local target = V(1, 0.5, -1.4)
		local _, down = ArmReach.solve(SHOULDER, target, UPPER, LOWER, V(0, -1, 0))
		local _, up = ArmReach.solve(SHOULDER, target, UPPER, LOWER, V(0, 1, 0))
		T.equal(down.Position.Y < SHOULDER.Y, true)
		T.equal(up.Position.Y > SHOULDER.Y, true)
	end)

	T.it("straightens towards a target out of reach", function()
		local _, lower = ArmReach.solve(SHOULDER, V(1, 0.5, -9), UPPER, LOWER, V(0, -1, 0))
		T.near(handOf(lower).Z, -(UPPER + LOWER), 0.01)
	end)

	T.it("lines a leaning bone up with straight down", function()
		for _, bone in { V(-0.5, -0.73, 0), V(0.5, -0.73, 0), V(0, -1, 0) } do
			local turned = ArmReach.straighten(bone) * bone
			T.near(turned.X, 0, 1e-5)
			T.near(turned.Y, -bone.Magnitude, 1e-5)
		end
	end)

	T.it("slides a far grip back along the gun until it is in reach, and no further", function()
		local back = V(0, 0, 1)
		local far = ArmReach.slide(SHOULDER, V(0.3, 0.1, -3), back, 1.8)
		T.near((far - SHOULDER).Magnitude, 1.8, 1e-4)
		T.near(far.X, 0.3, 1e-6)
		local near = V(0.3, 0.1, -1)
		T.equal(ArmReach.slide(SHOULDER, near, back, 1.8), near)
	end)

	T.it("stays finite when the pole points along the arm or the target is the shoulder", function()
		local _, a = ArmReach.solve(SHOULDER, V(1, -1, 0), UPPER, LOWER, V(0, -1, 0))
		local _, b = ArmReach.solve(SHOULDER, SHOULDER, UPPER, LOWER, V(0, 0, 1))
		T.equal(a.Position.X == a.Position.X, true)
		T.equal(b.Position.X == b.Position.X, true)
	end)
end)

return T.finish()
