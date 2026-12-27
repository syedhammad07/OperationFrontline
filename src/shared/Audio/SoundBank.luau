--!strict
-- What every game sound is made of (GDD, Sound design), as data: each event
-- becomes a list of layers (source, volume, playback speed). The client's
-- AudioController plays them; keeping the choices here makes them testable.
--
-- Guns, reloads, impacts and body hits are real recordings from the Pro Sound
-- Effects library, which Roblox licenses for use in any experience. Each one
-- was loaded and measured in Studio: a shot starts within 0.02 s, and `peak`
-- is its PlaybackLoudness, so a quiet recording is turned up to match a loud
-- one. If a recording cannot load, SoundBank.backup gives a bundled sound.

local SoundBank = {}

export type Layer = {
	read name: string,
	read source: string,
	read volume: number, -- 0..10, Roblox Sound.Volume
	read speed: number, -- Sound.PlaybackSpeed: pitch and length together
	read start: number?, -- seconds into the recording to begin at
	read length: number?, -- seconds of the recording to play before fading out
	read muffle: number?, -- decibels taken off the high end (walls, distance)
}

type Recording = { read id: string, read peak: number, read start: number?, read length: number? }

local function recording(id: number, peak: number, start: number?, length: number?): Recording
	return table.freeze({ id = `rbxassetid://{id}`, peak = peak, start = start, length = length })
end

SoundBank.RECORDINGS = table.freeze({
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
})

local LOUDNESS = 300 -- the PlaybackLoudness every recording is levelled to

local function real(
	name: string,
	from: Recording,
	volume: number,
	speed: number,
	length: number?,
	muffle: number?
): Layer
	return table.freeze({
		name = name,
		source = from.id,
		volume = math.min(volume * LOUDNESS / from.peak, 10),
		speed = speed,
		start = from.start,
		length = length or from.length,
		muffle = muffle,
	})
end

-- Sounds bundled with the Roblox client; no upload or licence needed.
SoundBank.SOURCES = table.freeze({
	blast = "rbxasset://sounds/impact_explosion_03.mp3",
	step = "rbxasset://sounds/action_footsteps_plastic.mp3",
	land = "rbxasset://sounds/action_jump_land.mp3",
	jump = "rbxasset://sounds/action_jump.mp3",
	water = "rbxasset://sounds/impact_water.mp3",
	click = "rbxasset://sounds/volume_slider.ogg",
	-- M6: hit and kill sound choices, gun sound packs (each checked in Studio).
	ping = "rbxasset://sounds/electronicpingshort.wav",
	snap = "rbxasset://sounds/snap.mp3",
	tick = "rbxasset://sounds/clickfast.wav",
	thud = "rbxasset://sounds/hit.wav",
	bass = "rbxasset://sounds/bass.wav",
	glass = "rbxasset://sounds/glassbreak.wav",
	fanfare = "rbxasset://sounds/victory.wav",
	boom = "rbxasset://sounds/impact_explosion_01.mp3",
})

-- Gun sound packs (Settings): a pitch and loudness scale over every gun's
-- voice, plus an extra layer or a dropped tail.
export type GunPack = {
	read pitch: number,
	read volume: number,
	read boom: boolean, -- a deep extra report up close
	read ping: boolean, -- an electronic edge (Retro)
	read tail: boolean, -- false drops the echo
}

SoundBank.GUN_PACKS = table.freeze({
	Classic = table.freeze({ pitch = 1, volume = 1, boom = false, ping = false, tail = true }),
	Heavy = table.freeze({ pitch = 0.9, volume = 1.2, boom = true, ping = false, tail = true }),
	Retro = table.freeze({ pitch = 1.25, volume = 0.85, boom = false, ping = true, tail = false }),
	Muffled = table.freeze({ pitch = 1, volume = 0.6, boom = false, ping = false, tail = false }),
} :: { [string]: GunPack })
SoundBank.GUN_PACK_ORDER = table.freeze({ "Classic", "Heavy", "Retro", "Muffled" })

