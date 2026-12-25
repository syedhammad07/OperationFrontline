--!strict
-- Cross-module checks for the weapon roster: adding a data file must not leave
-- another module behind. Every weapon in the registry needs a first-person
-- model, an id the weapon-choice remote accepts, and a slot the picker shows.
-- Lune tests can't open the client, so this is where a forgotten model shows up.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Attachments = require("../src/shared/Weapons/Attachments")
local Registry = require("../src/shared/Weapons/Registry")
local Validate = require("../src/shared/Net/Validate")
local T = require("./lib/TestKit")

local loaded: { [string]: any } = {}
local loadClientModule: (name: string) -> any
-- Loads a gun-drawing module, and the ones it requires from beside itself.
function loadClientModule(name: string): any
	if loaded[name] then
		return loaded[name]
	end
	local path = `src/client/Weapons/{name}.luau`
	-- luau.load copies the environment's own keys, so list the globals it needs.
	local env = {
		Vector3 = roblox.Vector3,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		table = table,
		string = string,
		math = math,
		ipairs = ipairs,
		next = next,
		error = error,
		script = { Parent = setmetatable({}, {
			__index = function(_, key)
				return key
			end,
		}) },
		require = loadClientModule,
	}
	loaded[name] = luau.load(fs.readFile(path), { debugName = path, environment = env })()
	return loaded[name]
end

local PlaceholderModels = loadClientModule("PlaceholderModels")
local GunDetail = loadClientModule("GunDetail")
local GunParts = loadClientModule("GunParts")
local GunSights = loadClientModule("GunSights")
local MIN_FIRST_PERSON_PIECES = 25
local MAX_FIRST_PERSON_PIECES = 125 -- one gun on screen
local MAX_WORLD_PIECES = 36 -- a dozen soldiers carry one each

local function countPieces(pieces: { any }, firstPerson: boolean): number
	local count = 0
	for _, piece in pieces do
		if firstPerson or not (piece.fine or piece.arm) then
			count += 1
		end
	end
	return count
end

