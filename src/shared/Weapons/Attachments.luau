--!strict
-- Weapon attachments (GDD, Weapon framework > Attachments; docs/M5_DESIGN.md).
-- Each attachment changes stats by percentages; the percentages of everything
-- fitted add up, each stat's total is capped, and the result is applied to the
-- weapon's base data. The server builds every player's final weapon here from
-- the ids they chose and never accepts stats from the client; the client runs
-- the same build so its prediction matches.
--
-- What can go on a gun is data, checked in this order:
--   1. the gun's blockedSlots (a revolver has no magazine);
--   2. `weapons`: only these guns (ignores the class list);
--   3. `classes`: only these classes (nil = every class);
--   4. `excludeWeapons`: never these guns;
-- and across the whole build:
--   5. at most one per slot and MAX_GAMEPLAY in all;
--   6. `blocksSlots`: this item also uses those slots;
--   7. `conflicts`: never together with these items;
--   8. `requiresAny`: only with at least one of these items.
-- docs/ATTACHMENT_FITS.md is generated from this file
-- (lune run scripts/attachment-table).
-- Unlock levels are weapon levels (Shared/Progression/Unlocks enforces them).
-- Grey-box numbers: tuned in play tests.

local WeaponConfig = require("./WeaponConfig")

local Attachments = {}

export type Slot = "Optic" | "Muzzle" | "Barrel" | "Underbarrel" | "Stock" | "Magazine" | "Ammo"
export type Stat =
	"adsTime"
	| "moveSpeed"
	| "recoilVertical"
	| "recoilSide"
	| "hipSpread"
	| "range"
	| "velocity"
	| "magazine"
	| "reload"
	| "damage"
	| "pelletSpread"

export type Attachment = {
	id: string,
	displayName: string,
	slot: Slot,
	unlockLevel: number, -- weapon level that unlocks it
	classes: { WeaponConfig.WeaponClass }?, -- nil: every class
	weapons: { string }?, -- only these weapon ids (overrides classes)
	excludeWeapons: { string }?, -- never these weapon ids
	blocksSlots: { Slot }?, -- also occupies these slots
	conflicts: { string }?, -- never fitted with these attachment ids
	requiresAny: { string }?, -- only fitted with at least one of these ids
	mods: { [Stat]: number }, -- percent; -10 means 10% less
	pellets: number?, -- ammo conversion: projectiles per shot
	pelletDamageScale: number?, -- ammo conversion: damage per projectile, times
	zoom: number?, -- optics: field-of-view multiplier while aiming
	suppressed: boolean?,
	laser: boolean?,
	scopeGlint: boolean?,
	flashHidden: boolean?,
}

Attachments.SLOTS = WeaponConfig.ATTACHMENT_SLOTS :: { Slot }
Attachments.MAX_GAMEPLAY = 5
Attachments.MAX_ID_LENGTH = 24
Attachments.MAX_WEAPON_LEVEL = 30

-- Lowest and highest total percent per stat, whatever is fitted.
Attachments.CAPS = table.freeze({
	adsTime = table.freeze({ min = -25, max = 40 }),
	moveSpeed = table.freeze({ min = -6, max = 5 }),
	recoilVertical = table.freeze({ min = -30, max = 25 }),
	recoilSide = table.freeze({ min = -30, max = 25 }),
	hipSpread = table.freeze({ min = -35, max = 15 }),
	range = table.freeze({ min = -25, max = 30 }),
	velocity = table.freeze({ min = -20, max = 30 }),
	magazine = table.freeze({ min = 0, max = 50 }),
	reload = table.freeze({ min = -20, max = 25 }),
	damage = table.freeze({ min = -10, max = 10 }),
	pelletSpread = table.freeze({ min = -35, max = 30 }),
})

