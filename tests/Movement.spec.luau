--!strict
-- Movement rules from the GDD movement table, tested on the pure state machine.
-- Every rule is checked by stepping simulated time, so no Roblox is needed.

local MovementConfig = require("../src/shared/Movement/MovementConfig")
local MovementState = require("../src/shared/Movement/MovementState")
local T = require("./lib/TestKit")

type Input = MovementState.Input

local CONFIG = MovementConfig
local RIFLE: MovementState.WeaponHandling =
	{ moveSpeedMultiplier = 1.0, adsMoveSpeed = 10, sprintToFireSeconds = 0.22 }
local PISTOL: MovementState.WeaponHandling =
	{ moveSpeedMultiplier = 1.05, adsMoveSpeed = 11, sprintToFireSeconds = 0.12 }

local function input(overrides: { [string]: any }?): Input
	local base: Input = {
		moveMagnitude = 1,
		sprintHeld = false,
		sprintPressed = false,
		crouchActive = false,
		crouchPressed = false,
		jumpPressed = false,
		grounded = true,
		aiming = false,
	}
	if overrides then
		for key, value in overrides do
			(base :: any)[key] = value
		end
	end
	return base
end

-- Steps the machine for `seconds` at a fixed frame time with the same input.
-- Edge inputs (presses) only fire on the first frame.
local function run(
	state: MovementState.State,
	seconds: number,
	dt: number,
	inp: Input,
	weapon: MovementState.WeaponHandling?
)
	local out: MovementState.Output
	local frames = math.max(1, math.round(seconds / dt))
	local current = inp
	for _ = 1, frames do
		state, out = MovementState.step(state, current, weapon or RIFLE, CONFIG, dt)
		current = table.clone(current)
		current.sprintPressed = false
		current.crouchPressed = false
		current.jumpPressed = false
	end
	return state, out :: MovementState.Output
end

local DT = 1 / 60

T.describe("walking and weapon weight", function()
	T.it("settles at 16 studs/s with a rifle and 16.8 with a pistol", function()
		local _, out = run(MovementState.new(), 1, DT, input())
		T.near(out.speed, 16, 0.01)
		local _, outPistol = run(MovementState.new(), 1, DT, input(), PISTOL)
		T.near(outPistol.speed, 16.8, 0.01)
	end)

	T.it("blends speed changes instead of snapping (95% within 0.15 s)", function()
		local state = run(MovementState.new(), 1, DT, input())
		local _, first = MovementState.step(state, input({ sprintHeld = true }), RIFLE, CONFIG, DT)
		T.equal(first.speed < 22 and first.speed > 16, true)
		local _, settled = run(state, 0.15, DT, input({ sprintHeld = true }))
		T.equal(settled.speed > 16 + (22 - 16) * 0.94, true)
	end)

	T.it("uses the weapon's aiming speed while aiming", function()
		local _, out = run(MovementState.new(), 1, DT, input({ aiming = true }))
		T.near(out.speed, 10, 0.01)
	end)

	T.it("stands still with no movement input", function()
		local _, out = run(MovementState.new(), 1, DT, input({ moveMagnitude = 0 }))
		T.near(out.speed, 0, 0.01)
	end)
end)

T.describe("crouch and sprint", function()
	T.it("crouches at 8 studs/s", function()
		local _, out = run(MovementState.new(), 1, DT, input({ crouchActive = true }))
		T.equal(out.stance, "Crouch")
		T.near(out.speed, 8, 0.01)
	end)

	T.it("sprints at 22 studs/s and cannot fire while sprinting", function()
		local state, out = run(MovementState.new(), 1, DT, input({ sprintHeld = true }))
		T.equal(out.stance, "Sprint")
		T.near(out.speed, 22, 0.01)
		T.equal(MovementState.canFire(state, RIFLE, CONFIG), false)
	end)

	T.it("aiming cancels sprint", function()
		local _, out = run(MovementState.new(), 1, DT, input({ sprintHeld = true, aiming = true }))
		T.equal(out.stance, "Walk")
	end)

	T.it("needs most of the stick to sprint", function()
		local _, out = run(MovementState.new(), 1, DT, input({ sprintHeld = true, moveMagnitude = 0.3 }))
		T.equal(out.stance, "Walk")
	end)

	T.it("applies the weapon's sprint-to-fire delay after sprint ends", function()
		local state = run(MovementState.new(), 1, DT, input({ sprintHeld = true }))
		state = run(state, DT, DT, input())
		T.equal(MovementState.canFire(state, RIFLE, CONFIG), false)
		state = run(state, 0.25, DT, input())
		T.equal(MovementState.canFire(state, RIFLE, CONFIG), true)
	end)
end)

