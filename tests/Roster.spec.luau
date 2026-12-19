--!strict
-- Cross-module checks for the weapon roster: adding a data file must not leave
-- another module behind. Every weapon in the registry needs a first-person
-- model, an id the weapon-choice remote accepts, and a slot the picker shows.
-- Lune tests can't open the client, so this is where a forgotten model shows up.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Registry = require("../src/shared/Weapons/Registry")
local Validate = require("../src/shared/Net/Validate")
local T = require("./lib/TestKit")

local function loadClientModule(path: string): any
	-- luau.load copies the environment's own keys, so list the globals it needs.
	local env = {
		Vector3 = roblox.Vector3,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		table = table,
		error = error,
	}
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

local PlaceholderModels = loadClientModule("src/client/Weapons/PlaceholderModels.luau")

T.describe("Roster consistency", function()
	T.it("gives every registered weapon a first-person model", function()
		local modelled: { [string]: boolean } = {}
		for _, id in PlaceholderModels.ids() do
			modelled[id] = true
		end
		for _, config in Registry.all() do
			T.equal(modelled[config.id], true)
		end
	end)

	T.it("uses ids the weapon-choice remote accepts, in the slot the weapon belongs to", function()
		for _, config in Registry.all() do
			local slot, id = Validate.chooseWeapon(config.slot, config.id)
			T.equal(slot, config.slot)
			T.equal(id, config.id)
		end
	end)

	T.it("offers seventeen primaries and three sidearms (launch roster plus M5)", function()
		local primaries, secondaries = 0, 0
		for _, config in Registry.all() do
			if config.slot == "Primary" then
				primaries += 1
			else
				secondaries += 1
			end
		end
		T.equal(primaries, 17)
		T.equal(secondaries, 3)
	end)
end)

return T.finish()
