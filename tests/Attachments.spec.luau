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

T.describe("Legal builds on every weapon", function()
	-- With seven slots the full set of builds runs to millions, so this checks
	-- every single attachment and every pair on every gun, plus a fixed sample
	-- of full five-attachment builds. Every build the rules accept must pass
	-- the weapon validator, so no build can break a weapon's role or crash the
	-- server's rebuild; every refusal must come from a cross-item rule.
	local function check(base: WeaponConfig.Config, ids: { string }): boolean
		local config, problem = Attachments.build(base, ids)
		if not config then
			local text = tostring(problem)
			local crossItem = string.find(text, "also takes", 1, true)
				or string.find(text, "can't be fitted with", 1, true)
				or string.find(text, "needs a suppressor", 1, true)
			if not crossItem then
				error(`{base.id} + {table.concat(ids, ",")}: {text}`)
			end
			return false
		end
		local problems = WeaponConfig.validate(config)
		if #problems > 0 then
			error(`{base.id} + {table.concat(ids, ",")}: {problems[1]}`)
		end
		return true
	end

	local function flatten(base: WeaponConfig.Config): { Attachments.Attachment }
		local list = {}
		for _, slot in Attachments.SLOTS do
			for _, attachment in Attachments.allowedFor(base)[slot] or {} do
				table.insert(list, attachment)
			end
		end
		return list
	end

	T.it("builds and validates every single attachment and every pair", function()
		local builds = 0
		for _, base in Registry.all() do
			local options = flatten(base)
			for i, a in options do
				if check(base, { a.id }) then
					builds += 1
				end
				for j = i + 1, #options do
					local b = options[j]
					if a.slot ~= b.slot and check(base, { a.id, b.id }) then
						builds += 1
					end
				end
			end
		end
		T.equal(builds > 3000, true)
	end)

	T.it("builds and validates a fixed sample of five-attachment builds", function()
		-- Lune has no Random: a small fixed-seed generator keeps the sample stable.
		local seed = 5
		local random = {
			NextInteger = function(_, low: number, high: number): number
				seed = (seed * 1103515245 + 12345) % 2147483648
				return low + seed % (high - low + 1)
			end,
		}
		local builds = 0
		for _, base in Registry.all() do
			local allowed = Attachments.allowedFor(base)
			for _ = 1, 400 do
				local slots = table.clone(Attachments.SLOTS)
				local ids: { string } = {}
				while #ids < Attachments.MAX_GAMEPLAY and #slots > 0 do
					local slot = table.remove(slots, random:NextInteger(1, #slots)) :: Attachments.Slot
					local options = allowed[slot]
					if options then
						table.insert(ids, options[random:NextInteger(1, #options)].id)
					end
				end
				if check(base, ids) then
					builds += 1
				end
			end
		end
		T.equal(builds > 4000, true)
	end)

	T.it("lets every gun take at least one attachment in four or more slots", function()
		for _, base in Registry.all() do
			local slots = 0
			for _ in Attachments.allowedFor(base) do
				slots += 1
			end
			if slots < 4 then
				error(`{base.id} only has {slots} usable slots`)
			end
		end
	end)
end)

T.describe("Fit rules (docs/M5_DESIGN.md)", function()
	local function gun(id: string): WeaponConfig.Config
		return Registry.get(id) :: WeaponConfig.Config
	end
	local function problem(id: string, ids: { string }): string?
		local _, reason = Attachments.build(gun(id), ids)
		return reason
	end

	T.it("keeps gun-only items on their guns", function()
		T.equal(problem("KiteB9", { "Bullpup15x" }), nil)
		T.equal(problem("KR7", { "Bullpup15x" }) ~= nil, true)
		T.equal(problem("HornetMP", { "PistolStock" }), nil)
		T.equal(problem("Mag44", { "PistolStock" }) ~= nil, true)
		T.equal(problem("Twinbore10", { "SawnOff" }), nil)
		T.equal(problem("Raptor12", { "SawnOff" }) ~= nil, true)
	end)

	T.it("refuses slots a gun doesn't have", function()
		T.equal(problem("KiteB9", { "HeavyStock" }) ~= nil, true)
		T.equal(problem("Twinbore10", { "ExtendedMag" }) ~= nil, true)
		T.equal(problem("HornetMP", { "LongBarrel" }) ~= nil, true)
	end)

	T.it("lets the integral suppressor take the muzzle slot too", function()
		T.equal(problem("Vexa9", { "IntegralSuppressor" }), nil)
		T.equal(problem("Vexa9", { "IntegralSuppressor", "FlashHider" }) ~= nil, true)
	end)

	T.it("refuses a drum magazine with a light stock", function()
		T.equal(problem("KR7", { "DrumMag", "HeavyStock" }), nil)
		T.equal(problem("KR7", { "DrumMag", "LightStock" }) ~= nil, true)
	end)

	T.it("only allows subsonic rounds with a suppressor", function()
		T.equal(problem("WardenM5", { "Subsonic" }) ~= nil, true)
		T.equal(problem("WardenM5", { "Subsonic", "Suppressor" }), nil)
		T.equal(problem("Vexa9", { "Subsonic", "IntegralSuppressor" }), nil)
	end)

	T.it("keeps shotgun ammo on shotguns and bullet ammo off them", function()
		T.equal(problem("WardenM5", { "Slug" }) ~= nil, true)
		T.equal(problem("Breaker12", { "HollowPoint" }) ~= nil, true)
	end)
end)

T.describe("Ammo", function()
	local BREAKER = Registry.get("Breaker12") :: WeaponConfig.Config

	T.it("turns a shotgun into a single slug with no pellet cone", function()
		local config = build(BREAKER, { "Slug" })
		T.equal(config.pellets, 1)
		T.equal(config.pelletSpreadDegrees, nil)
		T.near(config.damage.maxDamage, BREAKER.damage.maxDamage * 5.5, 1e-9)
		T.equal(#WeaponConfig.validate(config), 0)
	end)

	T.it("gives birdshot twelve weaker pellets in a wider cone", function()
		local config = build(BREAKER, { "Birdshot" })
		T.equal(config.pellets, 12)
		T.near(config.damage.maxDamage, BREAKER.damage.maxDamage * 0.55, 1e-9)
		T.equal((config.pelletSpreadDegrees :: number) > (BREAKER.pelletSpreadDegrees :: number), true)
	end)

	T.it("tightens the cone with a choke", function()
		local config = build(BREAKER, { "Choke" })
		T.near(config.pelletSpreadDegrees :: number, (BREAKER.pelletSpreadDegrees :: number) * 0.75, 1e-9)
	end)

	T.it("trades range for damage with hollow points", function()
		local config = build(WARDEN, { "HollowPoint" })
		T.near(config.damage.maxDamage, WARDEN.damage.maxDamage * 1.08, 1e-9)
		T.near(config.damage.falloffStart, WARDEN.damage.falloffStart * 0.85, 1e-9)
	end)

	T.it("caps damage however the ammo is combined", function()
		local cap = Attachments.CAPS.damage
		T.equal(cap.max <= 10, true)
		T.equal(cap.min >= -10, true)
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
