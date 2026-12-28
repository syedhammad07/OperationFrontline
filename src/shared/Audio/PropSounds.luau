--!strict
-- The sounds of things in hand and in the way: picking up, dropping, swinging
-- and landing a bottle, a stick or a knife, and doors opening, shutting and
-- being struck. Same layers as SoundBank, played the same way.

local Recordings = require("./Recordings")
local SoundBank = require("./SoundBank")

local PropSounds = {}

local R = Recordings.NAMED
local real = SoundBank.real

local SOUNDS: { [string]: { SoundBank.Layer } } = {
	DoorOpen = { real("Door", R.DoorLatch, 0.16, 1), real("Door", R.DoorSwing, 0.16, 1) },
	DoorClose = { real("Door", R.DoorSlam, 0.2, 1.05) },
	DoorHit = { real("Door", R.DoorBang, 0.3, 1) },
	DoorBreak = { real("Door", R.DoorBreak, 0.45, 1), real("Door", R.Crash, 0.3, 1) },
	GrabWood = { real("Grab", R.Grab, 0.2, 1.05), real("Grab", R.StickHit, 0.04, 1.3) },
	GrabGlass = { real("Grab", R.Grab, 0.16, 1.15), real("Grab", R.GrabGlass, 0.14, 1) },
	GrabMetal = { real("Grab", R.Grab, 0.16, 1.1), real("Grab", R.KnifeDraw, 0.16, 1) },
	DropWood = { real("Drop", R.DropWood, 0.2, 1.15) },
	DropGlass = { real("Drop", R.GrabGlass, 0.2, 0.95) },
	DropMetal = { real("Drop", R.DropMetal, 0.14, 1.2) },
	SwingKnife = { real("Swing", R.KnifeSwish, 0.16, 1), real("Swing", R.KnifeSwishB, 0.08, 1.1) },
	SwingStick = { real("Swing", R.Whoosh, 0.22, 0.85) },
	SwingBottle = { real("Swing", R.Whoosh, 0.18, 1.1) },
	HitKnife = { real("Strike", R.KnifeStab, 0.3, 1) },
	HitStick = { real("Strike", R.Punch, 0.3, 0.95), real("Strike", R.StickHit, 0.18, 0.9) },
	HitBottle = { real("Strike", R.PunchB, 0.24, 1.05), real("BreakGlass", R.Bottle, 0.34, 1.05) },
	WallKnife = { real("Strike", R.Metal, 0.12, 1.5) },
	WallStick = { real("Strike", R.StickHit, 0.24, 1) },
	WallBottle = { real("BreakGlass", R.Bottle, 0.36, 1) },
	StickBreak = { real("BreakWood", R.Splinter, 0.35, 1.25) },
}

function PropSounds.has(kind: string): boolean
	return SOUNDS[kind] ~= nil
end

-- The layers for `kind`; nothing for a kind it does not know.
function PropSounds.get(kind: string): { SoundBank.Layer }
	return SOUNDS[kind] or {}
end

return PropSounds