-- Hit-marker and kill-confirm choices: source and pitch.
type Choice = { read source: string, read speed: number, read volume: number }
SoundBank.HIT_SOUNDS = table.freeze({
	Click = table.freeze({ source = "click", speed = 2.2, volume = 0.5 }),
	Ping = table.freeze({ source = "ping", speed = 1.6, volume = 0.35 }),
	Snap = table.freeze({ source = "snap", speed = 1.2, volume = 0.5 }),
	Tick = table.freeze({ source = "tick", speed = 1.4, volume = 0.5 }),
	Thud = table.freeze({ source = "thud", speed = 1.3, volume = 0.45 }),
} :: { [string]: Choice })
SoundBank.HIT_SOUND_ORDER = table.freeze({ "Click", "Ping", "Snap", "Tick", "Thud" })
SoundBank.KILL_SOUNDS = table.freeze({
	Chime = table.freeze({ source = "click", speed = 1.3, volume = 0.8 }),
	Ping = table.freeze({ source = "ping", speed = 0.9, volume = 0.5 }),
	Bass = table.freeze({ source = "bass", speed = 1.4, volume = 0.6 }),
	Glass = table.freeze({ source = "glass", speed = 1.6, volume = 0.35 }),
	Fanfare = table.freeze({ source = "fanfare", speed = 1.6, volume = 0.35 }),
} :: { [string]: Choice })
SoundBank.KILL_SOUND_ORDER = table.freeze({ "Chime", "Ping", "Bass", "Glass", "Fanfare" })

-- Distance bands for gunfire (studs from the listener).
SoundBank.CLOSE_RANGE = 60
SoundBank.MID_RANGE = 250

export type Surface = "Concrete" | "Metal" | "Wood" | "Glass" | "Dirt" | "Grass" | "Water"
export type Stance = "Walk" | "Sprint" | "Crouch"
export type HitKind = "Body" | "Head" | "Kill"
export type UiKind = "Hover" | "Select" | "Back"
export type Announcement =
	"MatchStart"
	| "OneMinute"
	| "LeadTaken"
	| "LeadLost"
	| "Victory"
	| "Defeat"
	| "Draw"

type Identity = { read recording: Recording, read pitch: number, read volume: number }

local R = SoundBank.RECORDINGS

local function voice(from: Recording, pitch: number, volume: number): Identity
	return table.freeze({ recording = from, pitch = pitch, volume = volume })
end

-- Every gun's own voice: which recording, how it is pitched and how loud it is.
local VOICES: { [string]: Identity } = {
	WardenM5 = voice(R.M4, 1, 0.6),
	KR7 = voice(R.Ak, 1, 0.66),
	CorsairC8 = voice(R.M4Street, 1.08, 0.6),
	Tribune762 = voice(R.Galil, 0.9, 0.7),
	KiteB9 = voice(R.Aug, 1, 0.6),
	RidgebackBR = voice(R.Car16, 1.04, 0.62),
	Vexa9 = voice(R.Uzi, 1.05, 0.5),
	Kestrel45 = voice(R.UziClose, 0.88, 0.54),
	WispPDW = voice(R.AugShort, 1.28, 0.48),
	HammerLMG = voice(R.AkDry, 0.86, 0.72),
	Halberd338 = voice(R.BarrettB, 1.14, 0.9),
	Bastion50 = voice(R.Barrett, 0.92, 1),
	Marshal14 = voice(R.M4Deep, 0.84, 0.75),
	Drover44 = voice(R.MagnumB, 0.82, 0.75),
	Breaker12 = voice(R.Shotgun, 1, 0.8),
	Raptor12 = voice(R.Shotgun, 1.14, 0.75),
	Twinbore10 = voice(R.ShotgunHeavy, 0.88, 0.85),
	P9Service = voice(R.Beretta, 1, 0.5),
	HornetMP = voice(R.Beretta, 1.16, 0.46),
	Mag44 = voice(R.Magnum, 1, 0.65),
}

