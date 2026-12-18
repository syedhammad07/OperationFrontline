--!strict
-- Field of view settings (GDD, Camera): 70 default, 60–100 allowed,
-- and aiming zoom is a multiplier on the player's chosen field of view.

local FieldOfView = require("../src/shared/Camera/FieldOfView")
local T = require("./lib/TestKit")

T.describe("FieldOfView", function()
	T.it("defaults to 70", function()
		T.equal(FieldOfView.DEFAULT, 70)
	end)

	T.it("clamps choices to 60–100", function()
		T.equal(FieldOfView.clamp(40), 60)
		T.equal(FieldOfView.clamp(85), 85)
		T.equal(FieldOfView.clamp(130), 100)
	end)

	T.it("falls back to the default for NaN or infinite input", function()
		T.equal(FieldOfView.clamp(0 / 0), 70)
		T.equal(FieldOfView.clamp(math.huge), 70)
	end)

	T.it("applies aiming zoom as a multiplier on the chosen value", function()
		T.near(FieldOfView.aiming(90, 0.8), 72, 1e-9)
		T.near(FieldOfView.aiming(200, 0.8), 80, 1e-9)
	end)

	T.it("rejects a zoom multiplier outside (0, 1]", function()
		T.throws(function()
			FieldOfView.aiming(70, 0)
		end)
		T.throws(function()
			FieldOfView.aiming(70, 1.5)
		end)
	end)
end)

return T.finish()
