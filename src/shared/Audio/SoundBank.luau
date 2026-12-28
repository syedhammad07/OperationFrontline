--!strict
-- What every game sound is made of (GDD, Sound design), as data: each event
-- becomes a list of layers (source, volume, playback speed). The client's
-- AudioController plays them; keeping the choices here makes them testable.
--
-- The recordings themselves, and how each was measured, are in Recordings. If
-- one cannot load, SoundBank.backup gives a bundled sound instead.

local Recordings = require("./Recordings")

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

type Recording = Recordings.Recording

SoundBank.RECORDINGS = Recordings.NAMED

local LOUDNESS = 300 -- the PlaybackLoudness every recording is levelled to

function SoundBank.real(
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

local real = SoundBank.real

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

export type Surface =
	"Concrete"
	| "Tile"
	| "Metal"
	| "Wood"
	| "Glass"
	| "Dirt"
	| "Gravel"
	| "Grass"
	| "Snow"
	| "Water"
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
	PennantA2 = voice(R.Car16, 0.92, 0.62),
	FalchionF7 = voice(R.AugShort, 1, 0.58),
	Harrier300 = voice(R.Suppressed, 1, 0.5),
	Moray74 = voice(R.AkDry, 1.1, 0.62),
	Atlas68 = voice(R.Galil, 1.04, 0.68),
	Sabre3 = voice(R.Aug, 1.14, 0.6),
	Duet2 = voice(R.GalilFar, 1.06, 0.68),
	Volley5 = voice(R.M4Street, 1.22, 0.56),
	Cadence4 = voice(R.AkDry, 1.24, 0.58),
	RapierBR = voice(R.Car16, 0.8, 0.7),
	Cicada10 = voice(R.Uzi, 1.19, 0.48),
	Barrow9 = voice(R.Uzi, 0.92, 0.52),
	Tansy40 = voice(R.UziClose, 1.01, 0.56),
	Drumlin45 = voice(R.Uzi, 0.8, 0.6),
	Asp57 = voice(R.AugShort, 1.14, 0.46),
	Heron308 = voice(R.BarrettB, 1.27, 0.85),
	Whisper300 = voice(R.Suppressed, 0.82, 0.75),
	Talon7 = voice(R.BarrettB, 1, 0.85),
	Halyard416 = voice(R.Barrett, 1.05, 0.95),
	Scythe50 = voice(R.Barrett, 0.8, 1),
	Pilgrim30 = voice(R.M4, 0.87, 0.78),
	CondorSR = voice(R.M4Deep, 1.02, 0.7),
	VesperBP = voice(R.Aug, 0.84, 0.72),
	Ranger65 = voice(R.GalilFar, 0.93, 0.8),
	Scout7 = voice(R.MagnumB, 0.95, 0.72),
	Mauler8 = voice(R.ShotgunHeavy, 1.01, 0.85),
	Cyclone12 = voice(R.Shotgun, 1.27, 0.72),
	Sawtooth20 = voice(R.ShotgunHeavy, 1.14, 0.8),
	Tandem12 = voice(R.Shotgun, 0.86, 0.8),
	Coachman12 = voice(R.ShotgunHeavy, 1.27, 0.82),
	Rampart556 = voice(R.M4Deep, 1.2, 0.66),
	Goliath762 = voice(R.GalilFar, 0.8, 0.8),
	Torrent6 = voice(R.M4, 1.24, 0.62),
	Paxton08 = voice(R.Ak, 0.82, 0.74),
	Bulwark8 = voice(R.AkDry, 0.98, 0.78),
	Pike45 = voice(R.Beretta, 0.86, 0.6),
	Gavel357 = voice(R.Magnum, 1.14, 0.62),
	Colossus50 = voice(R.MagnumB, 1.08, 0.75),
	Quill7 = voice(R.Magnum, 1.28, 0.52),
	Trident9 = voice(R.Beretta, 1.29, 0.46),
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
	Marble = "Tile",
	CeramicTiles = "Tile",
	ClayRoofTiles = "Tile",
	RoofShingles = "Tile",
	Plaster = "Concrete",
	Limestone = "Concrete",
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
	Pebble = "Gravel",
	Salt = "Dirt",
	Sandstone = "Dirt",
	Grass = "Grass",
	LeafyGrass = "Grass",
	Carpet = "Grass",
	Snow = "Snow",
	Water = "Water",
}

-- Which takes a floor uses, and how they are pitched. Glass and tiles ring
-- higher than a pavement under the same boot.
local SURFACE_STEP: { [Surface]: { takes: string, speed: number, volume: number } } = {
	Concrete = { takes = "Hard", speed = 1, volume = 1 },
	Tile = { takes = "Hard", speed = 1.22, volume = 1 },
	Glass = { takes = "Hard", speed = 1.45, volume = 0.9 },
	Metal = { takes = "Metal", speed = 1, volume = 0.9 },
	Wood = { takes = "Wood", speed = 0.9, volume = 0.85 },
	Dirt = { takes = "Dirt", speed = 0.9, volume = 0.75 },
	Gravel = { takes = "Gravel", speed = 1, volume = 0.9 },
	Grass = { takes = "Grass", speed = 0.9, volume = 0.6 },
	Snow = { takes = "Snow", speed = 0.9, volume = 0.75 },
	Water = { takes = "Water", speed = 1, volume = 0.9 },
}

