--!strict
-- M7 soldiers (docs/M7_LOOK_DESIGN.md): every look the server stores is a
-- valid one, a built-in beard never stacks with a beard accessory, the
-- profile keeps the look across a save, and the remote's payload is
-- shape-checked.

local Career = require("../src/shared/Progression/Career")
local Profile = require("../src/shared/Progression/Profile")
local Soldier = require("../src/shared/Cosmetics/Soldier")
local Validate = require("../src/shared/Net/Validate")
local T = require("./lib/TestKit")

-- Lune has no Roblox Random: a seeded stand-in with the two methods used.
local function fakeRng(seed: number): any
	local state = seed
	local function nextUnit(): number
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
	return {
		NextInteger = function(_, low: number, high: number): number
			return low + math.floor(nextUnit() * (high - low + 1))
		end,
		NextNumber = function(_): number
			return nextUnit()
		end,
	}
end

local function isValid(look: Soldier.Look): boolean
	for _, slot in Soldier.SLOTS do
		if not Soldier.option(slot, (look :: any)[slot]) then
			return false
		end
	end
	local face = Soldier.option("face", look.face) :: Soldier.Option
	if face.body ~= nil and face.body ~= look.body then
		return false
	end
	return not (face.beard and look.facialHair ~= "None")
end

T.describe("Soldier catalogue", function()
	T.it("has unique keys in every list and an asset for every face", function()
		for _, slot in Soldier.SLOTS do
			local seen = {}
			for _, option in Soldier.options(slot) do
				T.equal(seen[option.key], nil)
				seen[option.key] = true
			end
		end
		for _, face in Soldier.FACES do
			T.equal(typeof(face.assetId), "number")
		end
	end)

	T.it("offers both bodies at least two faces of their own", function()
		T.equal(#Soldier.facesFor("Man") >= 2, true)
		T.equal(#Soldier.facesFor("Woman") >= 2, true)
		for _, face in Soldier.facesFor("Woman") do
			T.equal(face.body == nil or face.body == "Woman", true)
		end
	end)

	T.it("lets every look go without hair or facial hair", function()
		T.equal(Soldier.option("hair", "None") ~= nil, true)
		T.equal(Soldier.option("facialHair", "None") ~= nil, true)
		T.equal(Soldier.assets(Soldier.sanitize({ hair = "None" })).hair, nil)
	end)

	T.it("defaults are valid looks", function()
		T.equal(isValid(Soldier.DEFAULT), true)
		T.equal(isValid(Soldier.WOMAN_DEFAULT), true)
	end)
end)

T.describe("Soldier.sanitize", function()
	T.it("turns anything into a valid look", function()
		for _, raw in { 5, "x", {}, { body = "Alien" }, { face = 12, hair = "Mohawk" } } :: { any } do
			T.equal(isValid(Soldier.sanitize(raw)), true)
		end
		T.equal(isValid(Soldier.sanitize(nil)), true)
	end)

	T.it("keeps every known choice", function()
		local look = Soldier.sanitize({
			body = "Man",
			face = "Scar",
			skin = "Dark",
			hair = "Samurai",
			facialHair = "Moustache",
			expression = "Grim",
		})
		T.equal(Soldier.key(look), "Man/Scar/Dark/Samurai/Moustache/Grim")
	end)

	T.it("gives a woman her default face when the face is a man's", function()
		local look = Soldier.sanitize({ body = "Woman", face = "Scar" })
		T.equal(look.face, "Woman")
		T.equal(look.hair, "Bob")
	end)

	T.it("drops a beard accessory on a face with a beard built in", function()
		local look = Soldier.sanitize({ face = "Daring", facialHair = "FullBeard" })
		T.equal(look.facialHair, "None")
		T.equal(Soldier.assets(look).facialHair, nil)
	end)

	T.it("uses the face's own expression for Natural, the chosen one otherwise", function()
		local natural = Soldier.assets(Soldier.sanitize({ face = "Scar", expression = "Face" }))
		T.equal(natural.mood, (Soldier.option("face", "Scar") :: Soldier.Option).mood)
		local chosen = Soldier.assets(Soldier.sanitize({ face = "Scar", expression = "Sad" }))
		T.equal(chosen.mood, (Soldier.option("expression", "Sad") :: Soldier.Option).assetId)
	end)
end)

T.describe("Soldier.random", function()
	T.it("only makes valid looks, of both bodies", function()
		local rng = fakeRng(7)
		local bodies: { [string]: boolean } = {}
		for _ = 1, 300 do
			local look = Soldier.random(rng)
			T.equal(isValid(look), true)
			bodies[look.body] = true
		end
		T.equal(bodies.Man, true)
		T.equal(bodies.Woman, true)
	end)
end)

T.describe("Career.equipSoldier and the profile", function()
	T.it("a new profile wears the default soldier", function()
		T.equal(Soldier.key(Profile.default().equipped.soldier), Soldier.key(Soldier.DEFAULT))
	end)

	T.it("equips a look and keeps it through a save and load", function()
		local updated = Career.equipSoldier(
			Profile.default(),
			{ body = "Woman", face = "ClassicFemale", hair = "Braided" }
		)
		assert(updated, "equip refused")
		local loaded = Profile.fromStored(Profile.toStored(updated))
		assert(loaded, "load failed")
		T.equal(loaded.equipped.soldier.face, "ClassicFemale")
		T.equal(loaded.equipped.soldier.hair, "Braided")
	end)

	T.it("returns nil when nothing changes", function()
		T.equal(Career.equipSoldier(Profile.default(), Soldier.DEFAULT), nil)
	end)

	T.it("reads an older profile without a soldier as the default", function()
		local stored = Profile.toStored(Profile.default())
		stored.equipped.soldier = nil
		local loaded = Profile.fromStored(stored)
		assert(loaded, "load failed")
		T.equal(Soldier.key(loaded.equipped.soldier), Soldier.key(Soldier.DEFAULT))
	end)

	T.it("reads a stored look with a removed option as that field's default", function()
		local stored = Profile.toStored(Profile.default())
		stored.equipped.soldier = { body = "Man", face = "Gone", hair = "Samurai" }
		local loaded = Profile.fromStored(stored)
		assert(loaded, "load failed")
		T.equal(loaded.equipped.soldier.face, "Man")
		T.equal(loaded.equipped.soldier.hair, "Samurai")
	end)
end)

T.describe("Validate.equipSoldier", function()
	T.it("accepts a table of slot words", function()
		local look = Validate.equipSoldier({ body = "Man", hair = "None" })
		assert(look, "refused")
		T.equal(look.hair, "None")
	end)

	T.it("refuses other shapes", function()
		for _, raw in
			{
				"Man",
				{ body = 5 },
				{ wings = "Big" },
				{ hair = "" },
				{ hair = string.rep("a", 40) },
				{ hair = "a b" },
				{ [1] = "Man" },
			} :: { any }
		do
			T.equal(Validate.equipSoldier(raw), nil)
		end
	end)
end)

return T.finish()
