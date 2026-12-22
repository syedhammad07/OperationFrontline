--!strict
-- SphereGap: how far a line runs before it enters a ball (tree crowns, for the
-- third-person camera and the killcam).

local T = require("./lib/TestKit")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local V = roblox.Vector3.new
local source = fs.readFile("src/shared/Math/SphereGap.luau")
local SphereGap = luau.load(luau.compile(source), {
	debugName = "SphereGap",
	environment = { math = math } :: any,
})() :: any

T.describe("SphereGap", function()
	T.it("stops where the line enters the ball", function()
		T.near(SphereGap.share(V(0, 0, 0), V(0, 0, 10), V(0, 0, 8), 3), 0.5, 1e-6)
	end)
	T.it("is clear when the line passes beside the ball", function()
		T.near(SphereGap.share(V(0, 0, 0), V(0, 0, 10), V(4, 0, 8), 3), 1, 1e-6)
	end)
	T.it("is clear when the ball is behind the start or past the end", function()
		T.near(SphereGap.share(V(0, 0, 0), V(0, 0, 10), V(0, 0, -8), 3), 1, 1e-6)
		T.near(SphereGap.share(V(0, 0, 0), V(0, 0, 10), V(0, 0, 20), 3), 1, 1e-6)
	end)
	T.it("is clear when the line starts inside the ball or has no length", function()
		T.near(SphereGap.share(V(0, 0, 0), V(0, 0, 10), V(0, 0, 1), 3), 1, 1e-6)
		T.near(SphereGap.share(V(0, 0, 0), V(0, 0, 0), V(0, 0, 8), 3), 1, 1e-6)
	end)
end)

return T.finish()
