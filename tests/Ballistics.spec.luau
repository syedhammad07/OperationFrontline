--!strict
-- Ballistics: simulated bullets with muzzle velocity and gravity drop (GDD,
-- Weapon framework > Mechanics). Uses Lune's Roblox Vector3, the same type the
-- game passes in.

local roblox = require("@lune/roblox")
local Ballistics = require("../src/shared/Combat/Ballistics")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new
local GRAVITY = V(0, -196.2, 0) -- Roblox's default Workspace.Gravity
local ORIGIN = V(0, 10, 0)

T.describe("Ballistics.positionAt", function()
	T.it("travels in a straight line plus gravity drop", function()
		local velocity = V(0, 0, -2600)
		local p = Ballistics.positionAt(ORIGIN, velocity, GRAVITY, 0.5)
		T.near(p.Z, -1300, 1e-6)
		T.near(p.Y, 10 - 0.5 * 196.2 * 0.25, 1e-4)
		T.near(p.X, 0, 1e-9)
	end)
end)

T.describe("Ballistics.dropAt", function()
	T.it("is tiny at close range and large at sniper range", function()
		T.near(Ballistics.dropAt(25, 2600, 196.2), 0.5 * 196.2 * (25 / 2600) ^ 2, 1e-9)
		T.equal(Ballistics.dropAt(25, 2600, 196.2) < 0.01, true)
		T.equal(Ballistics.dropAt(600, 1300, 196.2) > 20, true)
	end)
end)

T.describe("Ballistics.pathError", function()
	local direction = V(0.6, 0, -0.8)
	local speed = 2600
	local velocity = direction * speed

	T.it("is near zero for a point the bullet really passes through", function()
		local truePoint = Ballistics.positionAt(ORIGIN, velocity, GRAVITY, 0.3)
		local err, t, along = Ballistics.pathError(ORIGIN, direction, speed, GRAVITY, truePoint)
		T.near(err, 0, 1e-3)
		T.near(t, 0.3, 1e-4)
		T.near(along, 0.3 * speed, 0.5)
	end)

	T.it("reports the miss distance for a point off the path", function()
		local truePoint = Ballistics.positionAt(ORIGIN, velocity, GRAVITY, 0.1)
		local err =
			Ballistics.pathError(ORIGIN, direction, speed, GRAVITY, truePoint + V(0, 0, 0) + V(0, 4, 0))
		T.near(err, 4, 0.05)
	end)

	T.it("reports negative flight time for a point behind the muzzle", function()
		local _, t = Ballistics.pathError(ORIGIN, direction, speed, GRAVITY, ORIGIN - direction * 50)
		T.equal(t < 0, true)
	end)
end)

return T.finish()
