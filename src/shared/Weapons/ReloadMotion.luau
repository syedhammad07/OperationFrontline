--!strict
-- How a reload looks and sounds, as plain numbers over its 0..1 progress:
-- where the magazine and the support hand are, how far the gun tilts, whether
-- the bolt is back, and when each handling sound plays. The first-person view
-- draws it; keeping the timing here makes it testable.

local ReloadMotion = {}

export type Kind = "Tactical" | "Empty" | "PerRound"
export type Pose = {
	read magazine: number, -- 0 seated, 1 fully out
	read hand: number, -- 0 supporting the gun, 1 at the magazine
	read bolt: number, -- 0 forward, 1 pulled back
	read tilt: number, -- 0 level, 1 turned to show the magazine well
}
export type Sound = "MagOut" | "MagIn" | "Rack" | "Shell"
export type Cue = { at: number, sound: Sound }

local REST: Pose = table.freeze({ magazine = 0, hand = 0, bolt = 0, tilt = 0 })

local CUES: { [Kind]: { Cue } } = {
	Tactical = { { at = 0.18, sound = "MagOut" }, { at = 0.66, sound = "MagIn" } },
	Empty = {
		{ at = 0.14, sound = "MagOut" },
		{ at = 0.54, sound = "MagIn" },
		{ at = 0.82, sound = "Rack" },
	},
	PerRound = { { at = 0.55, sound = "Shell" } },
}

-- A smooth 0 → 1 as `progress` goes from `from` to `to`.
local function ramp(progress: number, from: number, to: number): number
	local x = math.clamp((progress - from) / (to - from), 0, 1)
	return x * x * (3 - 2 * x)
end

-- Up over one window, back down over a later one.
local function pulse(progress: number, a: number, b: number, c: number, d: number): number
	return ramp(progress, a, b) - ramp(progress, c, d)
end

function ReloadMotion.pose(kind: Kind, progress: number): Pose
	if progress <= 0 or progress >= 1 then
		return REST
	end
	if kind == "PerRound" then
		-- The gun stays turned while the hand brings one round up at a time.
		return { magazine = 0, hand = pulse(progress, 0.1, 0.55, 0.6, 1), bolt = 0, tilt = 0.6 }
	elseif kind == "Empty" then
		return {
			magazine = pulse(progress, 0.14, 0.3, 0.38, 0.54),
			hand = pulse(progress, 0.02, 0.13, 0.56, 0.68),
			bolt = pulse(progress, 0.74, 0.82, 0.84, 0.87),
			tilt = pulse(progress, 0, 0.15, 0.86, 1),
		}
	end
	return {
		magazine = pulse(progress, 0.18, 0.38, 0.46, 0.66),
		hand = pulse(progress, 0.03, 0.17, 0.7, 0.88),
		bolt = 0,
		tilt = pulse(progress, 0, 0.18, 0.78, 1),
	}
end

-- How far the support hand has moved: `reach` takes it to `hold`, the place on
-- the magazine it grips, and from there it goes wherever that place is swung.
function ReloadMotion.handShift(reach: Vector3, hold: Vector3, magazine: CFrame, pose: Pose): Vector3
	return reach * pose.hand + (magazine * hold - hold) * pose.hand
end

-- The sounds whose moment falls after `before` and up to `now`.
function ReloadMotion.crossed(kind: Kind, before: number, now: number): { Sound }
	local list: { Sound } = {}
	for _, cue in CUES[kind] do
		if cue.at > before and cue.at <= now then
			table.insert(list, cue.sound)
		end
	end
	return list
end

return ReloadMotion