T.describe("tactical sprint", function()
	local function startTactical(): MovementState.State
		local state = run(MovementState.new(), 0.5, DT, input({ sprintHeld = true }))
		-- double-tap: release, then press again within the window
		state = run(state, 0.1, DT, input({ sprintHeld = false }))
		state = run(state, DT, DT, input({ sprintHeld = true, sprintPressed = true }))
		return state
	end

	T.it("starts on a double-tap and runs at 26 studs/s", function()
		local _, out = run(startTactical(), 0.5, DT, input({ sprintHeld = true }))
		T.equal(out.stance, "TacticalSprint")
		T.near(out.speed, 26, 0.05)
	end)

	T.it("lasts 3 s, then drops to normal sprint", function()
		local state = startTactical()
		local _, before = run(state, 2.9, DT, input({ sprintHeld = true }))
		T.equal(before.stance, "TacticalSprint")
		local _, after = run(state, 3.1, DT, input({ sprintHeld = true }))
		T.equal(after.stance, "Sprint")
	end)

	T.it("cannot restart until it has recharged for 6 s", function()
		local state = run(startTactical(), 3.1, DT, input({ sprintHeld = true }))
		state = run(state, 0.1, DT, input())
		local early = run(state, DT, DT, input({ sprintHeld = true, sprintPressed = true }))
		early = run(early, 0.1, DT, input({ sprintHeld = false }))
		early = run(early, DT, DT, input({ sprintHeld = true, sprintPressed = true }))
		local _, earlyOut = run(early, 0.2, DT, input({ sprintHeld = true }))
		T.equal(earlyOut.stance, "Sprint")

		local rested = run(state, 6.1, DT, input())
		rested = run(rested, DT, DT, input({ sprintHeld = true, sprintPressed = true }))
		rested = run(rested, 0.1, DT, input({ sprintHeld = false }))
		rested = run(rested, DT, DT, input({ sprintHeld = true, sprintPressed = true }))
		local _, restedOut = run(rested, 0.2, DT, input({ sprintHeld = true }))
		T.equal(restedOut.stance, "TacticalSprint")
	end)

	T.it("keeps the longer sprint-to-fire delay when the charge ran out mid-sprint", function()
		-- Review finding: tactical sprint -> sprint (charge gone) -> stop used to
		-- forget the tactical part and apply only the normal 0.22 s delay.
		local state = run(startTactical(), 3.2, DT, input({ sprintHeld = true }))
		T.equal(state.stance, "Sprint")
		state = run(state, 0.25, DT, input()) -- 0.25 s after stopping
		T.equal(MovementState.canFire(state, RIFLE, CONFIG), false) -- needs 0.22 * 1.5 = 0.33 s
		state = run(state, 0.1, DT, input())
		T.equal(MovementState.canFire(state, RIFLE, CONFIG), true)
	end)
end)

T.describe("slide", function()
	local function startSlide(): (MovementState.State, MovementState.Output)
		local state = run(MovementState.new(), 1, DT, input({ sprintHeld = true }))
		return MovementState.step(
			state,
			input({ sprintHeld = true, crouchActive = true, crouchPressed = true }),
			RIFLE,
			CONFIG,
			DT
		)
	end

	T.it("starts at 30 studs/s when crouching from a sprint", function()
		local _, out = startSlide()
		T.equal(out.stance, "Slide")
		T.near(out.speed, 30, 0.5)
	end)

	T.it("slows to 14 over 0.7 s, then becomes a crouch", function()
		local state = startSlide()
		local _, mid = run(state, 0.35, DT, input({ crouchActive = true }))
		T.near(mid.speed, 22, 0.5)
		local _, done = run(state, 0.75, DT, input({ crouchActive = true }))
		T.equal(done.stance, "Crouch")
	end)

	T.it("allows firing only in the last 0.3 s", function()
		local state = startSlide()
		local early = run(state, 0.2, DT, input({ crouchActive = true }))
		T.equal(MovementState.canFire(early, RIFLE, CONFIG), false)
		local late = run(state, 0.5, DT, input({ crouchActive = true }))
		T.equal(MovementState.canFire(late, RIFLE, CONFIG), true)
	end)

	T.it("has a 1 s cooldown after it ends", function()
		local state = startSlide()
		state = run(state, 0.8, DT, input({ crouchActive = false, sprintHeld = true }))
		local _, again = MovementState.step(
			state,
			input({ sprintHeld = true, crouchActive = true, crouchPressed = true }),
			RIFLE,
			CONFIG,
			DT
		)
		T.equal(again.stance, "Crouch")
		state = run(state, 1.1, DT, input({ sprintHeld = true }))
		local _, later = MovementState.step(
			state,
			input({ sprintHeld = true, crouchActive = true, crouchPressed = true }),
			RIFLE,
			CONFIG,
			DT
		)
		T.equal(later.stance, "Slide")
	end)
end)

