--!strict
-- M9 cosmetics (docs/M9_ARSENAL.md): what every skin paints, what every hat is
-- made of, that each item can really be earned, and that a player who owns the
-- lot still has a profile that saves.

local Career = require("../src/shared/Progression/Career")
local Catalog = require("../src/shared/Cosmetics/Catalog")
local Headgear = require("../src/shared/Cosmetics/Headgear")
local Profile = require("../src/shared/Progression/Profile")
local Registry = require("../src/shared/Weapons/Registry")
local Rewards = require("../src/shared/Progression/Rewards")
local SkinPaint = require("../src/shared/Cosmetics/SkinPaint")
local T = require("./lib/TestKit")
local Validate = require("../src/shared/Net/Validate")
local Xp = require("../src/shared/Progression/Xp")

-- Roblox materials the skins may use: none of them needs an upload.
local MATERIALS = {
	"Basalt",
	"CorrodedMetal",
	"Concrete",
	"DiamondPlate",
	"Fabric",
	"Foil",
	"Granite",
	"Grass",
	"Ice",
	"Marble",
	"Metal",
	"Neon",
	"Pebble",
	"Rock",
	"SmoothPlastic",
	"Wood",
	"WoodPlanks",
}
local ROLES = { "body", "furniture", "metal" }
local MAX_HAT_PIECES = 16
local DATASTORE_LIMIT = 4194304

local function check(value: any, what: string?)
	if not value then
		error(`expected: {what or "a value"}`, 2)
	end
end

local function refute(value: any, what: string?)
	if value then
		error(`did not expect: {what or tostring(value)}`, 2)
	end
end

local function itemsOf(kind: string): { Catalog.Item }
	local list = {}
	for _, item in Catalog.all() do
		if item.kind == kind then
			table.insert(list, item)
		end
	end
	return list
end

local function isColour(rgb: { number }): boolean
	for channel = 1, 3 do
		local value = rgb[channel]
		if type(value) ~= "number" or value < 0 or value > 255 then
			return false
		end
	end
	return #rgb == 3
end

local function ownsEverything(): Profile.Profile
	return Profile.edit(Profile.default(), function(u)
		for _, item in Catalog.all() do
			if item.kind ~= "Skin" then
				table.insert(u.owned, Catalog.key(item.kind, item.id))
			end
		end
		for _, config in Registry.all() do
			table.insert(u.purchased, config.id)
			for _, item in itemsOf("Skin") do
				if item.source == "Challenge" then
					table.insert(u.owned, Catalog.key("Skin", item.id, config.id))
				end
			end
		end
		for _, item in itemsOf("Skin") do
			if item.source ~= "Challenge" then
				table.insert(u.owned, Catalog.key("Skin", item.id))
			end
		end
	end)
end

