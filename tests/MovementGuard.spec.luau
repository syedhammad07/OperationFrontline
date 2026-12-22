--!strict
-- The server's movement check: legal movement and lag bursts pass, teleports
-- and speed hacks do not, and falling is free.

local roblox = require("@lune/roblox")
local MovementConfig = require("../src/shared/Movement/MovementConfig")
local MovementGuard = require("../src/shared/Movement/MovementGuard")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new
local ZERO = V(0, 0, 0) :: any

-- Moves at `speed` for `seconds`, seen every `every` seconds; counts refusals.
local function run(speed: number, seconds: number, every: number): number
	local state = MovementGuard.new(ZERO, 0)
	local refused = 0
	for index = 1, math.floor(seconds / every) do
		local t = index * every
		local allowed
		state, allowed = MovementGuard.step(state, V(speed * t, 0, 0) :: any, t)
		if not allowed then
			refused += 1
		end
	end
	return refused
end

T.describe("Movement guard", function()
	T.it("lets the fastest legal movement through for as long as it lasts", function()
		T.equal(run(MovementConfig.tacticalSprintSpeed * 1.1, 30, 1 / 60), 0)
		T.equal(run(MovementConfig.slideStartSpeed, 5, 1 / 60), 0)
	end)

	T.it("lets a second and a half of lag arrive at once", function()
		local state = MovementGuard.new(ZERO, 0)
		local _, allowed = MovementGuard.step(state, V(26 * 1.5, 0, 0) :: any, 1.5)
		T.equal(allowed, true)
	end)

	T.it("refuses a teleport and keeps the last good place", function()
		local state = MovementGuard.new(ZERO, 0)
		local after, allowed = MovementGuard.step(state, V(110, 0, 0) :: any, 0.1)
		T.equal(allowed, false)
		T.equal(after.position.X, 0)
	end)

	T.it("refuses a speed hack within a few seconds", function()
		T.equal(run(60, 4, 1 / 60) > 0, true)
	end)

	T.it("refuses flying but not falling or jumping", function()
		local state = MovementGuard.new(ZERO, 0)
		local _, up = MovementGuard.step(state, V(0, 60, 0) :: any, 0.5)
		T.equal(up, false)
		local _, down = MovementGuard.step(state, V(0, -200, 0) :: any, 0.5)
		T.equal(down, true)
		local _, jump = MovementGuard.step(state, V(0, 3.5, 0) :: any, 0.2)
		T.equal(jump, true)
	end)

	T.it("refuses a position that is not a number", function()
		local state = MovementGuard.new(ZERO, 0)
		local _, allowed = MovementGuard.step(state, V(0 / 0, 0, 0) :: any, 0.1)
		T.equal(allowed, false)
	end)
end)

return T.finish()
