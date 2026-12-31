--!strict
-- Things picked up and fought with: the combat knife, the wooden stick and the
-- glass bottle. What each does, and the rules for a blow landing. The server
-- decides every hit (MeleeService); clients use this for timing and names.
-- These are not in Weapons/Registry on purpose: that list feeds unlocks,
-- attachments, bot loadouts and the saved per-gun records.
-- Pure (no Instances), so the tests run it outside Roblox.

local Melee = {}

export type ItemId = "CombatKnife" | "WoodenStick" | "GlassBottle"
export type Item = {
	read id: ItemId,
	read displayName: string,
	read sound: string, -- ending of its PropSounds kinds
	read made: string, -- "Wood" | "Glass" | "Metal": how it sounds picked up and dropped
	read damage: number,
	read behind: number, -- damage from behind
	read range: number, -- studs between the two soldiers' middles
	read halfAngle: number, -- degrees either side of where the attacker looks
	read windup: number, -- seconds from the swing to the blow
	read cooldown: number, -- seconds from one swing to the next
	read uses: number?, -- blows it survives; nil for ever
	read throwDamage: number,
}

Melee.ITEMS = table.freeze({
	CombatKnife = table.freeze({
		id = "CombatKnife",
		displayName = "Combat knife",
		sound = "Knife",
		made = "Metal",
		damage = 55,
		behind = 100,
		range = 6.5,
		halfAngle = 45,
		windup = 0.14,
		cooldown = 0.62,
		throwDamage = 60,
	}),
	WoodenStick = table.freeze({
		id = "WoodenStick",
		displayName = "Wooden stick",
		sound = "Stick",
		made = "Wood",
		damage = 40,
		behind = 50,
		range = 8,
		halfAngle = 60,
		windup = 0.24,
		cooldown = 0.85,
		uses = 10,
		throwDamage = 35,
	}),
	GlassBottle = table.freeze({
		id = "GlassBottle",
		displayName = "Glass bottle",
		sound = "Bottle",
		made = "Glass",
		damage = 45,
		behind = 55,
		range = 6,
		halfAngle = 50,
		windup = 0.18,
		cooldown = 0.75,
		uses = 1,
		throwDamage = 45,
	}),
}) :: { [string]: Item }

Melee.ATTRIBUTES = table.freeze({
	ITEM = "MeleeItem", -- on the character: what it carries
	USES = "MeleeUses", -- blows left, if they run out
	OUT = "MeleeOut", -- in hand, rather than put away
})
Melee.DRAW_SECONDS = 0.25 -- from pressing the key to being able to strike
Melee.STOW_SECONDS = 0.35 -- and to being able to fire again
Melee.THROW_SPEED = 90 -- studs a second
-- Gentler than the world's 196, or a bottle thrown straight at someone 25 studs
-- away would land at their feet.
Melee.THROW_GRAVITY = 60
Melee.THROW_SECONDS = 3 -- then it is gone, wherever it is
local BEHIND_DOT = 0.5 -- the attacker within 60 degrees of straight behind
local TOUCHING = 1.5 -- studs: this close, the angle says nothing
local BODY_RADIUS, BODY_HALF_HEIGHT = 1.1, 2.7 -- of a soldier, for a thing in the air
local MAX_HEIGHT = 6 -- studs of height between attacker and target

function Melee.get(id: unknown): Item?
	return if typeof(id) == "string" then Melee.ITEMS[id] else nil
end

-- The name shown in the kill feed; nil for anything that is not one of these.
function Melee.nameOf(id: unknown): string?
	local item = Melee.get(id)
	return if item then item.displayName else nil
end

-- Where `target` is from `from`, along the ground: distance, and how far off
-- `look` it lies as a cosine.
local function flat(from: Vector3, look: Vector3, target: Vector3): (number, number)
	local x, z = target.X - from.X, target.Z - from.Z
	local distance = math.sqrt(x * x + z * z)
	local length = math.sqrt(look.X * look.X + look.Z * look.Z)
	if distance < 1e-3 or length < 1e-3 then
		return distance, 1
	end
	return distance, (x * look.X + z * look.Z) / (distance * length)
end

-- Whether a blow from `from` towards `look` reaches `target` (both the middle
-- of a soldier). `slack` widens the reach for lag.
function Melee.reaches(item: Item, from: Vector3, look: Vector3, target: Vector3, slack: number?): boolean
	if math.abs(target.Y - from.Y) > MAX_HEIGHT then
		return false
	end
	local distance, cosine = flat(from, look, target)
	if distance > item.range + (slack or 0) then
		return false
	end
	return distance <= TOUCHING or cosine >= math.cos(math.rad(item.halfAngle))
end

-- The best of several targets in reach: the one nearest the middle of the
-- view, and of those much the same, the closer. Returns its index.
function Melee.choose(item: Item, from: Vector3, look: Vector3, targets: { Vector3 }, slack: number?): number?
	local best: number?, score = nil, math.huge
	for index, target in targets do
		if Melee.reaches(item, from, look, target, slack) then
			local distance, cosine = flat(from, look, target)
			local rank = distance / item.range + (1 - cosine) * 2
			if rank < score then
				best, score = index, rank
			end
		end
	end
	return best
end

-- Whether the attacker stands behind someone facing `facing`.
function Melee.isBehind(from: Vector3, target: Vector3, facing: Vector3): boolean
	local distance, cosine = flat(from, facing, target)
	return distance > 1e-3 and cosine >= BEHIND_DOT
end

-- How far along the step from `from` to `to` (0..1) a thrown thing meets a
-- soldier standing at `target`; nil if it passes them. It is wider than
-- a ray, which would slip between a pair of legs.
function Melee.meets(from: Vector3, to: Vector3, target: Vector3): number?
	local x, z = to.X - from.X, to.Z - from.Z
	local length = x * x + z * z
	local along = if length > 0 then ((target.X - from.X) * x + (target.Z - from.Z) * z) / length else 0
	along = math.clamp(along, 0, 1)
	local offX, offZ = from.X + x * along - target.X, from.Z + z * along - target.Z
	local height = from.Y + (to.Y - from.Y) * along - target.Y
	if offX * offX + offZ * offZ > BODY_RADIUS * BODY_RADIUS or math.abs(height) > BODY_HALF_HEIGHT then
		return nil
	end
	return along
end

-- The uses left once a thrown thing has come down: a throw costs one, like a
-- blow. 0 means it broke; nil, that it never wears out.
function Melee.landed(uses: number?): number?
	return if uses then math.max(uses - 1, 0) else nil
end

function Melee.damage(item: Item, behind: boolean): number
	return if behind then item.behind else item.damage
end

return Melee