T.describe("jumping and landing", function()
	T.it("asks for a jump on press, then blocks hopping for 0.4 s", function()
		local state, out =
			MovementState.step(MovementState.new(), input({ jumpPressed = true }), RIFLE, CONFIG, DT)
		T.equal(out.wantsJump, true)
		state = run(state, 0.3, DT, input({ grounded = false }))
		state = run(state, DT, DT, input())
		local _, hop = MovementState.step(state, input({ jumpPressed = true }), RIFLE, CONFIG, DT)
		T.equal(hop.wantsJump, false)
		state = run(state, 0.15, DT, input())
		local _, ok = MovementState.step(state, input({ jumpPressed = true }), RIFLE, CONFIG, DT)
		T.equal(ok.wantsJump, true)
	end)

	T.it("reports the landing and slows the player for 0.25 s", function()
		local state = run(MovementState.new(), 1, DT, input())
		state = run(state, 0.5, DT, input({ grounded = false }))
		local landed, out = MovementState.step(state, input(), RIFLE, CONFIG, DT)
		T.equal(out.landed, true)
		local _, slowed = run(landed, 0.1, DT, input())
		T.equal(slowed.speed < 16 * 0.75, true)
		local _, recovered = run(landed, 0.5, DT, input())
		T.near(recovered.speed, 16, 0.1)
	end)

	T.it("ignores a single frame of 'not grounded' (no landing, slide continues)", function()
		local state = run(MovementState.new(), 1, DT, input({ sprintHeld = true }))
		state = MovementState.step(
			state,
			input({ sprintHeld = true, crouchActive = true, crouchPressed = true }),
			RIFLE,
			CONFIG,
			DT
		)
		state = run(state, 0.1, DT, input({ crouchActive = true }))
		local blip =
			MovementState.step(state, input({ crouchActive = true, grounded = false }), RIFLE, CONFIG, DT)
		T.equal(blip.stance, "Slide")
		local _, after = MovementState.step(blip, input({ crouchActive = true }), RIFLE, CONFIG, DT)
		T.equal(after.stance, "Slide")
		T.equal(after.landed, false)
	end)

	T.it("still treats a real fall (longer than the grace window) as airborne", function()
		local state = run(MovementState.new(), 1, DT, input())
		local _, falling = run(state, 0.2, DT, input({ grounded = false }))
		T.equal(falling.stance, "Air")
	end)

	T.it("a real jump leaves the ground at once, with no grace window", function()
		local state =
			MovementState.step(MovementState.new(), input({ jumpPressed = true }), RIFLE, CONFIG, DT)
		local _, up = MovementState.step(state, input({ grounded = false }), RIFLE, CONFIG, DT)
		T.equal(up.stance, "Air")
	end)
end)

T.describe("frame-rate independence", function()
	T.it("gives the same result at 30 fps and 120 fps", function()
		local scenarios: { Input } = {
			input({ sprintHeld = true }),
			input({ crouchActive = true }),
			input({ aiming = true }),
		}
		for _, scenario in scenarios do
			local _, slow = run(MovementState.new(), 0.1, 1 / 30, scenario)
			local _, fast = run(MovementState.new(), 0.1, 1 / 120, scenario)
			T.near(slow.speed, fast.speed, 0.05)
		end
	end)

	T.it("ends a slide at the same moment at 30 fps and 120 fps", function()
		for _, dt in { 1 / 30, 1 / 120 } do
			local state = run(MovementState.new(), 1, dt, input({ sprintHeld = true }))
			state = MovementState.step(
				state,
				input({ sprintHeld = true, crouchActive = true, crouchPressed = true }),
				RIFLE,
				CONFIG,
				dt
			)
			local _, before = run(state, 0.65, dt, input({ crouchActive = true }))
			local _, after = run(state, 0.75, dt, input({ crouchActive = true }))
			T.equal(before.stance, "Slide")
			T.equal(after.stance, "Crouch")
		end
	end)
end)

return T.finish()