local RIFLES_AND_UP: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "Marksman", "LMG", "Sniper" }
local LONG_GUNS: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "SMG", "Marksman", "LMG", "Sniper", "Shotgun" }
local NOT_SHOTGUN: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "SMG", "Marksman", "LMG", "Sniper", "Pistol" }
local RIFLES_AND_SMGS: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "SMG", "Marksman", "LMG", "Sniper" }
local PRECISION: { WeaponConfig.WeaponClass } = { "Sniper", "Marksman" }
local SHOTGUNS: { WeaponConfig.WeaponClass } = { "Shotgun" }
local SUPPRESSORS = { "Suppressor", "HeavySuppressor", "IntegralSuppressor" }

local CATALOG: { Attachment } = {
	-- Optics: more zoom, slower ADS; magnified scopes glint to enemies at range.
	{
		id = "MiniReflex",
		displayName = "Mini reflex",
		slot = "Optic",
		unlockLevel = 1,
		classes = { "Pistol", "SMG" },
		mods = {},
		zoom = 0.84,
	},
	{ id = "RedDot", displayName = "Red dot", slot = "Optic", unlockLevel = 2, mods = {}, zoom = 0.8 },
	{
		id = "Bullpup15x",
		displayName = "1.5x carry optic",
		slot = "Optic",
		unlockLevel = 3,
		weapons = { "KiteB9", "FalchionF7", "Sabre3", "Asp57", "Tandem12" },
		mods = { adsTime = 3 },
		zoom = 0.65,
	},
	{
		id = "Holographic",
		displayName = "Holographic",
		slot = "Optic",
		unlockLevel = 6,
		classes = LONG_GUNS,
		mods = { adsTime = 2 },
		zoom = 0.78,
	},
	{
		id = "HuntersScope",
		displayName = "Hunter's 3x",
		slot = "Optic",
		unlockLevel = 10,
		weapons = { "Drover44", "Mag44", "Coachman12", "Colossus50" },
		mods = { adsTime = 12 },
		zoom = 0.45,
	},
	{
		id = "Prism2x",
		displayName = "2x prism",
		slot = "Optic",
		unlockLevel = 12,
		classes = LONG_GUNS,
		mods = { adsTime = 8 },
		zoom = 0.55,
	},
	{
		id = "Scope4x",
		displayName = "4x combat scope",
		slot = "Optic",
		unlockLevel = 18,
		classes = RIFLES_AND_UP,
		mods = { adsTime = 15 },
		zoom = 0.32,
		scopeGlint = true,
	},
	{
		id = "Ranger3x",
		displayName = "3x ranger",
		slot = "Optic",
		unlockLevel = 20,
		classes = RIFLES_AND_UP,
		mods = { adsTime = 11 },
		zoom = 0.42,
	},
	{
		id = "Scope6x",
		displayName = "6x long-range scope",
		slot = "Optic",
		unlockLevel = 24,
		classes = { "Sniper", "Marksman", "LMG" },
		mods = { adsTime = 20 },
		zoom = 0.22,
		scopeGlint = true,
	},
	{
		id = "Scope8x",
		displayName = "8x sniper scope",
		slot = "Optic",
		unlockLevel = 1,
		classes = PRECISION,
		mods = { adsTime = 25 },
		zoom = 0.16,
		scopeGlint = true,
	},
	-- Muzzles: less recoil or flash; suppressors hide the shooter for range.
	{
		id = "FlashHider",
		displayName = "Flash hider",
		slot = "Muzzle",
		unlockLevel = 3,
		mods = { recoilSide = -8 },
		flashHidden = true,
	},
	{
		id = "Compensator",
		displayName = "Compensator",
		slot = "Muzzle",
		unlockLevel = 4,
		classes = NOT_SHOTGUN,
		mods = { recoilVertical = -12 },
	},
	{
		id = "Choke",
		displayName = "Choke",
		slot = "Muzzle",
		unlockLevel = 5,
		classes = SHOTGUNS,
		mods = { pelletSpread = -25 },
	},
	{
		id = "LinearComp",
		displayName = "Linear compensator",
		slot = "Muzzle",
		unlockLevel = 9,
		classes = NOT_SHOTGUN,
		mods = { recoilSide = -10, hipSpread = 5 },
	},
	{
		id = "MuzzleBrake",
		displayName = "Muzzle brake",
		slot = "Muzzle",
		unlockLevel = 10,
		classes = RIFLES_AND_SMGS,
		mods = { recoilSide = -15, recoilVertical = -5, adsTime = 3 },
	},
	{
		id = "Suppressor",
		displayName = "Suppressor",
		slot = "Muzzle",
		unlockLevel = 15,
		mods = { range = -15, recoilVertical = -5 },
		suppressed = true,
	},
	{
		id = "HeavySuppressor",
		displayName = "Heavy suppressor",
		slot = "Muzzle",
		unlockLevel = 26,
		classes = RIFLES_AND_UP,
		mods = { range = -25, velocity = -10, recoilVertical = -12, adsTime = 4 },
		suppressed = true,
		flashHidden = true,
	},
	-- Barrels: long and heavy trade handling for range and bullet speed.
	{
		id = "ShortBarrel",
		displayName = "Short barrel",
		slot = "Barrel",
		unlockLevel = 5,
		mods = { adsTime = -8, moveSpeed = 2, range = -12, velocity = -10, hipSpread = -10 },
	},
	{
		id = "LongBarrel",
		displayName = "Long barrel",
		slot = "Barrel",
		unlockLevel = 8,
		mods = { range = 18, velocity = 15, adsTime = 8, moveSpeed = -2 },
	},
	{
		id = "SawnOff",
		displayName = "Sawn-off barrel",
		slot = "Barrel",
		unlockLevel = 11,
		weapons = { "Breaker12", "Twinbore10", "Mauler8", "Coachman12" },
		mods = { adsTime = -15, moveSpeed = 3, range = -25, pelletSpread = 20 },
	},
	{
		id = "HeavyBarrel",
		displayName = "Heavy barrel",
		slot = "Barrel",
		unlockLevel = 14,
		classes = LONG_GUNS,
		mods = { range = 12, velocity = 10, recoilVertical = -10, adsTime = 12, moveSpeed = -4 },
	},
	{
		id = "IntegralSuppressor",
		displayName = "Integrally suppressed barrel",
		slot = "Barrel",
		unlockLevel = 17,
		classes = { "SMG", "Pistol" },
		blocksSlots = { "Muzzle" }, -- the suppressor is the barrel
		mods = { range = -20, velocity = -12, adsTime = 3 },
		suppressed = true,
		flashHidden = true,
	},
	{
		id = "MatchBarrel",
		displayName = "Match barrel",
		slot = "Barrel",
		unlockLevel = 21,
		classes = PRECISION,
		mods = { velocity = 25, range = 20, adsTime = 10, moveSpeed = -2 },
	},
	-- Underbarrel: grips steady recoil; the laser tightens hip fire.
	{
		id = "VerticalGrip",
		displayName = "Vertical grip",
		slot = "Underbarrel",
		unlockLevel = 3,
		classes = LONG_GUNS,
		mods = { recoilVertical = -12, adsTime = 4 },
	},
	{
		id = "StubbyGrip",
		displayName = "Stubby grip",
		slot = "Underbarrel",
		unlockLevel = 7,
		classes = LONG_GUNS,
		mods = { recoilVertical = -6, adsTime = -4 },
	},
	{
		id = "Laser",
		displayName = "Laser",
		slot = "Underbarrel",
		unlockLevel = 7,
		mods = { hipSpread = -25 },
		laser = true,
	},
	{
		id = "AngledGrip",
		displayName = "Angled grip",
		slot = "Underbarrel",
		unlockLevel = 9,
		classes = LONG_GUNS,
		mods = { recoilSide = -15, adsTime = 2 },
	},
	{
		id = "Bipod",
		displayName = "Bipod",
		slot = "Underbarrel",
		unlockLevel = 11,
		classes = { "AssaultRifle", "Marksman", "LMG", "Sniper" },
		mods = { recoilVertical = -10, recoilSide = -10, adsTime = 8, moveSpeed = -2 },
	},
	{
		id = "FoldingGrip",
		displayName = "Folding grip",
		slot = "Underbarrel",
		unlockLevel = 13,
		classes = { "AssaultRifle", "BurstRifle", "SMG" },
		mods = { recoilSide = -8, hipSpread = -8 },
	},
	{
		id = "Handstop",
		displayName = "Handstop",
		slot = "Underbarrel",
		unlockLevel = 19,
		classes = LONG_GUNS,
		mods = { adsTime = -6, recoilSide = 5 },
	},
	-- Stocks: light for handling, heavy for steadiness.
	{
		id = "LightStock",
		displayName = "Light stock",
		slot = "Stock",
		unlockLevel = 6,
		classes = LONG_GUNS,
		mods = { adsTime = -10, moveSpeed = 3, recoilVertical = 10 },
	},
	{
		id = "PistolStock",
		displayName = "Pistol stock",
		slot = "Stock",
		unlockLevel = 12,
		weapons = { "P9Service", "HornetMP", "Trident9", "Quill7" },
		mods = { recoilVertical = -15, hipSpread = -10, moveSpeed = -2, adsTime = 4 },
	},
	{
		id = "HeavyStock",
		displayName = "Heavy stock",
		slot = "Stock",
		unlockLevel = 13,
		classes = LONG_GUNS,
		mods = { recoilVertical = -12, recoilSide = -8, adsTime = 10, moveSpeed = -3 },
	},
	{
		id = "NoStock",
		displayName = "No stock",
		slot = "Stock",
		unlockLevel = 16,
		classes = LONG_GUNS,
		mods = { adsTime = -18, moveSpeed = 5, recoilVertical = 20, recoilSide = 20, hipSpread = 10 },
	},
	{
		id = "PrecisionStock",
		displayName = "Precision stock",
		slot = "Stock",
		unlockLevel = 22,
		classes = PRECISION,
		mods = { recoilVertical = -15, adsTime = 6 },
	},
	-- Magazines: more rounds for a slower reload, or a faster reload.
	{
		id = "QuickPull",
		displayName = "Quick-pull tab",
		slot = "Magazine",
		unlockLevel = 4,
		mods = { reload = -12 },
	},
	{
		id = "FastMag",
		displayName = "Fast magazine",
		slot = "Magazine",
		unlockLevel = 8,
		mods = { reload = -20 },
	},
	{
		id = "ExtendedMag",
		displayName = "Extended magazine",
		slot = "Magazine",
		unlockLevel = 10,
		mods = { magazine = 33, reload = 15 },
	},
	{
		id = "DrumMag",
		displayName = "Drum magazine",
		slot = "Magazine",
		unlockLevel = 25,
		classes = { "AssaultRifle", "SMG", "LMG" },
		-- These already have a drum, a pan, a tube or a side magazine.
		excludeWeapons = { "Rampart556", "Paxton08", "Barrow9", "Drumlin45", "Tansy40" },
		conflicts = { "LightStock" }, -- too front-heavy for a light stock
		mods = { magazine = 50, reload = 25, moveSpeed = -3, adsTime = 5 },
	},
	-- Ammo: changes the round itself.
	{
		id = "Birdshot",
		displayName = "Birdshot",
		slot = "Ammo",
		unlockLevel = 4,
		classes = SHOTGUNS,
		mods = { pelletSpread = 25 },
		pellets = 12,
		pelletDamageScale = 0.55,
	},
	{
		id = "Penetrator",
		displayName = "Penetrator rounds",
		slot = "Ammo",
		unlockLevel = 6,
		classes = NOT_SHOTGUN,
		mods = { velocity = 20, damage = -5 },
	},
	{
		id = "Slug",
		displayName = "Slug",
		slot = "Ammo",
		unlockLevel = 8,
		classes = SHOTGUNS,
		mods = { range = 30 },
		pellets = 1,
		pelletDamageScale = 5.5,
	},
	{
		id = "HollowPoint",
		displayName = "Hollow point",
		slot = "Ammo",
		unlockLevel = 10,
		classes = NOT_SHOTGUN,
		mods = { damage = 8, range = -15 },
	},
	{
		id = "Subsonic",
		displayName = "Subsonic rounds",
		slot = "Ammo",
		unlockLevel = 14,
		classes = NOT_SHOTGUN,
		requiresAny = SUPPRESSORS,
		mods = { velocity = -20, recoilVertical = -8 },
	},
	{
		id = "Flechette",
		displayName = "Flechette",
		slot = "Ammo",
		unlockLevel = 16,
		classes = SHOTGUNS,
		mods = { pelletSpread = -30, range = 15 },
		pelletDamageScale = 0.85,
	},
	{
		id = "Overpressure",
		displayName = "Overpressure rounds",
		slot = "Ammo",
		unlockLevel = 18,
		classes = NOT_SHOTGUN,
		mods = { velocity = 15, range = 10, recoilVertical = 10 },
	},
}

