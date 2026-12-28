--!strict
-- What unlocks when (docs/M5_DESIGN.md, docs/M9_ARSENAL.md): two guns per
-- player level from 2 to 30, attachments by weapon level, and the Merit price of
-- unlocking a gun early. Never raise a gun's level: players who already have it
-- would lose it. Pure, so the server's checks and the client's lock icons agree.

local Attachments = require("../Weapons/Attachments")

local Unlocks = {}

-- Player level at which each gun unlocks. Level 1 is the starting loadout.
Unlocks.WEAPON_LEVELS = table.freeze({
	WardenM5 = 1,
	P9Service = 1,
	Vexa9 = 2,
	Breaker12 = 3,
	Kestrel45 = 4,
	Mag44 = 5,
	RidgebackBR = 6,
	CorsairC8 = 7,
	Marshal14 = 8,
	HornetMP = 9,
	KR7 = 10,
	WispPDW = 11,
	Halberd338 = 12,
	Twinbore10 = 13,
	HammerLMG = 14,
	Drover44 = 15,
	Raptor12 = 16,
	Tribune762 = 17,
	KiteB9 = 18,
	Bastion50 = 19,
	-- M9: a second gun on each of those levels, then two a level to 30
	Tansy40 = 2,
	Pike45 = 3,
	Heron308 = 4,
	Rampart556 = 5,
	Pilgrim30 = 6,
	Moray74 = 7,
	Cadence4 = 8,
	Mauler8 = 9,
	Gavel357 = 10,
	Paxton08 = 11,
	CondorSR = 12,
	PennantA2 = 13,
	Sawtooth20 = 14,
	Quill7 = 15,
	Cicada10 = 16,
	Harrier300 = 17,
	Whisper300 = 18,
	Volley5 = 19,
	Duet2 = 20,
	Colossus50 = 20,
	Scout7 = 21,
	Tandem12 = 21,
	Atlas68 = 22,
	Barrow9 = 22,
	Sabre3 = 23,
	Goliath762 = 23,
	Asp57 = 24,
	Talon7 = 24,
	FalchionF7 = 25,
	Coachman12 = 25,
	Ranger65 = 26,
	Trident9 = 26,
	Drumlin45 = 27,
	Bulwark8 = 27,
	Halyard416 = 28,
	VesperBP = 28,
	RapierBR = 29,
	Torrent6 = 29,
	Scythe50 = 30,
	Cyclone12 = 30,
}) :: { [string]: number }

Unlocks.MERITS_PER_UNLOCK_LEVEL = 300
Unlocks.MAX_MERIT_PRICE = 6000 -- no gun costs more than the largest Merit pack
Unlocks.LAST_GUN_LEVEL = 30
Unlocks.MAX_WEAPON_LEVEL = Attachments.MAX_WEAPON_LEVEL
local WEAPON_XP_PER_KILL = 100
local WEAPON_XP_PER_HEADSHOT = 50 -- on top of the kill
local WEAPON_LEVEL_BASE = 400
local WEAPON_LEVEL_STEP = 100

-- The player level a gun needs, or nil for a gun not in the table.
function Unlocks.levelFor(weaponId: string): number?
	return Unlocks.WEAPON_LEVELS[weaponId]
end

-- Guns that unlock at exactly this player level, sorted.
function Unlocks.gunsAt(level: number): { string }
	local out = {}
	for id, needed in Unlocks.WEAPON_LEVELS do
		if needed == level then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- Merits to unlock this gun before reaching its level; nil if it can't be bought.
function Unlocks.meritPrice(weaponId: string): number?
	local level = Unlocks.WEAPON_LEVELS[weaponId]
	if not level or level <= 1 then
		return nil
	end
	return math.min(level * Unlocks.MERITS_PER_UNLOCK_LEVEL, Unlocks.MAX_MERIT_PRICE)
end

function Unlocks.isWeaponUnlocked(playerLevel: number, purchased: { string }, weaponId: string): boolean
	local level = Unlocks.WEAPON_LEVELS[weaponId]
	if not level then
		return false
	end
	return playerLevel >= level or table.find(purchased, weaponId) ~= nil
end

-- Weapon XP from kills with that gun.
function Unlocks.weaponXp(kills: number, headshots: number): number
	return kills * WEAPON_XP_PER_KILL + headshots * WEAPON_XP_PER_HEADSHOT
end

-- XP to go from `level` to the next weapon level.
function Unlocks.weaponXpRequired(level: number): number
	return WEAPON_LEVEL_BASE + WEAPON_LEVEL_STEP * (level - 1)
end

-- Weapon level for a total, the XP into that level and the XP it needs.
-- At the cap both progress numbers are 0.
function Unlocks.weaponLevelFor(xp: number): (number, number, number)
	local level = 1
	local remaining = math.max(0, xp)
	while level < Unlocks.MAX_WEAPON_LEVEL do
		local needed = Unlocks.weaponXpRequired(level)
		if remaining < needed then
			return level, remaining, needed
		end
		remaining -= needed
		level += 1
	end
	return Unlocks.MAX_WEAPON_LEVEL, 0, 0
end

function Unlocks.isAttachmentUnlocked(weaponLevel: number, attachmentId: string): boolean
	local attachment = Attachments.get(attachmentId)
	return attachment ~= nil and weaponLevel >= attachment.unlockLevel
end

return Unlocks
