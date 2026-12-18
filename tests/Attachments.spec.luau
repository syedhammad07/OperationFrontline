--!strict
-- Attachments (GDD, Weapon framework > Attachments): the server rebuilds a
-- weapon's final stats from the chosen attachments, percentages add up, each
-- stat is capped, at most five gameplay attachments, one per slot, and no
-- combination produces a weapon the validator would refuse.

local Attachments = require("../src/shared/Weapons/Attachments")
local Registry = require("../src/shared/Weapons/Registry")
local WeaponConfig = require("../src/shared/Weapons/WeaponConfig")
local T = require("./lib/TestKit")

local WARDEN = Registry.get("WardenM5") :: WeaponConfig.Config
local VEXA = Registry.get("Vexa9") :: WeaponConfig.Config

local function build(base: WeaponConfig.Config, ids: { string }): WeaponConfig.Config
	local config, problem = Attachments.build(base, ids)
	if not config then
		error(`build failed: {problem}`)
	end
	return config
end

T.describe("Attachment catalog", function()
	T.it("has unique ids, known slots and every slot the GDD lists", function()
		local seen: { [string]: boolean } = {}
		local slots: { [string]: number } = {}
		for _, attachment in Attachments.all() do
			T.equal(seen[attachment.id], nil)
			seen[attachment.id] = true
			T.equal(table.find(Attachments.SLOTS, attachment.slot) ~= nil, true)
			slots[attachment.slot] = (slots[attachment.slot] or 0) + 1
		end
		for _, slot in Attachments.SLOTS do
			T.equal((slots[slot] or 0) >= 2, true)
		end
	end)

	T.it("uses ids the attachment remote accepts", function()
		for _, attachment in Attachments.all() do
			T.equal(string.match(attachment.id, "^[%w_]+$") ~= nil, true)
			T.equal(#attachment.id <= Attachments.MAX_ID_LENGTH, true)
		end
	end)
end)

T.describe("Attachments.build", function()
	T.it("returns the base stats under the same id when nothing is fitted", function()
		local config = build(WARDEN, {})
		T.equal(config.id, WARDEN.id)
		T.equal(config.adsSeconds, WARDEN.adsSeconds)
		T.equal(config.magazineSize, WARDEN.magazineSize)
		T.equal(#WeaponConfig.validate(config), 0)
	end)

	T.it("adds percentages before applying them (long barrel + 4x scope on ADS time)", function()
		local barrel = Attachments.get("LongBarrel")
		local scope = Attachments.get("Scope4x")
		assert(barrel and scope)
		local percent = (barrel.mods.adsTime or 0) + (scope.mods.adsTime or 0)
		local config = build(WARDEN, { "LongBarrel", "Scope4x" })
		T.near(config.adsSeconds, WARDEN.adsSeconds * (1 + percent / 100), 1e-9)
	end)

	T.it("caps a stat however many attachments push it", function()
		local config = build(WARDEN, { "NoStock", "ShortBarrel" })
		local cap = Attachments.CAPS.moveSpeed
		T.equal(config.moveSpeedMultiplier <= WARDEN.moveSpeedMultiplier * (1 + cap.max / 100) + 1e-9, true)
	end)

	T.it("uses the optic's zoom instead of iron sights", function()
		T.equal(build(WARDEN, { "Scope4x" }).adsZoom, (Attachments.get("Scope4x") :: any).zoom)
	end)

	T.it("lets the suppressor hide the shooter and cut damage range by 15%", function()
		local config = build(WARDEN, { "Suppressor" })
		T.equal(config.suppressed, true)
		T.near(config.damage.falloffStart, WARDEN.damage.falloffStart * 0.85, 1e-9)
		T.near(config.damage.falloffEnd, WARDEN.damage.falloffEnd * 0.85, 1e-9)
	end)

	T.it("rounds an extended magazine down to whole rounds", function()
		local config = build(WARDEN, { "ExtendedMag" })
		T.equal(config.magazineSize > WARDEN.magazineSize, true)
		T.equal(math.floor(config.magazineSize), config.magazineSize)
	end)

	T.it("records the fitted attachments and keeps the base weapon untouched", function()
		local config = build(WARDEN, { "Suppressor", "RedDot" })
		T.equal(#(config.attachments :: { string }), 2)
		T.equal(WARDEN.suppressed, nil)
		T.equal(WARDEN.attachments, nil)
	end)
end)

T.describe("Attachments.build refusals", function()
	local function refused(base: WeaponConfig.Config, ids: { string }): boolean
		local config = Attachments.build(base, ids)
		return config == nil
	end

	T.it("refuses an unknown attachment", function()
		T.equal(refused(WARDEN, { "LaserCannon" }), true)
	end)

	T.it("refuses two attachments in one slot", function()
		T.equal(refused(WARDEN, { "RedDot", "Holographic" }), true)
	end)

	T.it("refuses the same attachment twice", function()
		T.equal(refused(WARDEN, { "RedDot", "RedDot" }), true)
	end)

	T.it("refuses more than five gameplay attachments", function()
		T.equal(
			refused(
				WARDEN,
				{ "RedDot", "Compensator", "LongBarrel", "VerticalGrip", "LightStock", "ExtendedMag" }
			),
			true
		)
	end)

	T.it("refuses an attachment the weapon class can't take (8x scope on an SMG)", function()
		T.equal(refused(VEXA, { "Scope8x" }), true)
	end)

	T.it("refuses a magazine on the revolver and a stock on a pistol", function()
		local mag44 = Registry.get("Mag44") :: WeaponConfig.Config
		T.equal(refused(mag44, { "ExtendedMag" }), true)
		T.equal(refused(Registry.get("P9Service") :: WeaponConfig.Config, { "HeavyStock" }), true)
	end)
end)

T.describe("Every allowed combination on every weapon", function()
	-- Walks every legal build (one option or nothing per slot, at most five)
	-- and checks each against the weapon validator, so no build can break a
	-- weapon's role or crash the server's rebuild.
	local function each(base: WeaponConfig.Config, visit: (ids: { string }) -> ())
		local options = Attachments.allowedFor(base)
		local slots = Attachments.SLOTS
		local chosen: { string } = {}
		local function walk(index: number)
			if index > #slots then
				visit(table.clone(chosen))
				return
			end
			walk(index + 1) -- nothing in this slot
			if #chosen >= Attachments.MAX_GAMEPLAY then
				return
			end
			for _, attachment in options[slots[index]] or {} do
				table.insert(chosen, attachment.id)
				walk(index + 1)
				table.remove(chosen)
			end
		end
		walk(1)
	end

	T.it("builds and validates every combination", function()
		local builds = 0
		for _, base in Registry.all() do
			each(base, function(ids)
				local config, problem = Attachments.build(base, ids)
				if not config then
					error(`{base.id} + {table.concat(ids, ",")}: {problem}`)
				end
				local problems = WeaponConfig.validate(config)
				if #problems > 0 then
					error(`{base.id} + {table.concat(ids, ",")}: {problems[1]}`)
				end
				builds += 1
			end)
		end
		T.equal(builds > 1000, true)
	end)
end)

T.describe("Attachment lists over the network", function()
	T.it("round-trips through the attribute text form", function()
		local ids = { "RedDot", "Suppressor" }
		local decoded = Attachments.decode(Attachments.encode(ids))
		T.equal(#decoded, 2)
		T.equal(decoded[1], "RedDot")
		T.equal(decoded[2], "Suppressor")
		T.equal(#Attachments.decode(""), 0)
	end)

	T.it("reads a junk attribute as no attachments", function()
		T.equal(#Attachments.decode("Red Dot,,%%"), 0)
		T.equal(#Attachments.decode(string.rep("A,", 40)), 0)
	end)
end)

return T.finish()
