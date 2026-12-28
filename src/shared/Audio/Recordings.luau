--!strict
-- The recordings the game plays, as data. All of them come from the Pro Sound
-- Effects library, which Roblox licenses for use in any experience. Each was
-- loaded and measured in Studio: `peak` is its PlaybackLoudness, so a quiet
-- one can be turned up to match a loud one, `start` is where the sound begins
-- and `length` how much of it to use. Sounds heard over and over (steps,
-- bullet strikes) have several takes, so the same one never plays twice running.

export type Recording = {
	read id: string,
	read peak: number,
	read start: number?,
	read length: number?,
}

local Recordings = {}

local function recording(id: number, peak: number, start: number?, length: number?): Recording
	return table.freeze({ id = `rbxassetid://{id}`, peak = peak, start = start, length = length })
end

Recordings.NAMED = table.freeze({
	-- Gunshots
	M4 = recording(9113188670, 560),
	M4Street = recording(9113176563, 514),
	M4Deep = recording(9113180098, 560),
	Aug = recording(9113177553, 298),
	AugShort = recording(9113177537, 294),
	Galil = recording(9114551018, 499),
	GalilFar = recording(9114551929, 400),
	Ak = recording(9116337462, 500),
	AkDry = recording(9114727659, 441),
	Car16 = recording(9116335273, 368),
	Barrett = recording(9118174539, 258),
	BarrettB = recording(9118173988, 257),
	Uzi = recording(9114728959, 470),
	UziClose = recording(9114725984, 473),
	Shotgun = recording(9112912844, 238),
	ShotgunHeavy = recording(9114721987, 282),
	Beretta = recording(9114718333, 625),
	Magnum = recording(9117397964, 303),
	MagnumB = recording(9117397684, 313),
	Suppressed = recording(9119135495, 443),
	-- Handling
	MagOut = recording(9113104176, 132, 0.04, 0.26),
	MagIn = recording(9113104176, 362, 0.33, 0.5),
	Rack = recording(9116341721, 55),
	Pump = recording(9112911339, 112),
	Shell = recording(9112912000, 120),
	Cloth = recording(9113823745, 22, 0.08, 0.5),
	Casing = recording(9113631437, 54, nil, 0.6),
	-- Impacts
	Wall = recording(9113632382, 336),
	Metal = recording(9116684733, 349),
	Wood = recording(9120962232, 180),
	Dirt = recording(9118768256, 54, 0.18, 0.4),
	Body = recording(9113568548, 241),
	Whiz = recording(9113634361, 173),
	Ricochet = recording(9113633916, 354, 0.08),
	-- Things breaking, and boots coming down
	Pottery = recording(9117859890, 303, 0.32, 1.3),
	Splinter = recording(9120801590, 447, nil, 1.2),
	Bulb = recording(9114593205, 50),
	Box = recording(9113720176, 278),
	Stomp = recording(9114523358, 74),
	Crash = recording(9120828958, 433, 0.05, 1.4),
	Bottle = recording(9114615010, 231, 0.26, 1.2),
	-- Sliding
	SlideCloth = recording(9125380617, 19, 0.7, 0.8),
	SlideGravel = recording(9114658416, 246, 0.25, 0.8),
	-- Doors
	DoorLatch = recording(9114434553, 220, 0.12, 0.5),
	DoorSwing = recording(9120839581, 32, 0.45, 0.9),
	DoorSlam = recording(9114153270, 188, 0.36, 1),
	DoorBang = recording(9114129572, 194, 0.06, 0.8),
	DoorBreak = recording(9120805139, 202, 0.38, 1),
	-- Picking up, dropping and swinging things
	Grab = recording(9113248672, 70, nil, 0.5),
	GrabGlass = recording(9114590010, 47, 0.48, 0.5),
	DropWood = recording(9120871244, 674, 0.25, 0.8),
	DropMetal = recording(9116714473, 465, nil, 0.6),
	KnifeDraw = recording(9116190959, 72, 0.18, 0.5),
	KnifeSwish = recording(9119697668, 283, 0.52, 0.4),
	KnifeSwishB = recording(9119696702, 96, 0.52, 0.4),
	KnifeStab = recording(9116197520, 207),
	Whoosh = recording(9120709480, 97, 0.04, 0.5),
	Punch = recording(9117969584, 496),
	PunchB = recording(9117969687, 468),
	StickHit = recording(9120888980, 293),
})