-- A gun without its own entry borrows its class's voice.
local CLASS_VOICE: { [string]: Identity } = {
	AssaultRifle = VOICES.WardenM5,
	BurstRifle = VOICES.RidgebackBR,
	SMG = VOICES.Vexa9,
	Sniper = VOICES.Halberd338,
	Marksman = VOICES.Marshal14,
	Shotgun = VOICES.Breaker12,
	LMG = VOICES.HammerLMG,
	Pistol = VOICES.P9Service,
}

local MATERIAL_SURFACE: { [string]: Surface } = {
	Concrete = "Concrete",
	Slate = "Concrete",
	Brick = "Concrete",
	Cobblestone = "Concrete",
	Pavement = "Concrete",
	Marble = "Concrete",
	Granite = "Concrete",
	Basalt = "Concrete",
	Asphalt = "Concrete",
	SmoothPlastic = "Concrete",
	Plastic = "Concrete",
	Neon = "Concrete",
	Metal = "Metal",
	DiamondPlate = "Metal",
	CorrodedMetal = "Metal",
	Foil = "Metal",
	Wood = "Wood",
	WoodPlanks = "Wood",
	Fabric = "Wood",
	Leather = "Wood",
	Cardboard = "Wood",
	Glass = "Glass",
	Ice = "Glass",
	Glacier = "Glass",
	Sand = "Dirt",
	Ground = "Dirt",
	Mud = "Dirt",
	Rock = "Dirt",
	Salt = "Dirt",
	Sandstone = "Dirt",
	Grass = "Grass",
	LeafyGrass = "Grass",
	Snow = "Grass",
	Water = "Water",
}

local SURFACE_STEP_SPEED: { [Surface]: number } = {
	Concrete = 1.0,
	Metal = 1.35,
	Wood = 0.85,
	Glass = 1.5,
	Dirt = 0.75,
	Grass = 0.65,
	Water = 0.6,
}

local SURFACE_IMPACT: { [Surface]: { from: Recording, volume: number, speed: number } } = {
	Concrete = { from = R.Wall, volume = 0.25, speed = 1.15 },
	Metal = { from = R.Metal, volume = 0.25, speed = 1.2 },
	Wood = { from = R.Wood, volume = 0.25, speed = 1 },
	Glass = { from = R.Metal, volume = 0.18, speed = 1.9 },
	Dirt = { from = R.Dirt, volume = 0.2, speed = 1 },
	Grass = { from = R.Dirt, volume = 0.16, speed = 0.8 },
	Water = { from = R.Dirt, volume = 0.1, speed = 1.3 },
}

local STANCE_STEP_VOLUME: { [Stance]: number } = { Walk = 0.35, Sprint = 0.6, Crouch = 0.12 }
SoundBank.ENEMY_STEP_BOOST = 1.4 -- the GDD: enemies louder than team-mates

local function layer(name: string, source: string, volume: number, speed: number): Layer
	local made: Layer = { name = name, source = source, volume = volume, speed = speed }
	return table.freeze(made)
end

export type WeaponLike = { read id: string, read class: string, read suppressed: boolean? }

local function pack(id: string?): GunPack
	return (id and SoundBank.GUN_PACKS[id]) or SoundBank.GUN_PACKS.Classic
end

-- Whether a weapon has a recording of its own (the tests check every one does).
function SoundBank.hasVoice(id: string): boolean
	return VOICES[id] ~= nil
end

-- The weapon's voice: its recording, base pitch and loudness, in a pack.
function SoundBank.identity(weapon: WeaponLike, packId: string?): Identity
	local own = VOICES[weapon.id] or CLASS_VOICE[weapon.class] or CLASS_VOICE.AssaultRifle
	local chosen = pack(packId)
	return {
		recording = own.recording,
		pitch = own.pitch * chosen.pitch,
		volume = own.volume * chosen.volume,
	}
end

-- How much of a shot plays before it fades: long enough for the echo, short
-- enough that a full-auto burst does not pile up dozens of voices.
local SHOT_SECONDS = 1.1
local SHORT_SHOT_SECONDS = 0.35 -- packs without a tail
local MID_MUFFLE = 8 -- decibels
local FAR_MUFFLE = 20