T.describe("Gun models", function()
	T.it("builds every gun in detail, within the part budget", function()
		for _, config in Registry.all() do
			local pieces = GunDetail.build(config.id, PlaceholderModels.get(config.id), {})
			local full, world = countPieces(pieces, true), countPieces(pieces, false)
			if
				full < MIN_FIRST_PERSON_PIECES
				or full > MAX_FIRST_PERSON_PIECES
				or world > MAX_WORLD_PIECES
			then
				error(`{config.id}: {full} pieces in first person, {world} in the world`)
			end
		end
	end)

	T.it("keeps the sight picture open: nothing but the post near the line of sight", function()
		for _, config in Registry.all() do
			local spec = PlaceholderModels.get(config.id)
			if GunDetail.isScoped(spec, {}) then
				continue
			end
			local line = -spec.adsHold.Position.Y
			for _, piece in GunDetail.build(config.id, spec, {}) do
				local centre = piece.cframe.Position
				local ignored = piece.name == "OpticGlass" or piece.name == "OpticDot" or piece.arm
				-- Hollow housings are looked through, if the hole is round the line.
				local opening = GunParts.OPENING[piece.shape]
				if opening and math.abs(centre.X) < 0.01 and math.abs(centre.Y - line) < 0.03 then
					if piece.size.Y * opening < 0.16 then
						error(`{config.id}: the hole through {piece.name} is too small to aim through`)
					end
					continue
				end
				local crosses = math.abs(centre.X) < piece.size.X / 2 + 0.01
					and centre.Y + piece.size.Y / 2 > line + 0.02
					and centre.Y - piece.size.Y / 2 < line + 0.05
				if crosses and not ignored then
					error(`{config.id}: {piece.name} blocks the sights`)
				end
				if string.find(piece.name, "FrontPost") and piece.size.X > 0.02 then
					error(`{config.id}: the front post is wide enough to hide a target`)
				end
			end
		end
	end)

	T.it("shows fitted attachments, and looks through magnified optics", function()
		local spec = PlaceholderModels.get("WardenM5")
		local function has(fitted: { [string]: boolean }, name: string): boolean
			for _, piece in GunDetail.build("WardenM5", spec, fitted) do
				if piece.name == name then
					return true
				end
			end
			return false
		end
		T.equal(has({}, "Suppressor"), false)
		T.equal(has({ Suppressor = true }, "Suppressor"), true)
		T.equal(has({ VerticalGrip = true }, "Foregrip"), true)
		T.equal(has({ RedDot = true }, "OpticDot"), true)
		T.equal(has({ RedDot = true }, "FrontPost"), false)
		T.equal(has({ Scope4x = true }, "ScopeObjective"), true)
		T.equal(has({ Scope4x = true }, "OpticDot"), false) -- it replaces the gun's own sight
		T.equal(GunDetail.isScoped(spec, { Scope4x = true }), true)
		T.equal(GunDetail.isScoped(spec, { RedDot = true }), false)
		T.equal(GunDetail.isScoped(PlaceholderModels.get("Halberd338"), {}), true)
	end)

	T.it("changes how the gun looks with every attachment that is a part", function()
		local missing = {}
		for _, config in Registry.all() do
			local spec = PlaceholderModels.get(config.id)
			local plain = GunDetail.build(config.id, spec, {})
			local own = GunSights.optic(spec.look, {})
			for slot, list in Attachments.allowedFor(config) do
				for _, attachment in list do
					local id = attachment.id
					local same = slot == "Optic" and GunSights.optic(spec.look, { [id] = true }) == own
					local fitted = GunDetail.build(config.id, spec, { [id] = true })
					local changed = #fitted ~= #plain or #GunDetail.added(config.id, spec, id) > 0
					if not changed and not same and slot ~= "Ammo" then
						table.insert(missing, `{config.id} {id}`)
					end
				end
			end
		end
		T.equal(table.concat(missing, ", "), "")
	end)

	T.it("keeps the flash at the end of a longer or shorter barrel", function()
		for _, config in Registry.all() do
			local plain = PlaceholderModels.get(config.id)
			for _, attachment in Attachments.allowedFor(config).Barrel or {} do
				local spec = GunDetail.refit(plain, { [attachment.id] = true })
				local tip = math.huge
				for _, item in spec.parts do
					if string.find(item.name, "Barrel") or item.name == "Slide" then
						tip = math.min(tip, item.offset.Z - item.size.Z / 2)
					end
				end
				if math.abs(tip - spec.muzzle.Z) > 0.13 then
					error(`{config.id} with {attachment.id}: muzzle {spec.muzzle.Z}, barrel ends at {tip}`)
				end
			end
		end
	end)

	T.it("gives every gun its own look", function()
		local seen: { [string]: string } = {}
		for _, config in Registry.all() do
			local look = PlaceholderModels.get(config.id).look
			local traits = {}
			for _, trait in { "receiver", "handguard", "stock", "optic", "muzzle" } do
				table.insert(traits, tostring(look[trait]))
			end
			for extra in look.extras or {} do
				table.insert(traits, extra)
			end
			table.sort(traits)
			local signature = table.concat(traits, " ")
			if seen[signature] then
				error(`{config.id} and {seen[signature]} are built alike: {signature}`)
			end
			seen[signature] = config.id
		end
	end)

	T.it("puts the flash at the end of the barrel", function()
		for _, config in Registry.all() do
			local spec = PlaceholderModels.get(config.id)
			for _, item in spec.parts do
				if item.name == "Barrel" or item.name == "RightBarrel" or item.name == "Slide" then
					local tip = item.offset.Z - item.size.Z / 2
					local gap = math.abs(tip - spec.muzzle.Z)
					if gap > 0.12 then
						error(`{config.id}: the muzzle is {gap} studs from the barrel's end`)
					end
				end
			end
		end
	end)

	T.it("aims through a sight on most guns, and a scope on every long-range one", function()
		local optics = 0
		for _, config in Registry.all() do
			local spec = PlaceholderModels.get(config.id)
			if spec.look.optic then
				optics += 1
			end
			if config.class == "Sniper" or config.class == "Marksman" then
				T.equal(GunDetail.isScoped(spec, {}), true)
			end
		end
		T.equal(optics >= 12, true)
	end)

	T.it("gives every gun with a magazine one that moves on its own", function()
		for _, config in Registry.all() do
			local spec = PlaceholderModels.get(config.id)
			local planned, moving = false, false
			for _, item in spec.parts do
				planned = planned or string.find(item.name, "Magazine") ~= nil
			end
			for _, piece in GunDetail.build(config.id, spec, {}) do
				moving = moving or piece.group == "Magazine"
			end
			T.equal(moving, planned)
		end
	end)
end)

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
