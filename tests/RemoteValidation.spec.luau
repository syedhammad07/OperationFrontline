--!strict
-- Exploit tests for every client-to-server remote (GDD M3 done-when: "exploit
-- tests on remotes fail as they should"). Each remote's arguments go through
-- Validate before a handler sees them; here every handler's validator is fed
-- wrong types, NaN, infinity, huge values, oversized and padded tables,
-- tables with metatables and over-long strings, and must refuse all of them.

local roblox = require("@lune/roblox")
local Validate = require("../src/shared/Net/Validate")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new
local part = roblox.Instance.new("Part")
local NAN = 0 / 0
local INF = math.huge

local up = V(0, 1, 0)
local GOOD_FIRE = { 5, V(1, 2, 3), { up }, 1.8e9 }
local GOOD_HIT = { 5, 1, part, V(1, 2, 3) }

local function withArg(args: { any }, index: number, value: any): { any }
	local copy = table.clone(args)
	copy[index] = value
	return copy
end

local function call(fn: (...any) -> any, args: { any }): any
	return fn(table.unpack(args, 1, 4))
end

local junk: { any } = { nil, true, "x", {}, NAN, INF, -INF, 2 ^ 60, part }

T.describe("Melee", function()
	T.it("accepts a blow with a direction, made one stud long", function()
		local action, direction = Validate.melee("Swing", V(0, 0, -40))
		T.equal(action, "Swing")
		T.equal((direction :: any).Magnitude > 0.999 and (direction :: any).Magnitude < 1.001, true)
		T.equal((Validate.melee("Throw", up)), "Throw")
	end)

	T.it("accepts the actions that have no direction, and drops any sent", function()
		for _, name in { "Draw", "Stow", "Drop" } do
			local action, direction = Validate.melee(name, up)
			T.equal(action, name)
			T.equal(direction, nil)
		end
	end)

	T.it("refuses unknown actions and bad directions", function()
		for _, bad in { "Kill", "", "swing", 5, true, {}, part } :: { any } do
			T.equal((Validate.melee(bad, up)), nil)
		end
		for _, bad in { V(NAN, 0, 0), V(INF, 0, 0), V(0, 0, 0), "up", 3, {} } :: { any } do
			T.equal((Validate.melee("Swing", bad)), nil)
		end
		T.equal((Validate.melee("Swing", nil)), nil)
	end)
end)

T.describe("Fire", function()
	T.it("accepts a normal shot and a shotgun's 8 pellets", function()
		T.equal(call(Validate.fire, GOOD_FIRE) ~= nil, true)
		local pellets = {}
		for index = 1, 8 do
			pellets[index] = up
		end
		T.equal(call(Validate.fire, withArg(GOOD_FIRE, 3, pellets)) ~= nil, true)
	end)

	T.it("refuses a bad shot id", function()
		for _, bad in { 0, -1, 1.5, NAN, INF, 2 ^ 40, "5", nil } do
			T.equal(call(Validate.fire, withArg(GOOD_FIRE, 1, bad)), nil)
		end
	end)

	T.it("refuses a bad origin", function()
		for _, bad in { V(NAN, 0, 0), V(INF, 0, 0), V(1e7, 0, 0), "here", 3 } do
			T.equal(call(Validate.fire, withArg(GOOD_FIRE, 2, bad)), nil)
		end
	end)

	T.it("refuses bad direction lists", function()
		local tooMany = {}
		for index = 1, Validate.MAX_PELLETS + 1 do
			tooMany[index] = up
		end
		local holey = { up, nil, up } :: any
		local keyed = { up, extra = up } :: any
		local withMeta = setmetatable({ up }, { __index = function() end })
		local badItems = { { V(NAN, 0, 0) }, { "up" }, { up, 7 } }
		for _, bad in { {}, tooMany, holey, keyed, withMeta, up, "up", nil } do
			T.equal(call(Validate.fire, withArg(GOOD_FIRE, 3, bad)), nil)
		end
		for _, bad in badItems do
			T.equal(call(Validate.fire, withArg(GOOD_FIRE, 3, bad)), nil)
		end
	end)

	T.it("refuses a bad timestamp", function()
		for _, bad in { NAN, INF, -INF, -1, "now", nil } do
			T.equal(call(Validate.fire, withArg(GOOD_FIRE, 4, bad)), nil)
		end
	end)
end)

T.describe("Hit", function()
	T.it("accepts a normal hit", function()
		local payload = call(Validate.hit, GOOD_HIT)
		T.equal(payload ~= nil, true)
		T.equal(payload.pellet, 1)
	end)

	T.it("refuses a bad pellet index", function()
		for _, bad in { 0, Validate.MAX_PELLETS + 1, 1.5, NAN, "1", nil } do
			T.equal(call(Validate.hit, withArg(GOOD_HIT, 2, bad)), nil)
		end
	end)

	T.it("refuses anything but an instance as the part", function()
		for _, bad in { "Head", {}, 1, V(0, 0, 0), nil } do
			T.equal(call(Validate.hit, withArg(GOOD_HIT, 3, bad)), nil)
		end
	end)

	T.it("refuses a bad hit position", function()
		for _, bad in { V(NAN, 0, 0), V(0, -INF, 0), V(0, 0, 2e5), "there", nil } do
			T.equal(call(Validate.hit, withArg(GOOD_HIT, 4, bad)), nil)
		end
	end)
end)

T.describe("Small remotes", function()
	T.it("Reload takes only start or cancel", function()
		T.equal(Validate.reload("start"), "start")
		T.equal(Validate.reload("cancel"), "cancel")
		for _, bad in junk do
			T.equal(Validate.reload(bad), nil)
		end
	end)

	T.it("EquipSlot takes a slot name and a whole sequence number", function()
		T.equal(Validate.equip("Primary", 3) ~= nil, true)
		for _, bad in junk do
			T.equal(Validate.equip(bad, 3), nil)
			T.equal(Validate.equip("Primary", bad), nil)
		end
		T.equal(Validate.equip("Primary", -1), nil)
		T.equal(Validate.equip("Primary", 1.5), nil)
	end)

	T.it("ChooseWeapon takes a slot and a short plain weapon id", function()
		T.equal(Validate.chooseWeapon("Primary", "Vexa9") ~= nil, true)
		T.equal(Validate.chooseWeapon("Primary", string.rep("a", 41)), nil)
		T.equal(Validate.chooseWeapon("Primary", "bad id!"), nil)
		T.equal(Validate.chooseWeapon("Melee", "Vexa9"), nil)
		for _, bad in junk do
			if typeof(bad) ~= "string" then -- "x" is a well-formed id; the service rejects unknown ids
				T.equal(Validate.chooseWeapon("Primary", bad), nil)
			end
			T.equal(Validate.chooseWeapon(bad, "Vexa9"), nil)
		end
	end)

	T.it("MapVote takes a whole number from 1 to 3", function()
		T.equal(Validate.vote(2), 2)
		T.equal(Validate.vote(Validate.MAX_VOTE_CHOICES), Validate.MAX_VOTE_CHOICES)
		for _, bad in { 0, Validate.MAX_VOTE_CHOICES + 1, 1.5, NAN, INF, "2", true, nil } do
			T.equal(Validate.vote(bad), nil)
		end
	end)
end)

T.describe("Validate.chooseAttachments", function()
	T.it("accepts a weapon id and up to five attachment ids, or none", function()
		local id, list = Validate.chooseAttachments("WardenM5", { "RedDot", "Suppressor" })
		T.equal(id, "WardenM5")
		T.equal(#(list :: { string }), 2)
		local _, empty = Validate.chooseAttachments("WardenM5", {})
		T.equal(#(empty :: { string }), 0)
	end)

	T.it("refuses wrong types, long or odd strings, padded and oversized lists", function()
		local bad: { { any } } = {
			{ 5, {} },
			{ "", {} },
			{ string.rep("A", 41), {} },
			{ "Warden M5", {} },
			{ "WardenM5", "RedDot" },
			{ "WardenM5", { 1 } },
			{ "WardenM5", { "Red Dot" } },
			{ "WardenM5", { string.rep("A", 25) } },
			{ "WardenM5", { "A", "B", "C", "D", "E", "F" } },
			{ "WardenM5", { [1] = "A", [3] = "C" } },
			{ "WardenM5", { x = "A" } },
			{ "WardenM5", setmetatable({}, {}) },
		}
		for _, args in bad do
			local id, list = Validate.chooseAttachments(args[1], args[2])
			T.equal(id, nil)
			T.equal(list, nil)
		end
	end)
end)

return T.finish()