-- Layers for one shot heard from `distance` studs. Close shots are sharp and
-- full; further away the crack dulls until only the echo carries. A suppressor
-- swaps in a suppressed recording, silent from far away. The pack adds a deep
-- boom or an electronic edge up close, or drops the tail.
function SoundBank.shot(weapon: WeaponLike, distance: number, packId: string?): { Layer }
	local own = SoundBank.identity(weapon, packId)
	local chosen = pack(packId)
	local layers: { Layer } = {}
	local seconds = if chosen.tail then SHOT_SECONDS else SHORT_SHOT_SECONDS
	local close = distance < SoundBank.CLOSE_RANGE
	if weapon.suppressed then
		if distance < SoundBank.MID_RANGE then
			local scale = if close then 0.45 else 0.2
			table.insert(
				layers,
				real("Body", R.Suppressed, own.volume * scale, 0.8 + 0.2 * own.pitch, seconds)
			)
		end
		return layers
	end
	if close then
		table.insert(layers, real("Body", own.recording, own.volume, own.pitch, seconds))
		if chosen.boom then
			table.insert(layers, layer("Boom", SoundBank.SOURCES.boom, own.volume * 0.5, own.pitch))
		end
		if chosen.ping then
			table.insert(layers, layer("Edge", SoundBank.SOURCES.ping, 0.15, own.pitch))
		end
	elseif distance < SoundBank.MID_RANGE then
		table.insert(
			layers,
			real("Body", own.recording, own.volume * 0.75, own.pitch * 0.98, seconds, MID_MUFFLE)
		)
	else
		-- Far away only the echo carries; a pack without one still keeps it faint.
		local tail = if chosen.tail then 0.45 else 0.2
		table.insert(
			layers,
			real("Tail", R.GalilFar, own.volume * tail, own.pitch * 0.9, SHOT_SECONDS, FAR_MUFFLE)
		)
	end
	return layers
end

export type HandlingKind = "MagOut" | "MagIn" | "Rack" | "Pump" | "Shell" | "Draw" | "Dry"

-- Big guns clunk lower than small ones.
local HANDLING_PITCH: { [string]: number } = {
	Pistol = 1.15,
	SMG = 1.05,
	AssaultRifle = 0.95,
	BurstRifle = 0.95,
	Marksman = 0.9,
	Shotgun = 0.9,
	LMG = 0.8,
	Sniper = 0.85,
}

-- The player's own hands on the gun: reloads, working the action, drawing it
-- and pulling the trigger on an empty chamber.
function SoundBank.handling(kind: HandlingKind, class: string): Layer
	local pitch = HANDLING_PITCH[class] or 1
	if kind == "Dry" then
		return layer("Dry", SoundBank.SOURCES.click, 0.5, 1.8)
	elseif kind == "Draw" then
		return real("Draw", R.Cloth, 0.12, 1.1)
	end
	local volume = if kind == "MagIn" then 0.45 else 0.35
	return real(kind, (R :: any)[kind], volume, pitch)
end

-- A window going in.
function SoundBank.glass(): Layer
	return layer("Glass", SoundBank.SOURCES.glass, 0.7, 1)
end

export type BreakKind = "Glass" | "Pottery" | "Wood" | "Cardboard" | "Produce"

local BREAKS: { [string]: { Layer } } = {
	Glass = {
		real("BreakGlass", R.Bulb, 0.3, 1.1),
		layer("BreakGlass", SoundBank.SOURCES.glass, 0.35, 1.5),
	},
	Pottery = { real("BreakPottery", R.Pottery, 0.55, 1.05) },
	Wood = { real("BreakWood", R.Splinter, 0.55, 1) },
	Cardboard = { real("BreakBox", R.Box, 0.5, 1.15) },
	Produce = { real("BreakSoft", R.Stomp, 0.3, 1.5), real("BreakSoft", R.Dirt, 0.3, 1.3) },
}

-- Something other than a window going to pieces.
function SoundBank.breaking(kind: string): { Layer }
	return BREAKS[kind] or BREAKS.Wood
end

