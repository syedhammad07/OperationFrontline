--!strict
-- Recoil: a fixed, learnable pattern that moves the aim point, then recovers
-- after the player stops firing (GDD, Weapon framework > Mechanics).

local Recoil = require("../src/shared/Combat/Recoil")
local Registry = require("../src/shared/Weapons/Registry")
local WeaponConfig = require("../src/shared/Weapons/WeaponConfig")
local T = require("./lib/TestKit")

local WARDEN = (Registry.get("WardenM5") :: WeaponConfig.Config).recoil

local function spray(
	profile: WeaponConfig.RecoilProfile,
	shots: number,
	aim: number,
	crouched: boolean
): Recoil.State
	local state = Recoil.new()
	for index = 1, shots do
		state = Recoil.kick(state, profile, index * 0.08, aim, crouched)
	end
	return state
end

T.describe("Recoil.kick", function()
	T.it("is the same pattern every time (learnable)", function()
		local a, b = spray(WARDEN, 12, 0, false), spray(WARDEN, 12, 0, false)
		T.equal(a.pitch, b.pitch)
		T.equal(a.yaw, b.yaw)
	end)

	T.it("climbs by the vertical value per shot and drifts by the horizontal list", function()
		local state = spray(WARDEN, 3, 0, false)
		T.near(state.pitch, 3 * 0.55, 1e-9)
		T.near(state.yaw, 0.1 + 0.15 - 0.05, 1e-9)
	end)

	T.it("repeats the horizontal list after it runs out", function()
		local nine = spray(WARDEN, 9, 0, false)
		local sumOfList = 0
		for _, value in WARDEN.horizontalDegrees do
			sumOfList += value
		end
		T.near(nine.yaw, sumOfList + WARDEN.horizontalDegrees[1], 1e-9)
	end)

	T.it("aiming and crouching scale recoil down", function()
		local hip = spray(WARDEN, 5, 0, false)
		local aimed = spray(WARDEN, 5, 1, false)
		local both = spray(WARDEN, 5, 1, true)
		T.near(aimed.pitch, hip.pitch * 0.7, 1e-9)
		T.near(both.pitch, hip.pitch * 0.7 * 0.85, 1e-9)
	end)

	T.it("half-way into aiming gives half the reduction", function()
		T.near(spray(WARDEN, 4, 0.5, false).pitch, spray(WARDEN, 4, 0, false).pitch * 0.85, 1e-9)
	end)
end)

T.describe("Recoil.recover", function()
	T.it("waits for the recovery delay, then returns towards zero", function()
		local state = spray(WARDEN, 10, 0, false) -- last shot at 0.8
		local before = state.pitch
		local waiting = Recoil.recover(state, WARDEN, 0.8 + 0.1, 0.1)
		T.equal(waiting.pitch, before)
		local recovering = Recoil.recover(state, WARDEN, 0.8 + 0.12 + 0.1, 0.1)
		T.equal(recovering.pitch < before, true)
	end)

	T.it("reaches exactly zero and restarts the pattern", function()
		local state = spray(WARDEN, 10, 0, false)
		local done = Recoil.recover(state, WARDEN, 10, 9)
		T.equal(done.pitch, 0)
		T.equal(done.yaw, 0)
		T.equal(done.shotIndex, 0)
	end)

	T.it("recovers the same amount at 30 fps and 144 fps", function()
		local function after(fps: number): number
			local state = spray(WARDEN, 10, 0, false)
			local now = 0.8
			for _ = 1, math.floor(0.5 * fps + 0.5) do -- 0.5 s is whole frames at 30 and 144
				now += 1 / fps
				state = Recoil.recover(state, WARDEN, now, 1 / fps)
			end
			return state.pitch
		end
		T.near(after(30), after(144), 1e-6)
	end)
end)

return T.finish()
