--!strict
-- Weapon attachments (GDD, Weapon framework > Attachments). Each attachment
-- changes stats by percentages; the percentages of everything fitted add up,
-- each stat's total is capped, and the result is applied to the weapon's base
-- data. The server builds every player's final weapon here from the ids they
-- chose and never accepts stats from the client; the client runs the same
-- build so its prediction matches.
-- Grey-box numbers: tuned in play tests. Unlock levels are recorded but not
-- enforced until weapon levels exist (M5).

local WeaponConfig = require("./WeaponConfig")

local Attachments = {}

export type Slot = "Optic" | "Muzzle" | "Barrel" | "Underbarrel" | "Stock" | "Magazine"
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

export type Attachment = {
	id: string,
	displayName: string,
	slot: Slot,
	unlockLevel: number, -- weapon level that unlocks it (enforced from M5)
	classes: { WeaponConfig.WeaponClass }?, -- nil: every class
	mods: { [Stat]: number }, -- percent; -10 means 10% less
	zoom: number?, -- optics: field-of-view multiplier while aiming
	suppressed: boolean?,
	laser: boolean?,
	scopeGlint: boolean?,
	flashHidden: boolean?,
}

Attachments.SLOTS = WeaponConfig.ATTACHMENT_SLOTS :: { Slot }
Attachments.MAX_GAMEPLAY = 5
Attachments.MAX_ID_LENGTH = 24

-- Lowest and highest total percent per stat, whatever is fitted.
Attachments.CAPS = table.freeze({
	adsTime = table.freeze({ min = -25, max = 40 }),
	moveSpeed = table.freeze({ min = -6, max = 5 }),
	recoilVertical = table.freeze({ min = -30, max = 25 }),
	recoilSide = table.freeze({ min = -30, max = 25 }),
	hipSpread = table.freeze({ min = -35, max = 15 }),
	range = table.freeze({ min = -20, max = 30 }),
	velocity = table.freeze({ min = -15, max = 30 }),
	magazine = table.freeze({ min = 0, max = 50 }),
	reload = table.freeze({ min = -20, max = 25 }),
})

local RIFLES_AND_UP: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "Marksman", "LMG", "Sniper" }
local LONG_GUNS: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "SMG", "Marksman", "LMG", "Sniper", "Shotgun" }
local NOT_SHOTGUN: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "SMG", "Marksman", "LMG", "Sniper", "Pistol" }
local RIFLES_AND_SMGS: { WeaponConfig.WeaponClass } =
	{ "AssaultRifle", "BurstRifle", "SMG", "Marksman", "LMG", "Sniper" }

local CATALOG: { Attachment } = {
	-- Optics: more zoom, slower ADS; the two scopes glint to enemies at range.
	{ id = "RedDot", displayName = "Red dot", slot = "Optic", unlockLevel = 2, mods = {}, zoom = 0.8 },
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
		id = "Scope8x",
		displayName = "8x sniper scope",
		slot = "Optic",
		unlockLevel = 1,
		classes = { "Sniper", "Marksman" },
		mods = { adsTime = 25 },
		zoom = 0.16,
		scopeGlint = true,
	},
	-- Muzzles: less recoil or flash; the suppressor costs damage range.
	{
		id = "Compensator",
		displayName = "Compensator",
		slot = "Muzzle",
		unlockLevel = 4,
		classes = NOT_SHOTGUN,
		mods = { recoilVertical = -12 },
	},
	{
		id = "FlashHider",
		displayName = "Flash hider",
		slot = "Muzzle",
		unlockLevel = 3,
		mods = { recoilSide = -8 },
		flashHidden = true,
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
		id = "HeavyBarrel",
		displayName = "Heavy barrel",
		slot = "Barrel",
		unlockLevel = 14,
		classes = LONG_GUNS,
		mods = { range = 12, velocity = 10, recoilVertical = -10, adsTime = 12, moveSpeed = -4 },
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
		id = "Laser",
		displayName = "Laser",
		slot = "Underbarrel",
		unlockLevel = 7,
		mods = { hipSpread = -25 },
		laser = true,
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
	-- Magazines: more rounds for a slower reload, or a faster reload.
	{
		id = "ExtendedMag",
		displayName = "Extended magazine",
		slot = "Magazine",
		unlockLevel = 10,
		mods = { magazine = 33, reload = 15 },
	},
	{
		id = "FastMag",
		displayName = "Fast magazine",
		slot = "Magazine",
		unlockLevel = 8,
		mods = { reload = -20 },
	},
}

local byId: { [string]: Attachment } = {}
for _, attachment in CATALOG do
	assert(byId[attachment.id] == nil, `duplicate attachment id {attachment.id}`)
	byId[attachment.id] = attachment
	table.freeze(attachment.mods)
	table.freeze(attachment)
end
table.freeze(CATALOG)

function Attachments.get(id: string): Attachment?
	return byId[id]
end

function Attachments.all(): { Attachment }
	return table.clone(CATALOG)
end

function Attachments.fits(base: WeaponConfig.Config, attachment: Attachment): boolean
	if base.blockedSlots and table.find(base.blockedSlots :: { string }, attachment.slot) then
		return false
	end
	local classes = attachment.classes
	return classes == nil or table.find(classes :: { string }, base.class) ~= nil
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
		if not Attachments.fits(base, attachment) then
			return nil, `{attachment.displayName} doesn't fit the {base.displayName}`
		end
		usedSlots[attachment.slot] = true
		table.insert(fitted, attachment)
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
	local damage = table.clone(base.damage)
	damage.falloffStart = scaled(base.damage.falloffStart, sum.range)
	damage.falloffEnd = scaled(base.damage.falloffEnd, sum.range)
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