-- A round passing close to the player's head.
function SoundBank.whiz(): Layer
	return real("Whiz", R.Whiz, 0.4, 1.1)
end

-- What to play when a recording could not load: a bundled sound of the same kind.
local BACKUPS: { [string]: { source: string, speed: number } } = {
	Body = { source = "blast", speed = 3 },
	Tail = { source = "blast", speed = 1.8 },
	ImpactBody = { source = "click", speed = 0.7 },
	Whiz = { source = "snap", speed = 2 },
	BreakGlass = { source = "glass", speed = 1.6 },
	BreakPottery = { source = "glass", speed = 0.8 },
	BreakWood = { source = "snap", speed = 0.6 },
	BreakBox = { source = "thud", speed = 0.8 },
	BreakSoft = { source = "thud", speed = 1.2 },
	LandFloor = { source = "step", speed = 0.6 },
	Gear = { source = "step", speed = 1.6 },
	Drop = { source = "thud", speed = 0.7 },
}
function SoundBank.backup(failed: Layer): Layer
	local choice = BACKUPS[failed.name]
	local isImpact = string.sub(failed.name, 1, 6) == "Impact"
	local source = if choice then choice.source elseif isImpact then "blast" else "click"
	local speed = if choice then choice.speed elseif isImpact then 7 else 1.2
	return layer(
		failed.name,
		(SoundBank.SOURCES :: any)[source],
		math.min(failed.volume, 0.6),
		speed * failed.speed
	)
end

-- Every recording's id, for loading them before the first match.
function SoundBank.recordingIds(): { string }
	local seen: { [string]: boolean } = {}
	local ids: { string } = {}
	for _, item in SoundBank.RECORDINGS :: { [string]: Recording } do
		if not seen[item.id] then
			seen[item.id] = true
			table.insert(ids, item.id)
		end
	end
	return ids
end

-- Which of the seven surfaces a Roblox material name sounds like.
function SoundBank.surface(materialName: string): Surface
	return MATERIAL_SURFACE[materialName] or "Concrete"
end

-- A bullet striking a surface, or a body (armour, never flesh: no gore).
function SoundBank.impact(materialName: string, onCharacter: boolean): Layer
	if onCharacter then
		return real("ImpactBody", R.Body, 0.3, 1.1)
	end
	local surface = SoundBank.surface(materialName)
	if surface == "Water" then
		return layer("ImpactWater", SoundBank.SOURCES.water, 0.4, 1.4)
	end
	local hit = SURFACE_IMPACT[surface]
	return real(`Impact{surface}`, hit.from, hit.volume, hit.speed)
end

function SoundBank.footstep(materialName: string, stance: Stance, enemy: boolean): Layer
	local surface = SoundBank.surface(materialName)
	local volume = STANCE_STEP_VOLUME[stance] * (if enemy then SoundBank.ENEMY_STEP_BOOST else 1)
	local source = if surface == "Water" then SoundBank.SOURCES.water else SoundBank.SOURCES.step
	return layer(`Step{surface}`, source, volume, SURFACE_STEP_SPEED[surface])
end

-- Studs travelled between footsteps.
function SoundBank.stride(stance: Stance): number
	return if stance == "Sprint" then 7 elseif stance == "Crouch" then 4 else 5
end

-- What the floor adds when boots push off it or come down on it.
local LAND_FLOOR: { [Surface]: { from: Recording, volume: number, speed: number } } = {
	Concrete = { from = R.Stomp, volume = 0.35, speed = 1 },
	Metal = { from = R.Metal, volume = 0.3, speed = 0.7 },
	Wood = { from = R.Wood, volume = 0.45, speed = 0.65 },
	Glass = { from = R.Stomp, volume = 0.3, speed = 1.3 },
	Dirt = { from = R.Dirt, volume = 0.45, speed = 0.8 },
	Grass = { from = R.Dirt, volume = 0.35, speed = 0.7 },
}

local JUMP_STEP = 0.5
local JUMP_GEAR = 0.22
local HEAVY_FALL = 60 -- studs per second: as loud as a landing gets

local function boost(enemy: boolean): number
	return if enemy then SoundBank.ENEMY_STEP_BOOST else 1
