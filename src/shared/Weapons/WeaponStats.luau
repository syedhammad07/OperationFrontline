--!strict
-- What the loadout screen says about a gun: one row per stat, read straight
-- from its config (as built with its attachments), plus one line on what it is
-- for. A row's `score` is its bar: 0 is the worst gun in the game, 1 the best,
-- so a longer bar is always better, whichever way the number itself runs.

local Attachments = require("./Attachments")
local Registry = require("./Registry")
local WeaponConfig = require("./WeaponConfig")

local WeaponStats = {}

type Config = WeaponConfig.Config
export type Row = { id: string, label: string, text: string, value: number, score: number }
type Stat = {
	id: string,
	label: string,
	lowerIsBetter: boolean?,
	read: (config: Config) -> number,
	show: (config: Config, value: number) -> string,
}
export type Effect = { text: string, good: boolean? } -- nil: neither better nor worse

local LEAST_BAR = 0.04 -- the worst gun still shows a sliver
local SAME = 1e-4 -- two values closer than this are the same

local CLASS_NAMES: { [string]: string } = {
	AssaultRifle = "Assault rifle",
	BurstRifle = "Burst rifle",
	SMG = "SMG",
	Sniper = "Sniper rifle",
	Marksman = "Marksman rifle",
	Shotgun = "Shotgun",
	LMG = "Light machine gun",
	Pistol = "Sidearm",
}
-- The order categories are listed in.
WeaponStats.CLASSES = table.freeze({
	"AssaultRifle",
	"BurstRifle",
	"SMG",
	"Marksman",
	"Sniper",
	"Shotgun",
	"LMG",
	"Pistol",
}) :: { string }
WeaponStats.SHORT_CLASS_NAMES = table.freeze({
	AssaultRifle = "Assault",
	BurstRifle = "Burst",
	SMG = "SMG",
	Sniper = "Sniper",
	Marksman = "Marksman",
	Shotgun = "Shotgun",
	LMG = "LMG",
	Pistol = "Sidearm",
}) :: { [string]: string }

local SUMMARIES: { [string]: string } = {
	WardenM5 = "All-round rifle with low recoil. Good at any range.",
	Vexa9 = "Fires very fast. Strongest up close.",
	HammerLMG = "A big magazine to hold a street with. Slow to aim and carry.",
	Halberd338 = "Bolt-action. One hit to the head or upper body kills.",
	Breaker12 = "Pump shotgun, loaded a shell at a time.",
	P9Service = "Reliable semi-automatic sidearm.",
	KR7 = "Hits hard and kicks hard. Short bursts pay off.",
	RidgebackBR = "Three-round bursts that reward good aim.",
	Kestrel45 = "Steadier than other SMGs, with longer reach.",
	Marshal14 = "Semi-automatic rifle for long sightlines.",
	Raptor12 = "Two quick shots win a doorway.",
	Mag44 = "Heavy revolver. Two shots close up, slow to fire.",
	CorsairC8 = "Short carbine. Quick to aim, loses damage early.",
	HornetMP = "Automatic sidearm for the last few metres.",
	WispPDW = "Slower than other SMGs, but keeps its damage further out.",
	Twinbore10 = "Two barrels, two shots. Either one kills up close.",
	Drover44 = "Lever-action, loaded a round at a time. Accurate and hard-hitting.",
	Tribune762 = "The hardest-hitting automatic rifle. Small magazine, heavy kick.",
	KiteB9 = "A full-length barrel in a short body. Steady at range.",
	Bastion50 = "Anti-materiel rifle. Two body shots kill; everything else is slow.",
	PennantA2 = "Long barrel, steady kick. Made for the far end of the street.",
	FalchionF7 = "The fastest assault rifle. Empties its magazine in under two seconds.",
	Harrier300 = "Heavy, slow rounds. Three hits up close, much weaker past 50 studs.",
	Moray74 = "Forty-five rounds and a familiar kick. Good for holding a corner.",
	Atlas68 = "Three hits to kill, further out than any other automatic rifle.",
	Sabre3 = "Tight three-round bursts from a short body. Quick to the next burst.",
	Duet2 = "Two heavy rounds a pull. Two pulls and most fights are over.",
	Volley5 = "Five light rounds a pull. All five up close is a kill.",
	Cadence4 = "Four-round bursts. All four on target is a kill, up to mid range.",
	RapierBR = "A scoped burst rifle. Three chest hits kill a long way out.",
	Cicada10 = "Fires faster than anything else. Useless past a few doors away.",
	Barrow9 = "Sixty-four rounds under the barrel. Reload once a life.",
	Tansy40 = "Slow and very steady. An easy gun to learn with.",
	Drumlin45 = "A fifty-round drum of heavy rounds. Slow to raise and carry.",
	Asp57 = "Fast light rounds with more reach than most SMGs. Small magazine.",
	Heron308 = "The first sniper you unlock. A chest or head hit kills at most ranges.",
	Whisper300 = "Ten quiet, slow rounds. Lead your target.",
	Talon7 = "A straight-pull action: the quickest second shot of any bolt gun.",
	Halyard416 = "Kills to the body at any range on any map. Slow at everything else.",
	Scythe50 = "One round at a time. Wherever it hits, it kills.",
	Pilgrim30 = "Two hits kill. Eight rounds, so make them count.",
	CondorSR = "Twenty quick rounds. The easiest marksman rifle to follow up with.",
	VesperBP = "A long barrel in a short gun. Handles like a rifle.",
	Ranger65 = "Two hits at almost any range, and a headshot close up needs only one.",
	Scout7 = "A bolt gun that runs. One headshot or two body shots.",
	Mauler8 = "Ten big pellets. Forgiving to aim, slow to pump.",
	Cyclone12 = "Hold the trigger down. Two blasts kill, sixteen in the drum.",
	Sawtooth20 = "Cut down to nothing. Two shots, arm's length only.",
	Tandem12 = "Fourteen shells in two tubes. Slow to fill, slow to run dry.",
	Coachman12 = "A lever shotgun with a tight pattern. Quick between shots.",
	Rampart556 = "Closer to a rifle than a machine gun. The first one you unlock.",
	Goliath762 = "Three hits kill at any normal range. Everything about it is heavy.",
	Torrent6 = "A thousand rounds a minute. Suppress first, aim second.",
	Paxton08 = "An old pan-fed gun. Three hits kill, and it reloads quickly for its size.",
	Bulwark8 = "Heavy rounds, quickly. Crouch, or it climbs off the target.",
	Pike45 = "Three heavy hits. Eight rounds, quick to reload.",
	Gavel357 = "A pocket revolver. Two hits kill across a room, no further.",
	Colossus50 = "The heaviest pistol. Two hits kill and the barrel jumps for the sky.",
	Quill7 = "An antique with real reach. A sidearm that can fight at range.",
	Trident9 = "Three-round bursts from a pistol. Two bursts end a fight.",
}