T.describe("Gun skins", function()
	T.it("use known patterns, built-in materials and real colours", function()
		for _, skin in itemsOf("Skin") do
			local finish = skin.finish
			if not finish then
				continue
			end
			check(table.find(Catalog.SKIN_PATTERNS, finish.pattern), `{skin.id} pattern`)
			for role, material in finish.materials or {} do
				check(table.find(ROLES, role), `{skin.id} role {role}`)
				check(table.find(MATERIALS, material), `{skin.id} material {material}`)
			end
			for _, tone in finish.tones or {} do
				check(isColour(tone), `{skin.id} tone`)
			end
			if finish.pattern == "Solid" then
				check(finish.materials, `{skin.id} is solid, so it needs a material`)
			else
				check(finish.tones and #finish.tones >= 2, `{skin.id} needs two tones`)
			end
		end
	end)

	T.it("paint every role at every place along a gun", function()
		for _, skin in itemsOf("Skin") do
			for _, role in ROLES do
				for step = -1, 11 do
					local rgb = SkinPaint.color(skin, role, "Receiver", step / 10)
					check(rgb and isColour(rgb), `{skin.id} {role} at {step / 10}`)
				end
			end
		end
	end)

	T.it("give the same piece the same colour every time", function()
		local camo = Catalog.get("Skin", "WoodlandCamo") :: Catalog.Item
		local first = SkinPaint.color(camo, "body", "Receiver", 0.4) :: { number }
		local again = SkinPaint.color(camo, "body", "Receiver", 0.4) :: { number }
		T.equal(table.concat(first, ","), table.concat(again, ","))
	end)

	T.it("fade from the first tone at the muzzle to the last at the stock", function()
		local fade = Catalog.get("Skin", "Prism") :: Catalog.Item
		local tones = (fade.finish :: any).tones
		local front = SkinPaint.color(fade, "body", "Barrel", 0) :: { number }
		local back = SkinPaint.color(fade, "body", "Stock", 1) :: { number }
		T.equal(table.concat(front, ","), table.concat(tones[1], ","))
		T.equal(table.concat(back, ","), table.concat(tones[#tones], ","))
	end)

	T.it("vary along the gun when they have a pattern", function()
		for _, skin in itemsOf("Skin") do
			if not skin.finish or skin.finish.pattern == "Solid" then
				continue
			end
			local seen: { [string]: boolean } = {}
			local count = 0
			for step = 0, 10 do
				local rgb = SkinPaint.color(skin, "body", "Receiver", step / 10) :: { number }
				local key = table.concat(rgb, ",")
				count += if seen[key] then 0 else 1
				seen[key] = true
			end
			check(count >= 2, `{skin.id} is one flat colour`)
		end
	end)
end)

T.describe("Outfits and headgear", function()
	T.it("use a rig and a style the game can draw", function()
		for _, outfit in itemsOf("Outfit") do
			check(outfit.style == nil or table.find(Catalog.RIGS, outfit.style), outfit.id)
			check(isColour(outfit.colors.shirt) and isColour(outfit.colors.pants), outfit.id)
		end
		local hats = itemsOf("Headgear")
		check(#hats >= 15, "a real choice of headgear")
		for _, hat in hats do
			check(Headgear.get(hat.style :: string), hat.id)
			check(isColour(hat.colors.main) and isColour(hat.colors.trim), hat.id)
		end
	end)

	T.it("offer every headgear style to players", function()
		for _, style in Headgear.STYLES do
			local found = false
			for _, hat in itemsOf("Headgear") do
				found = found or hat.style == style
			end
			check(found, `nothing uses {style}`)
		end
	end)

	T.it("keep hats few in parts and close to the head", function()
		for _, name in Headgear.STYLES do
			local style = Headgear.get(name) :: Headgear.Style
			check(#style.pieces <= MAX_HAT_PIECES, `{name} has {#style.pieces} parts`)
			for _, piece in style.pieces do
				for axis = 1, 3 do
					check(piece.size[axis] > 0, `{name} has a flat piece`)
					check(math.abs(piece.at[axis]) <= 1, `{name} floats off the head`)
				end
			end
		end
	end)

	T.it("hide a beard only when they hide the hair too", function()
		for _, name in Headgear.STYLES do
			local style = Headgear.get(name) :: Headgear.Style
			check(style.hidesHair or not style.hidesBeard, name)
		end
	end)

	T.it("can be put on when owned, taken off, and not otherwise", function()
		local fresh = Profile.default()
		T.equal(fresh.equipped.headgear, "")
		T.equal(Career.equipItem(fresh, "Headgear", "FieldCap"), nil)
		T.equal(Career.equipItem(fresh, "Headgear", "NoSuchHat"), nil)
		local owner = Profile.edit(fresh, function(u)
			table.insert(u.owned, "Headgear:FieldCap")
		end)
		local worn = Career.equipItem(owner, "Headgear", "FieldCap") :: Profile.Profile
		T.equal(worn.equipped.headgear, "FieldCap")
		T.equal((Profile.fromStored(Profile.toStored(worn)) :: Profile.Profile).equipped.headgear, "FieldCap")
		T.equal((Career.equipItem(worn, "Headgear", "") :: Profile.Profile).equipped.headgear, "")
	end)

	T.it("pass the server's request check, and junk does not", function()
		check(Validate.equipCosmetic("Headgear", "FieldCap"))
		check(Validate.equipCosmetic("Headgear", ""))
		refute(Validate.equipCosmetic("Headgear", "not a word!"))
		refute(Validate.equipCosmetic("Headgear", 5 :: any))
	end)
end)

T.describe("Earning cosmetics", function()
	T.it("gives every item a way to be earned that matches its source", function()
		local earned: { [string]: string } = {}
		for _, keys in Rewards.LEVEL_ITEMS do
			for _, key in keys do
				check(earned[key] == nil, `{key} is given twice`)
				earned[key] = "Level"
			end
		end
		for _, challenge in Rewards.CAREER do
			earned[Catalog.key((challenge.kind or "Outfit") :: any, challenge.item)] = "Challenge"
		end
		for _, challenge in Rewards.CAMO do
			earned[Catalog.key("Skin", challenge.item)] = "Challenge"
		end
		for _, item in Catalog.all() do
			local key = Catalog.key(item.kind, item.id)
			if item.source == "Level" or item.source == "Challenge" then
				check(earned[key] == item.source, key)
			else
				check(earned[key] == nil, `{key} is a {item.source} item`)
			end
		end
	end)

	T.it("gives a player past a level what was added to it since", function()
		local level = 30
		local xp = 0
		for step = 1, level - 1 do
			xp += Xp.requiredForLevel(step)
		end
		local veteran = Profile.edit(Profile.default(), function(u)
			u.xp = xp
			u.rewardedLevel = level
		end)
		local crates = veteran.crates
		local after = Career.finishMatch(
			veteran,
			{
				mode = "TeamDeathmatch",
				map = "ShahiChowk",
				result = "Loss",
				score = 0,
				kills = 0,
				deaths = 0,
				assists = 0,
				headshots = 0,
				secondsPlayed = 60,
				xp = 0,
				at = 1700000000,
			} :: any,
			{} :: any
		)
		check(table.find(after.owned, "Skin:Walnut"), "level 21 skin")
		check(table.find(after.owned, "Outfit:Breacher"), "level 23 outfit")
		refute(table.find(after.owned, "Skin:Prism"), "level 78 skin")
		check(after.crates <= crates + 1, "old levels pay no crates again")
	end)

	T.it("saves and loads a player who owns everything", function()
		local everything = ownsEverything()
		local loaded, problem = Profile.fromStored(Profile.toStored(everything))
		T.equal(problem, nil)
		T.equal(#(loaded :: Profile.Profile).owned, #everything.owned)
		local size = 0
		for _, key in everything.owned do
			size += #key + 3
		end
		check(size < DATASTORE_LIMIT / 10, `{size} bytes of cosmetics`)
	end)
end)

return T.finish()
