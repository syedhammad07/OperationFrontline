--!strict
-- Spring maths used for camera bob, sway, slide roll and landing dip.

local Spring = require("../src/shared/Math/Spring")
local T = require("./lib/TestKit")

local function settle(params: Spring.Params, seconds: number, dt: number, target: number): Spring.State
	local state = Spring.rest(0)
	for _ = 1, math.round(seconds / dt) do
		state = Spring.step(state, target, params, dt)
	end
	return state
end

T.describe("Spring", function()
	T.it("settles on its target", function()
		local state = settle({ frequency = 8, damping = 1 }, 2, 1 / 60, 5)
		T.near(state.position, 5, 1e-3)
		T.near(state.velocity, 0, 1e-3)
	end)

	T.it("overshoots when under-damped (for a bouncy landing dip)", function()
		local params = { frequency = 6, damping = 0.4 }
		local state = Spring.rest(0)
		local peak = 0
		for _ = 1, 120 do
			state = Spring.step(state, 1, params, 1 / 60)
			peak = math.max(peak, state.position)
		end
		T.equal(peak > 1.1, true)
	end)

	T.it("does not overshoot when critically damped", function()
		local params = { frequency = 6, damping = 1 }
		local state = Spring.rest(0)
		for _ = 1, 240 do
			state = Spring.step(state, 1, params, 1 / 60)
			T.equal(state.position <= 1 + 1e-6, true)
		end
	end)

	T.it("gives the same motion at 30 fps and 120 fps", function()
		local params = { frequency = 7, damping = 0.6 }
		for _, seconds in { 0.1, 0.25, 0.5 } do
			local slow = settle(params, seconds, 1 / 30, 1)
			local fast = settle(params, seconds, 1 / 120, 1)
			T.near(slow.position, fast.position, 0.01)
		end
	end)

	T.it("adds an impulse to velocity without moving the position", function()
		local kicked = Spring.impulse(Spring.rest(2), -3)
		T.equal(kicked.position, 2)
		T.equal(kicked.velocity, -3)
	end)

	T.it("stays stable after a very long frame (a hitch)", function()
		local state = Spring.step(Spring.rest(0), 1, { frequency = 10, damping = 0.5 }, 2)
		T.equal(math.abs(state.position) < 10, true)
	end)
end)

return T.finish()