end

-- Pushing off: the boots on that floor, and the kit shifting.
function SoundBank.jump(materialName: string, enemy: boolean): { Layer }
	local surface = SoundBank.surface(materialName)
	local source = if surface == "Water" then SoundBank.SOURCES.water else SoundBank.SOURCES.step
	return {
		layer("JumpStep", source, JUMP_STEP * boost(enemy), SURFACE_STEP_SPEED[surface] * 0.85),
		real("Gear", R.Cloth, JUMP_GEAR * boost(enemy), 1.25),
	}
end

-- Coming down at `fallSpeed`: a thump, the floor itself, and the kit.
function SoundBank.land(fallSpeed: number, materialName: string, enemy: boolean): { Layer }
	local strength = math.clamp(fallSpeed / HEAVY_FALL, 0.2, 1)
	local loud = (0.4 + 0.6 * strength) * boost(enemy)
	local layers = { layer("Land", SoundBank.SOURCES.land, 0.6 * loud, 1.1 - 0.2 * strength) }
	local surface = SoundBank.surface(materialName)
	if surface == "Water" then
		table.insert(layers, layer("LandWater", SoundBank.SOURCES.water, 0.5 * loud, 1))
	else
		local floor = LAND_FLOOR[surface]
		table.insert(layers, real("LandFloor", floor.from, floor.volume * loud, floor.speed))
	end
	table.insert(layers, real("Gear", R.Cloth, 0.25 * loud, 0.95))
	return layers
end

-- A soldier dropping to the ground.
function SoundBank.fall(materialName: string): { Layer }
	local layers = SoundBank.land(HEAVY_FALL, materialName, false)
	table.insert(layers, real("Drop", R.Body, 0.3, 0.7))
	return layers
end

-- A hit marker (body or head, from the chosen hit sound) or a kill confirm
-- (from the chosen kill sound). Headshots ring higher.
function SoundBank.hit(kind: HitKind, hitSound: string?, killSound: string?): Layer
	local choice: Choice
	if kind == "Kill" then
		choice = (killSound and SoundBank.KILL_SOUNDS[killSound]) or SoundBank.KILL_SOUNDS.Chime
	else
		choice = (hitSound and SoundBank.HIT_SOUNDS[hitSound]) or SoundBank.HIT_SOUNDS.Click
	end
	local speed = if kind == "Head" then choice.speed * 1.45 else choice.speed
	return layer(`Hit{kind}`, (SoundBank.SOURCES :: any)[choice.source], choice.volume, speed)
end

-- The notes of the level-up call, in order.
function SoundBank.levelUp(): { Layer }
	local chime = SoundBank.KILL_SOUNDS.Chime
	local notes = {}
	for index, step in { 1, 1.26, 1.5 } do
		notes[index] =
			layer(`LevelUp{index}`, (SoundBank.SOURCES :: any)[chime.source], 0.5, chime.speed * step)
	end
	return notes
end

function SoundBank.ui(kind: UiKind): Layer
	local speed = if kind == "Hover" then 3 elseif kind == "Back" then 1.5 else 2
	return layer(`Ui{kind}`, SoundBank.SOURCES.click, if kind == "Hover" then 0.08 else 0.25, speed)
end

-- Announcer lines are on-screen text plus a tone until a voice is recorded.
local ANNOUNCEMENT_TEXT: { [Announcement]: string } = {
	MatchStart = "MATCH START",
	OneMinute = "ONE MINUTE LEFT",
	LeadTaken = "WE HAVE THE LEAD",
	LeadLost = "WE LOST THE LEAD",
	Victory = "VICTORY",
	Defeat = "DEFEAT",
	Draw = "DRAW",
}

function SoundBank.announcement(kind: Announcement): (string, Layer)
	local good = kind == "LeadTaken" or kind == "Victory" or kind == "MatchStart"
	return ANNOUNCEMENT_TEXT[kind],
		layer(`Announce{kind}`, SoundBank.SOURCES.click, 0.6, if good then 1.8 else 0.9)
end

return SoundBank