local byId: { [string]: Attachment } = {}
for _, attachment in CATALOG do
	assert(byId[attachment.id] == nil, `duplicate attachment id {attachment.id}`)
	assert(#attachment.id <= Attachments.MAX_ID_LENGTH, `attachment id {attachment.id} is too long`)
	assert(
		attachment.unlockLevel >= 1 and attachment.unlockLevel <= Attachments.MAX_WEAPON_LEVEL,
		`attachment {attachment.id} unlocks outside weapon levels 1-{Attachments.MAX_WEAPON_LEVEL}`
	)
	byId[attachment.id] = attachment
	-- Rule lists are shared between entries (LONG_GUNS and the like): freeze once.
	for _, list: any in { attachment.classes, attachment.weapons, attachment.excludeWeapons } do
		if not table.isfrozen(list) then
			table.freeze(list)
		end
	end
	for _, list: any in { attachment.blocksSlots, attachment.conflicts, attachment.requiresAny } do
		if not table.isfrozen(list) then
			table.freeze(list)
		end
	end
	table.freeze(attachment.mods)
	table.freeze(attachment)
end
-- Rules may only name attachments that exist.
for _, attachment in CATALOG do
	for _, other in attachment.conflicts or {} do
		assert(byId[other], `{attachment.id} conflicts with unknown attachment {other}`)
	end
	for _, other in attachment.requiresAny or {} do
		assert(byId[other], `{attachment.id} requires unknown attachment {other}`)
	end
end
table.freeze(CATALOG)

function Attachments.get(id: string): Attachment?
	return byId[id]
end

function Attachments.all(): { Attachment }
	return table.clone(CATALOG)
end

-- Why this attachment can't go on this gun at all, or nil if it can.
function Attachments.fitProblem(base: WeaponConfig.Config, attachment: Attachment): string?
	if base.blockedSlots and table.find(base.blockedSlots :: { string }, attachment.slot) then
		return `the {base.displayName} has no {attachment.slot} slot`
	end
	local weapons = attachment.weapons
	if weapons then
		if not table.find(weapons :: { string }, base.id) then
			return `{attachment.displayName} is made for other guns`
		end
	elseif attachment.classes and not table.find(attachment.classes :: { string }, base.class) then
		return `{attachment.displayName} doesn't fit a {base.class}`
	end
	if attachment.excludeWeapons and table.find(attachment.excludeWeapons :: { string }, base.id) then
		return `{attachment.displayName} doesn't fit the {base.displayName}`
	end
	return nil
end

function Attachments.fits(base: WeaponConfig.Config, attachment: Attachment): boolean
	return Attachments.fitProblem(base, attachment) == nil
end

-- What each slot can take on this weapon, in unlock order.
function Attachments.allowedFor(base: WeaponConfig.Config): { [Slot]: { Attachment } }
	local allowed: { [Slot]: { Attachment } } = {}
	for _, attachment in CATALOG do
		if Attachments.fits(base, attachment) then
			local list = allowed[attachment.slot] or {}
			table.insert(list, attachment)
			allowed[attachment.slot] = list
		end
	end
	for _, list in allowed do
		table.sort(list, function(a: Attachment, b: Attachment)
			if a.unlockLevel ~= b.unlockLevel then
				return a.unlockLevel < b.unlockLevel
			end
			return a.id < b.id
		end)
	end
	return allowed
end

local function totals(fitted: { Attachment }): { [Stat]: number }
	local sum: { [Stat]: number } = {}
	for _, attachment in fitted do
		for stat, percent in attachment.mods do
			sum[stat] = (sum[stat] or 0) + percent
		end
	end
	for stat, cap in Attachments.CAPS :: { [Stat]: { min: number, max: number } } do
		sum[stat] = math.clamp(sum[stat] or 0, cap.min, cap.max)
	end
	return sum
end

local function scaled(value: number, percent: number): number
	return value * (1 + percent / 100)
end

local function scaledList(values: { number }, percent: number): { number }
	local out = {}
	for index, value in values do
		out[index] = scaled(value, percent)
	end
	return out
end

-- The cross-item rules (6-8 in the header) over a build that already fits.
local function buildProblem(fitted: { Attachment }, usedSlots: { [string]: boolean }): string?
	local chosen: { [string]: boolean } = {}
	for _, attachment in fitted do
		chosen[attachment.id] = true
	end
	for _, attachment in fitted do
		for _, slot in attachment.blocksSlots or {} do
			if usedSlots[slot] then
				return `{attachment.displayName} also takes the {slot} slot`
			end
		end
		for _, other in attachment.conflicts or {} do
			if chosen[other] then
				return `{attachment.displayName} can't be fitted with {byId[other].displayName}`
			end
		end
		local needs = attachment.requiresAny
		if needs then
			local met = false
			for _, other in needs do
				met = met or chosen[other] == true
			end
			if not met then
				return `{attachment.displayName} needs a suppressor`
			end
		end
	end
	return nil
end

-- Checks the chosen ids against the rules; returns the attachments or a reason.
local function resolve(base: WeaponConfig.Config, ids: { string }): ({ Attachment }?, string?)
	if #ids > Attachments.MAX_GAMEPLAY then
		return nil, `at most {Attachments.MAX_GAMEPLAY} attachments`
	end
	local fitted: { Attachment } = {}
	local usedSlots: { [string]: boolean } = {}
	for _, id in ids do
		local attachment = byId[id]
		if not attachment then
			return nil, `unknown attachment {tostring(id)}`
		end
		if usedSlots[attachment.slot] then
			return nil, `two attachments in the {attachment.slot} slot`
		end
		local problem = Attachments.fitProblem(base, attachment)
		if problem then
			return nil, problem
		end
		usedSlots[attachment.slot] = true
		table.insert(fitted, attachment)
	end
	local problem = buildProblem(fitted, usedSlots)
	if problem then
		return nil, problem
	end
	return fitted, nil
end

local function applyFlags(config: any, fitted: { Attachment })
	local ids: { string } = {}
	for _, attachment in fitted do
		table.insert(ids, attachment.id)
		if attachment.zoom then
			config.adsZoom = attachment.zoom
		end
		config.suppressed = config.suppressed or attachment.suppressed
		config.laser = config.laser or attachment.laser
		config.scopeGlint = config.scopeGlint or attachment.scopeGlint
		config.flashHidden = config.flashHidden or attachment.flashHidden
	end
	table.sort(ids)
	config.attachments = ids
end

-- Ammo conversions: projectile count and per-projectile damage. Only guns that
-- already fire pellets are converted (the class lists keep it that way). A gun
-- left with one projectile has no pellet cone, as the validator requires.
local function applyRounds(config: any, base: WeaponConfig.Config, fitted: { Attachment }, damage: any)
	if base.pellets <= 1 then
		return
	end
	local damageScale = 1
	for _, attachment in fitted do
		if attachment.pellets then
			config.pellets = attachment.pellets
		end
		damageScale *= attachment.pelletDamageScale or 1
	end
	damage.maxDamage *= damageScale
	damage.minDamage *= damageScale
	if config.pellets == 1 then
		config.pelletSpreadDegrees = nil
	end
end

-- The weapon's final stats with these attachments fitted, under the same id.
-- Returns nil and a reason if the combination breaks a rule.
function Attachments.build(base: WeaponConfig.Config, ids: { string }): (WeaponConfig.Config?, string?)
	local fitted, problem = resolve(base, ids)
	if not fitted then
		return nil, problem
	end
	local sum = totals(fitted)
	local config: any = table.clone(base)
	config.adsSeconds = scaled(base.adsSeconds, sum.adsTime)
	-- The validator's bounds are part of each weapon's role: an LMG stays an LMG.
	config.moveSpeedMultiplier = math.clamp(scaled(base.moveSpeedMultiplier, sum.moveSpeed), 0.9, 1.05)
	config.muzzleVelocity = scaled(base.muzzleVelocity, sum.velocity)
	config.magazineSize = math.floor(scaled(base.magazineSize, sum.magazine))
	config.reloadTacticalSeconds = scaled(base.reloadTacticalSeconds, sum.reload)
	config.reloadEmptySeconds = scaled(base.reloadEmptySeconds, sum.reload)
	if base.reloadPerRoundSeconds then
		config.reloadPerRoundSeconds = scaled(base.reloadPerRoundSeconds, sum.reload)
	end
	if base.pelletSpreadDegrees then
		config.pelletSpreadDegrees = scaled(base.pelletSpreadDegrees, sum.pelletSpread)
	end
	local damage = table.clone(base.damage)
	damage.falloffStart = scaled(base.damage.falloffStart, sum.range)
	damage.falloffEnd = scaled(base.damage.falloffEnd, sum.range)
	applyRounds(config, base, fitted, damage)
	damage.maxDamage = scaled(damage.maxDamage, sum.damage)
	damage.minDamage = scaled(damage.minDamage, sum.damage)
	config.damage = damage
	local recoil = table.clone(base.recoil)
	recoil.verticalDegrees = scaled(base.recoil.verticalDegrees, sum.recoilVertical)
	recoil.visualKickDegrees = scaled(base.recoil.visualKickDegrees, sum.recoilVertical)
	recoil.horizontalDegrees = scaledList(base.recoil.horizontalDegrees, sum.recoilSide)
	config.recoil = recoil
	local spread = table.clone(base.spread)
	spread.hipDegrees = scaled(base.spread.hipDegrees, sum.hipSpread)
	spread.movingDegrees = scaled(base.spread.movingDegrees, sum.hipSpread)
	config.spread = spread
	applyFlags(config, fitted)
	return config :: WeaponConfig.Config, nil
end

-- Attachment lists travel as attribute text: "RedDot,Suppressor".
function Attachments.encode(ids: { string }): string
	return table.concat(ids, ",")
end

-- Reads attribute text back; anything malformed reads as no attachments.
function Attachments.decode(text: string): { string }
	local ids: { string } = {}
	if text == "" then
		return ids
	end
	for token in string.gmatch(text .. ",", "([^,]*),") do
		if
			#ids >= Attachments.MAX_GAMEPLAY
			or #token == 0
			or #token > Attachments.MAX_ID_LENGTH
			or string.find(token, "[^%w_]")
		then
			return {}
		end
		table.insert(ids, token)
	end
	return ids
end

return Attachments