local N = Recordings.NAMED

-- One boot coming down, by floor.
Recordings.STEPS = table.freeze({
	Hard = {
		recording(9114523161, 108, nil, 0.3),
		recording(9114523351, 56, nil, 0.3),
		recording(9114523636, 125, nil, 0.3),
		recording(9114523345, 61, nil, 0.3),
		recording(9114523612, 117, nil, 0.3),
		recording(9114523358, 74, nil, 0.3),
		recording(9114523629, 78, nil, 0.3),
	},
	Metal = {
		recording(9125892505, 170, 4.38, 0.3),
		recording(9125892587, 126, 3.4, 0.3),
		recording(9125892505, 320, 4.76, 0.3),
		recording(9125892587, 183, 4.21, 0.3),
		recording(9125892505, 208, 5.19, 0.3),
		recording(9125892587, 171, 4.82, 0.3),
	},
	Wood = {
		recording(9126267420, 164, nil, 0.3),
		recording(9120885468, 263, nil, 0.3),
		recording(9120915492, 194, 0.07, 0.22),
		recording(9120915492, 242, 0.32, 0.3),
	},
	Dirt = {
		recording(9118688017, 20, nil, 0.3),
		recording(9118686853, 18, nil, 0.3),
		recording(9113313625, 33, nil, 0.3),
		recording(9118688024, 18, nil, 0.3),
	},
	Grass = {
		recording(9114518077, 27, 0.06, 0.3),
		recording(9118768193, 31, 0.37, 0.3),
		recording(9118768256, 54, 0.16, 0.3),
	},
	Gravel = {
		recording(9114657439, 77, nil, 0.3),
		recording(9114658160, 126, 0.07, 0.2),
		recording(9114657970, 171, 0.13, 0.3),
		recording(9114658160, 220, 0.25, 0.3),
	},
	Snow = {
		recording(9119316414, 28, nil, 0.3),
		recording(9119316414, 44, 0.56, 0.3),
	},
	Water = {
		recording(9117942473, 38, nil, 0.5),
		recording(9117940443, 62, 0.1, 0.5),
	},
} :: { [string]: { Recording } })

-- A bullet arriving, by what it hits.
Recordings.STRIKES = table.freeze({
	Hard = {
		N.Wall,
		recording(9118598240, 459, nil, 0.5),
		recording(9118597467, 203, nil, 0.5),
	},
	Metal = {
		N.Metal,
		recording(9113634061, 541, 0.13, 0.7),
		recording(9116684830, 335, nil, 0.6),
		recording(9113634065, 441, 0.13, 0.7),
	},
	Wood = {
		N.Wood,
		recording(9120962381, 177),
		recording(9120962354, 234, 0.05, 0.35),
		recording(9120962532, 194, nil, 0.26),
	},
	Glass = {
		recording(9114590265, 114, nil, 0.45),
		recording(9114615010, 140, 0.4, 0.28),
	},
	Dirt = {
		N.Dirt,
		recording(9114115198, 287, nil, 0.5),
		recording(9114115144, 392, nil, 0.5),
	},
} :: { [string]: { Recording } })

-- Every recording's id once, for loading them before the first match.
function Recordings.ids(): { string }
	local seen: { [string]: boolean } = {}
	local ids: { string } = {}
	local function add(item: Recording)
		if not seen[item.id] then
			seen[item.id] = true
			table.insert(ids, item.id)
		end
	end
	for _, item in Recordings.NAMED :: { [string]: Recording } do
		add(item)
	end
	for _, group in { Recordings.STEPS, Recordings.STRIKES } do
		for _, takes in group do
			for _, item in takes do
				add(item)
			end
		end
	end
	return ids
end

return Recordings
