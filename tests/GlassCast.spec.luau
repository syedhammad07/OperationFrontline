--!strict
-- GlassCast: a shot breaks every pane on its way, never one behind a wall.
-- The fake world keeps parts along the X axis.

local roblox = require("@lune/roblox")
local GlassCast = require("../src/shared/Combat/GlassCast")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new

local function world(panes: { any }, walls: { number }): any
	return {
		Raycast = function(_, from: any, reach: any, kind: any)
			local best: any = nil
			if kind == "panes" then
				for _, pane in panes do
					local on = pane.whole and pane.x > from.X and pane.x <= from.X + reach.X
					if on and (not best or pane.x < best.x) then
						best = pane
					end
				end
				return if best then { Instance = best, Position = V(best.x, 0, 0) } else nil
			end
			for _, x in walls do
				if x > from.X and x <= from.X + reach.X then
					return { Position = V(x, 0, 0) }
				end
			end
			return nil
		end,
	}
end

local function pane(x: number): any
	return { x = x, whole = true }
end

local function smash(target: any)
	target.whole = false
end

local function shoot(panes: { any }, walls: { number }, range: number): number
	return GlassCast.along(world(panes, walls), "panes", "solid", V(0, 0, 0), V(range, 0, 0), smash)
end

T.describe("GlassCast.along", function()
	T.it("breaks both windows of a room it goes through", function()
		local near, far = pane(10), pane(30)
		T.equal(shoot({ far, near }, {}, 100), 2)
		T.equal(near.whole or far.whole, false)
	end)
	T.it("leaves a pane behind a wall alone", function()
		local near, far = pane(10), pane(30)
		T.equal(shoot({ near, far }, { 20 }, 100), 1)
		T.equal(far.whole, true)
	end)
	T.it("leaves a pane out of range alone", function()
		local far = pane(30)
		T.equal(shoot({ far }, {}, 20), 0)
		T.equal(far.whole, true)
	end)
	T.it("stops if a pane will not go away", function()
		local stuck = pane(10)
		local calls = 0
		local count = GlassCast.along(
			world({ stuck }, {}),
			"panes",
			"solid",
			V(0, 0, 0),
			V(50, 0, 0),
			function()
				calls += 1
			end
		)
		T.equal(count, 1)
		T.equal(calls, 1)
	end)
	T.it("breaks no more than its limit", function()
		local many = {}
		for x = 1, 20 do
			table.insert(many, pane(x))
		end
		T.equal(shoot(many, {}, 100), GlassCast.MAX_PANES)
	end)
end)

T.describe("GlassCast.together", function()
	local function shelf()
		local parent = roblox.Instance.new("Model")
		local parts = {}
		for index, set in { 1, 1, 2, 0 } do
			local part = roblox.Instance.new("Part")
			if set > 0 then
				part:SetAttribute(GlassCast.SET, set)
			end
			part.Parent = parent
			parts[index] = part
		end
		return parts
	end
	T.it("takes a chair's back with its seat, and no other chair", function()
		T.equal(#GlassCast.together(shelf()[1]), 2)
		T.equal(#GlassCast.together(shelf()[3]), 1)
	end)
	T.it("takes a thing on its own alone", function()
		T.equal(#GlassCast.together(shelf()[4]), 1)
	end)
end)

return T.finish()