local SURFACE_IMPACT: { [Surface]: { takes: string, volume: number, speed: number } } = {
	Concrete = { takes = "Hard", volume = 0.25, speed = 1.15 },
	Tile = { takes = "Hard", volume = 0.25, speed = 1.35 },
	Metal = { takes = "Metal", volume = 0.25, speed = 1.1 },
	Wood = { takes = "Wood", volume = 0.25, speed = 1 },
	Glass = { takes = "Glass", volume = 0.22, speed = 1.2 },
	Dirt = { takes = "Dirt", volume = 0.2, speed = 1 },
	Gravel = { takes = "Dirt", volume = 0.22, speed = 1.2 },
	Grass = { takes = "Dirt", volume = 0.16, speed = 0.8 },
	Snow = { takes = "Dirt", volume = 0.14, speed = 0.7 },
	Water = { takes = "Dirt", volume = 0.1, speed = 1.3 },
}

-- Against the guns' 0.5 to 1: there to be listened for, never in the way.
local STANCE_STEP_VOLUME: { [Stance]: number } = { Walk = 0.11, Sprint = 0.2, Crouch = 0.04 }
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
	JumpStep = { source = "land", speed = 1.3 },
	Slide = { source = "land", speed = 0.7 },
	Ricochet = { source = "ping", speed = 1.8 },
	Door = { source = "thud", speed = 0.6 },
	Grab = { source = "snap", speed = 0.9 },
	Swing = { source = "snap", speed = 0.7 },
	Strike = { source = "thud", speed = 1 },
}
function SoundBank.backup(failed: Layer): Layer
	local choice = BACKUPS[failed.name]
	local isImpact = string.sub(failed.name, 1, 6) == "Impact"
	local isStep = string.sub(failed.name, 1, 4) == "Step"
	local source = if choice
		then choice.source
		elseif isImpact then "blast"
		elseif isStep then "land"
		else "click"
	local speed = if choice then choice.speed elseif isImpact then 7 elseif isStep then 1.5 else 1.2
	return layer(
		failed.name,
		(SoundBank.SOURCES :: any)[source],
		math.min(failed.volume, 0.6),
		speed * failed.speed
	)
end

-- Every recording's id, for loading them before the first match.
function SoundBank.recordingIds(): { string }
	return Recordings.ids()
end

-- Which surface a Roblox material name sounds like.
function SoundBank.surface(materialName: string): Surface
	return MATERIAL_SURFACE[materialName] or "Concrete"
end

-- One take out of several: any whole number, counted round.
local function pickTake(takes: { Recording }, take: number?): Recording
	return takes[((take or 1) - 1) % #takes + 1]
end

-- A bullet striking a surface, or a body (armour, never flesh: no gore).
function SoundBank.impact(materialName: string, onCharacter: boolean, take: number?): Layer
	if onCharacter then
		return real("ImpactBody", R.Body, 0.3, 1.1)
	end
	local surface = SoundBank.surface(materialName)
	if surface == "Water" then
		return layer("ImpactWater", SoundBank.SOURCES.water, 0.4, 1.4)
	end
	local hit = SURFACE_IMPACT[surface]
	return real(`Impact{surface}`, pickTake(Recordings.STRIKES[hit.takes], take), hit.volume, hit.speed)
end

-- The whine of a round glancing off something hard, or nil if it would not.
function SoundBank.ricochet(materialName: string): Layer?
	local surface = SoundBank.surface(materialName)
	if surface ~= "Metal" and surface ~= "Concrete" and surface ~= "Tile" then
		return nil
	end
	return real("Ricochet", R.Ricochet, if surface == "Metal" then 0.24 else 0.16, 1.05, 0.9)
end

-- A spent case landing by the player's boots.
function SoundBank.casing(): Layer
	return real("Casing", R.Casing, 0.05, 1.1)
end

function SoundBank.footstep(materialName: string, stance: Stance, enemy: boolean, take: number?): Layer
	local surface = SoundBank.surface(materialName)
	local floor = SURFACE_STEP[surface]
	local volume = STANCE_STEP_VOLUME[stance]
		* floor.volume
		* (if enemy then SoundBank.ENEMY_STEP_BOOST else 1)
	return real(`Step{surface}`, pickTake(Recordings.STEPS[floor.takes], take), volume, floor.speed)
end

-- Going down on one hip: boots and cloth, or stones thrown up on loose ground.
function SoundBank.slide(materialName: string, enemy: boolean): { Layer }
	local surface = SoundBank.surface(materialName)
	local loose = surface == "Gravel" or surface == "Dirt" or surface == "Snow"
	local loud = if enemy then SoundBank.ENEMY_STEP_BOOST else 1
	local layers = { real("Slide", R.SlideCloth, 0.2 * loud, 0.95) }
	if loose then
		table.insert(layers, real("Slide", R.SlideGravel, 0.16 * loud, if surface == "Snow" then 0.75 else 1))
	end
	return layers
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
	Tile = { from = R.Stomp, volume = 0.35, speed = 1.15 },
	Glass = { from = R.Stomp, volume = 0.3, speed = 1.3 },
	Dirt = { from = R.Dirt, volume = 0.45, speed = 0.8 },
	Gravel = { from = R.SlideGravel, volume = 0.2, speed = 1.3 },
	Snow = { from = R.Dirt, volume = 0.3, speed = 0.6 },
	Grass = { from = R.Dirt, volume = 0.35, speed = 0.7 },
}

local JUMP_STEP = 1.1 -- against a walking step
local JUMP_GEAR = 0.22
local HEAVY_FALL = 60 -- studs per second: as loud as a landing gets

local function boost(enemy: boolean): number
	return if enemy then SoundBank.ENEMY_STEP_BOOST else 1
end

-- Pushing off: the boots on that floor, and the kit shifting.
function SoundBank.jump(materialName: string, enemy: boolean): { Layer }
	local floor = SURFACE_STEP[SoundBank.surface(materialName)]
	local volume = STANCE_STEP_VOLUME.Sprint * JUMP_STEP * floor.volume * boost(enemy)
	return {
		real("JumpStep", Recordings.STEPS[floor.takes][1], volume, floor.speed * 0.85),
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
