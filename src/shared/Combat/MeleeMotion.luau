--!strict
-- How a hand moves with a knife, stick or bottle in it: keyframes over one
-- swing, from rest back to rest. The first-person view and everyone else's view
-- of the soldier read the same frames, each in its own scale.
-- Pure numbers, so the tests run it outside Roblox.

local MeleeMotion = {}

-- Offsets from the resting hand in studs (x right, y up, z back) and turns of
-- the wrist in radians; a negative pitch tips the item forward.
export type Pose = { x: number, y: number, z: number, pitch: number, yaw: number, roll: number }
type Key = { number } -- time 0..1, x, y, z, pitch, yaw, roll

local MOVES: { [string]: { Key } } = {
	-- The knife: a thrust, and a slash across.
	Stab = {
		{ 0.1, 0.1, 0.05, 0.25, 0.2, 0.1, 0 },
		{ 0.24, -0.3, 0.16, -0.85, -0.55, 0.2, 0.1 },
		{ 0.42, -0.3, 0.14, -0.8, -0.5, 0.2, 0.1 },
	},
	Slash = {
		{ 0.1, 0.25, 0.18, 0.1, 0.1, -0.5, -0.5 },
		{ 0.24, -0.45, 0.05, -0.5, -0.5, 0.5, 0.7 },
		{ 0.4, -0.75, -0.12, -0.3, -0.5, 0.9, 0.9 },
	},
	-- The stick: up over the shoulder, then down and across.
	Swing = {
		{ 0.16, 0.25, 0.5, 0.25, 0.65, -0.3, -0.35 },
		{ 0.3, -0.3, 0.1, -0.65, -1, 0.4, 0.45 },
		{ 0.44, -0.6, -0.25, -0.45, -1.25, 0.6, 0.6 },
	},
	-- The bottle: a shorter blow from the side.
	Smash = {
		{ 0.13, 0.25, 0.35, 0.2, 0.5, -0.3, -0.4 },
		{ 0.26, -0.35, 0.15, -0.65, -0.9, 0.35, 0.4 },
		{ 0.42, -0.5, -0.1, -0.45, -1.05, 0.5, 0.5 },
	},
	Throw = {
		{ 0.13, 0.2, 0.45, 0.35, 0.8, -0.2, -0.3 },
		{ 0.24, -0.2, 0.4, -0.85, -0.8, 0.2, 0.1 },
		{ 0.45, -0.35, -0.2, -0.7, -1.1, 0.3, 0.2 },
	},
}

local MOVE_FOR: { [string]: { string } } = {
	CombatKnife = { "Slash", "Stab" },
	WoodenStick = { "Swing" },
	GlassBottle = { "Smash" },
}

-- The move for the `count`th swing of an item, so the knife varies.
function MeleeMotion.moveFor(id: string, count: number): string
	local moves = MOVE_FOR[id] or { "Swing" }
	return moves[count % #moves + 1]
end

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end

local REST: Key = { 0, 0, 0, 0, 0, 0, 0 }
local END: Key = { 1, 0, 0, 0, 0, 0, 0 }

-- The pose `progress` (0..1) of the way through a move.
function MeleeMotion.pose(move: string, progress: number): Pose
	local keys = MOVES[move]
	local t = math.clamp(progress, 0, 1)
	local before, after = REST, END
	if keys then
		for _, key in keys do
			if key[1] <= t then
				before = key
			else
				after = key
				break
			end
		end
	else
		before = END
	end
	local span = after[1] - before[1]
	local share = if span > 0 then smooth(math.clamp((t - before[1]) / span, 0, 1)) else 0
	local function mix(index: number): number
		return before[index] + (after[index] - before[index]) * share
	end
	return { x = mix(2), y = mix(3), z = mix(4), pitch = mix(5), yaw = mix(6), roll = mix(7) }
end

return MeleeMotion
