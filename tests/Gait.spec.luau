--!strict
-- Gait: a foot on the ground never moves, the legs can reach every step, runs
-- leave the ground and walks do not, and a soldier who stops ends up on both feet.

local T = require("./lib/TestKit")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3
local V = Vector3.new
local Gait = luau.load(luau.compile(fs.readFile("src/shared/Movement/Gait.luau")), {
	debugName = "Gait",
	environment = { Vector3 = Vector3, math = math, table = table } :: any,
})() :: any

local DT = 1 / 60
local REACH = 1.75 -- studs from under the hips to a planted foot, with its heel raised
local function same(point: any): any
	return point
end

type Report = { slip: number, reach: number, steps: number, airborne: number, frames: number }

-- Walks for `seconds`; `velocity` may change over time.
local function walk(velocity: (t: number) -> any, seconds: number): (Report, any, any)
	local hips = V(0, 0, 0)
	local feet = Gait.new(hips, 0)
	local report: Report = { slip = 0, reach = 0, steps = 0, airborne = 0, frames = 0 }
	for frame = 1, math.floor(seconds / DT) do
		local v = velocity(frame * DT)
		local before = {}
		for index, foot in feet.feet do
			before[index] = { planted = foot.planted, position = foot.position }
		end
		hips += v * DT
		Gait.step(feet, { hips = hips, forward = 0, velocity = v, travelled = v.Magnitude * DT }, DT, same)
		local planted = 0
		for index, foot in feet.feet do
			local was = before[index]
			if foot.planted then
				planted += 1
				if was.planted then
					report.slip = math.max(report.slip, (foot.position - was.position).Magnitude)
				else
					report.steps += 1
				end
				report.reach = math.max(report.reach, (foot.position - hips).Magnitude)
			end
		end
		report.frames += 1
		if planted == 0 then
			report.airborne += 1
		end
	end
	return report, feet, hips
end

T.describe("Gait", function()
	T.it("never slides a planted foot, at any speed and in any direction", function()
		for _, speed in { 4, 8, 9, 16, 22, 26 } do
			for _, angle in { 0, 45, 90, 135, 180, -90 } do
				local a = math.rad(angle)
				local v = V(math.sin(a), 0, -math.cos(a)) * speed
				local report = walk(function()
					return v
				end, 4)
				T.near(report.slip, 0, 1e-6)
				assert(report.steps >= 6, `only {report.steps} steps at {speed}`)
				assert(report.reach < REACH, `reach {report.reach} at {speed}, {angle}`)
			end
		end
	end)

	T.it("walks with a foot on the ground and runs with both off it between steps", function()
		local walking = walk(function()
			return V(0, 0, -3)
		end, 4)
		local running = walk(function()
			return V(0, 0, -16)
		end, 4)
		assert(walking.airborne / walking.frames < 0.06, `walk: {walking.airborne} frames in the air`)
		local share = running.airborne / running.frames
		assert(share > 0.25 and share < 0.7, `run: {share} of the time in the air`)
	end)

	T.it("takes longer strides the faster it goes, at a believable pace", function()
		local last = 0
		for _, speed in { 3, 8, 16, 22, 24 } do
			local stride = Gait.stride(speed)
			assert(stride.length > last, "stride should grow")
			last = stride.length
			local stepsPerSecond = 2 * speed / stride.length
			assert(stepsPerSecond < 5, `{stepsPerSecond} steps a second at {speed}`)
		end
	end)

	T.it("stops on both feet, side by side under the body", function()
		local _, feet, hips = walk(function(t: number)
			return if t < 2 then V(0, 0, -16) else V(0, 0, 0)
		end, 3.2)
		for _, foot in feet.feet do
			T.equal(foot.planted, true)
			assert((foot.position - hips).Magnitude < 0.95, "foot left behind")
			assert(math.abs(foot.pitch) < 0.05, "foot not flat")
		end
	end)

	T.it("steps round when the body turns on the spot, one foot at a time", function()
		local feet = Gait.new(V(0, 0, 0), 0)
		for frame = 1, 120 do
			local yaw = math.min(frame / 60, 1) * math.pi / 2
			local body = { hips = V(0, 0, 0), forward = yaw, velocity = V(0, 0, 0), travelled = 0 }
			Gait.step(feet, body, DT, same)
			assert(feet.feet[1].planted or feet.feet[2].planted, "both feet up")
		end
		for _, foot in feet.feet do
			assert(math.abs(Gait.turnBetween(foot.yaw, math.pi / 2)) < math.rad(50), "foot not turned")
		end
	end)

	T.it("keeps up with sudden changes of direction", function()
		local report = walk(function(t: number)
			return if math.floor(t * 2) % 2 == 0 then V(0, 0, -16) else V(16, 0, 0)
		end, 6)
		T.near(report.slip, 0, 1e-6)
		assert(report.reach < REACH, `reach {report.reach}`)
	end)

	-- CombatService: LEG_CENTRE is 1.9 below the root (1.1 above the ground), and
	-- LEG_REACH plus the validator's tolerance allow 2.4 studs around it.
	T.it("keeps running legs where the server accepts hits on them", function()
		local furthest = 0
		for _, speed in { 8, 16, 22, 26 } do
			local hips, feet = V(0, 0, 0), Gait.new(V(0, 0, 0), 0)
			for _ = 1, 300 do
				local v = V(0, 0, -speed)
				hips += v * DT
				Gait.step(feet, { hips = hips, forward = 0, velocity = v, travelled = speed * DT }, DT, same)
				for _, foot in feet.feet do
					furthest =
						math.max(furthest, (foot.position + V(0, 0.25, 0) - hips - V(0, 1.1, 0)).Magnitude)
				end
			end
		end
		assert(furthest < 2.4, `a foot gets {furthest} studs away`)
	end)

	T.it("turns the hips into the movement, and backs up without spinning round", function()
		local turn, backwards = Gait.hipTurn(math.rad(45), false)
		T.near(turn, math.rad(45), 1e-6)
		T.equal(backwards, false)
		turn, backwards = Gait.hipTurn(math.rad(180), false)
		T.near(turn, 0, 1e-6)
		T.equal(backwards, true)
		turn = Gait.hipTurn(math.rad(135), false)
		T.near(turn, math.rad(-45), 1e-6)
	end)
end)

return T.finish()
