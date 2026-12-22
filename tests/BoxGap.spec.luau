--!strict
-- BoxGap: how far a line runs before it enters a box (window openings, for the
-- third-person camera and the killcam).

local T = require("./lib/TestKit")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local V = roblox.Vector3.new
local source = fs.readFile("src/shared/Math/BoxGap.luau")
local BoxGap = luau.load(luau.compile(source), {
	debugName = "BoxGap",
	environment = { math = math } :: any,
})() :: any

local PANE = V(4, 5.4, 0.2)

T.describe("BoxGap", function()
	T.it("stops a margin before the glass, from either side", function()
		T.near(BoxGap.share(V(0, 5, 0), V(0, 0, 10), V(0, 5, 5), PANE, 0.4), 0.45, 1e-6)
		T.near(BoxGap.share(V(0, 5, 10), V(0, 0, -10), V(0, 5, 5), PANE, 0.4), 0.45, 1e-6)
	end)
	T.it("stops a slanting line", function()
		T.near(BoxGap.share(V(-2, 5, 0), V(4, 1, 8), V(0, 5, 4), PANE, 0.4), 3.5 / 8, 1e-6)
	end)
	T.it("is clear beside, above, behind and beyond the glass", function()
		T.near(BoxGap.share(V(3, 5, 0), V(0, 0, 10), V(0, 5, 5), PANE, 0.4), 1, 1e-6)
		T.near(BoxGap.share(V(0, 9, 0), V(0, 0, 10), V(0, 5, 5), PANE, 0.4), 1, 1e-6)
		T.near(BoxGap.share(V(0, 5, 0), V(0, 0, 10), V(0, 5, -5), PANE, 0.4), 1, 1e-6)
		T.near(BoxGap.share(V(0, 5, 0), V(0, 0, 10), V(0, 5, 12), PANE, 0.4), 1, 1e-6)
	end)
	T.it("stays put when it starts in the opening", function()
		T.near(BoxGap.share(V(0, 5, 5), V(0, 0, 10), V(0, 5, 5), PANE, 0.4), 0, 1e-6)
	end)
end)

return T.finish()