local function mean(list: { number }): number
	local sum = 0
	for _, value in list do
		sum += math.abs(value)
	end
	return sum / math.max(1, #list)
end

local function tidy(value: number, format: string): string
	return (string.gsub(string.format(format, value), "%.0$", ""))
end

local STATS: { Stat } = {
	{
		id = "damage",
		label = "Damage",
		read = function(config)
			return config.damage.maxDamage * config.pellets
		end,
		show = function(config)
			local each = tidy(config.damage.maxDamage, "%.1f")
			return if config.pellets > 1 then `{config.pellets} x {each}` else each
		end,
	},
	{
		id = "fireRate",
		label = "Fire rate",
		read = function(config)
			return config.fireRateRpm
		end,
		show = function(_, value)
			return string.format("%d rpm", value)
		end,
	},
	{
		id = "accuracy",
		label = "Aimed accuracy",
		lowerIsBetter = true,
		read = function(config)
			return config.spread.adsDegrees + (config.pelletSpreadDegrees or 0)
		end,
		show = function(_, value)
			return string.format("%.2f° spread", value)
		end,
	},
	{
		id = "hipFire",
		label = "Hip accuracy",
		lowerIsBetter = true,
		read = function(config)
			return config.spread.hipDegrees + (config.pelletSpreadDegrees or 0)
		end,
		show = function(_, value)
			return string.format("%.2f° spread", value)
		end,
	},
	{
		id = "range",
		label = "Range",
		read = function(config)
			return config.damage.falloffStart
		end,
		show = function(_, value)
			return string.format("%d studs", value)
		end,
	},
	{
		id = "recoil",
		label = "Recoil control",
		lowerIsBetter = true,
		read = function(config)
			return config.recoil.verticalDegrees + mean(config.recoil.horizontalDegrees)
		end,
		show = function(_, value)
			return string.format("%.2f° a shot", value)
		end,
	},
	{
		id = "magazine",
		label = "Magazine",
		read = function(config)
			return config.magazineSize
		end,
		show = function(config, value)
			return string.format("%d of %d", value, value + config.reserveAmmo)
		end,
	},
	{
		id = "reload",
		label = "Reload speed",
		lowerIsBetter = true,
		read = function(config)
			local each = config.reloadPerRoundSeconds
			return if each then each * config.magazineSize else config.reloadTacticalSeconds
		end,
		show = function(config, value)
			local each = config.reloadPerRoundSeconds
			return if each then string.format("%.2f s a round", each) else string.format("%.2f s", value)
		end,
	},
	{
		id = "aim",
		label = "Aim speed",
		lowerIsBetter = true,
		read = function(config)
			return config.adsSeconds
		end,
		show = function(_, value)
			return string.format("%.2f s", value)
		end,
	},
	{
		id = "velocity",
		label = "Bullet speed",
		read = function(config)
			return config.muzzleVelocity
		end,
		show = function(_, value)
			return string.format("%d studs/s", value)
		end,
	},
	{
		id = "mobility",
		label = "Mobility",
		read = function(config)
			return config.moveSpeedMultiplier
		end,
		show = function(_, value)
			return string.format("%d%%", math.round(value * 100))
		end,
	},
}

-- The worst and best value of each stat among the guns as they come.
local limits: { [string]: { min: number, max: number } } = {}
for _, stat in STATS do
	local low, high = math.huge, -math.huge
	for _, config in Registry.all() do
		local value = stat.read(config)
		low, high = math.min(low, value), math.max(high, value)
	end
	limits[stat.id] = { min = low, max = high }
end

local function score(stat: Stat, value: number): number
	local limit = limits[stat.id]
	local share = math.clamp((value - limit.min) / math.max(limit.max - limit.min, SAME), 0, 1)
	return LEAST_BAR + (1 - LEAST_BAR) * (if stat.lowerIsBetter then 1 - share else share)
end

function WeaponStats.rows(config: Config): { Row }
	local rows: { Row } = {}
	for _, stat in STATS do
		local value = stat.read(config)
		table.insert(rows, {
			id = stat.id,
			label = stat.label,
			text = stat.show(config, value),
			value = value,
			score = score(stat, value),
		})
	end
	return rows
end

-- 1 when `value` beats `against` on this stat, -1 when it is worse, 0 when the
-- same. Compares the numbers, not the bars: a bar can be full on both.
function WeaponStats.compare(id: string, value: number, against: number): number
	if math.abs(value - against) < SAME then
		return 0
	end
	for _, stat in STATS do
		if stat.id == id then
			return if (value > against) == (stat.lowerIsBetter ~= true) then 1 else -1
		end
	end
	return 0
end

function WeaponStats.className(class: string): string
	return CLASS_NAMES[class] or class
end

function WeaponStats.summary(id: string): string
	return SUMMARIES[id] or ""
end

-- "Automatic and semi-automatic"
function WeaponStats.fireModes(config: Config): string
	local names = {}
	for _, mode in config.fireModes do
		local name = if mode == "Auto"
			then "automatic"
			elseif mode == "Semi" then "semi-automatic"
			elseif mode == "Burst" then "burst"
			elseif mode == "Bolt" then "bolt-action"
			else "pump-action"
		if not table.find(names, name) then
			table.insert(names, name)
		end
	end
	return table.concat(names, " and ")
end

-- What each attachment stat is called, and whether more of it is better.
local EFFECTS: { { stat: string, label: string, moreIsBetter: boolean } } = {
	{ stat = "damage", label = "damage", moreIsBetter = true },
	{ stat = "range", label = "range", moreIsBetter = true },
	{ stat = "velocity", label = "bullet speed", moreIsBetter = true },
	{ stat = "recoilVertical", label = "upward recoil", moreIsBetter = false },
	{ stat = "recoilSide", label = "sideways recoil", moreIsBetter = false },
	{ stat = "hipSpread", label = "hip-fire spread", moreIsBetter = false },
	{ stat = "pelletSpread", label = "pellet spread", moreIsBetter = false },
	{ stat = "magazine", label = "magazine size", moreIsBetter = true },
	{ stat = "reload", label = "reload time", moreIsBetter = false },
	{ stat = "adsTime", label = "aim time", moreIsBetter = false },
	{ stat = "moveSpeed", label = "move speed", moreIsBetter = true },
}

-- Everything an attachment does, in the order above, from its own data.
function WeaponStats.effects(attachment: Attachments.Attachment): { Effect }
	local list: { Effect } = {}
	if attachment.zoom then
		table.insert(list, { text = `{tidy(1 / attachment.zoom, "%.1f")}x zoom` })
	end
	if attachment.suppressed then
		table.insert(list, { text = "Quieter shots", good = true })
	end
	if attachment.flashHidden then
		table.insert(list, { text = "Hides the muzzle flash", good = true })
	end
	if attachment.pellets then
		table.insert(list, {
			text = if attachment.pellets == 1
				then "One heavy projectile"
				else `{attachment.pellets} smaller pellets`,
		})
	end
	if attachment.pelletDamageScale and not attachment.pellets then
		local change = math.round((attachment.pelletDamageScale - 1) * 100)
		table.insert(list, { text = string.format("%+d%% pellet damage", change), good = change > 0 })
	end
	for _, effect in EFFECTS do
		local percent = (attachment.mods :: any)[effect.stat]
		if percent and percent ~= 0 then
			table.insert(list, {
				text = string.format("%+d%% %s", percent, effect.label),
				good = (percent > 0) == effect.moreIsBetter,
			})
		end
	end
	return list
end

return WeaponStats
