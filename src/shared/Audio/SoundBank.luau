--!strict
-- What every game sound is made of (GDD, Sound design), as data: each event
-- becomes a list of layers (source, volume, playback speed). The client's
-- AudioController plays them; keeping the choices here makes them testable.
--
-- Grey box: the only sources are the few sounds that ship inside every
-- Roblox client (rbxasset://sounds/...), so weapons get their identity from
-- pitch, loudness and layering alone. The GDD's real recordings (three
-- layers per weapon, indoor and outdoor tails, a hired announcer) replace
-- these once the retention gate passes; SoundBank.PLACEHOLDER marks that.

local SoundBank = {}

SoundBank.PLACEHOLDER = true

export type Layer = {
	read name: string,
	read source: string,
	read volume: number, -- 0..10, Roblox Sound.Volume
	read speed: number, -- Sound.PlaybackSpeed: pitch and length together
}

-- Sounds bundled with the Roblox client; no upload or licence needed.
SoundBank.SOURCES = table.freeze({
	blast = "rbxasset://sounds/impact_explosion_03.mp3",
	step = "rbxasset://sounds/action_footsteps_plastic.mp3",
	land = "rbxasset://sounds/action_jump_land.mp3",
	jump = "rbxasset://sounds/action_jump.mp3",
	water = "rbxasset://sounds/impact_water.mp3",
	click = "rbxasset://sounds/volume_slider.ogg",
})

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

type Identity = { pitch: number, volume: number }

-- Each class has its own voice; weapons in a class differ by a fixed nudge.
local CLASS_VOICE: { [string]: Identity } = {
	AssaultRifle = { pitch = 3.0, volume = 0.75 },
	BurstRifle = { pitch = 3.3, volume = 0.7 },
	SMG = { pitch = 3.9, volume = 0.55 },
	Sniper = { pitch = 1.8, volume = 1.0 },
	Marksman = { pitch = 2.3, volume = 0.9 },
	Shotgun = { pitch = 1.5, volume = 0.95 },
	LMG = { pitch = 2.6, volume = 0.85 },
	Pistol = { pitch = 4.4, volume = 0.5 },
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

local SURFACE_IMPACT_SPEED: { [Surface]: number } = {
	Concrete = 7,
	Metal = 9,
	Wood = 5.5,
	Glass = 10,
	Dirt = 4.5,
	Grass = 4,
	Water = 1.4,
}

local STANCE_STEP_VOLUME: { [Stance]: number } = { Walk = 0.35, Sprint = 0.6, Crouch = 0.12 }
SoundBank.ENEMY_STEP_BOOST = 1.4 -- the GDD: enemies louder than team-mates

local function layer(name: string, source: string, volume: number, speed: number): Layer
	return table.freeze({ name = name, source = source, volume = volume, speed = speed })
end

-- A small fixed nudge from the weapon id, so two rifles never sound alike.
local function nudge(id: string): number
	local sum = 0
	for index = 1, #id do
		sum += string.byte(id, index) * index
	end
	return ((sum % 11) - 5) * 0.06 -- -0.30 .. +0.30
end

export type WeaponLike = { read id: string, read class: string, read suppressed: boolean? }

-- Fixed pitches for weapons whose id nudge lands on another weapon's voice.
local PITCH_OVERRIDE: { [string]: number } = {
	Twinbore10 = 1.56, -- between the Breaker and the Bastion
	Tribune762 = 2.7, -- deeper than the other rifles: full-power rounds
	WispPDW = 4.1, -- between the Kestrel and the Hornet
}

-- The weapon's voice: base pitch and loudness of its main report.
function SoundBank.identity(weapon: WeaponLike): Identity
	local voice = CLASS_VOICE[weapon.class] or CLASS_VOICE.AssaultRifle
	local pitch = PITCH_OVERRIDE[weapon.id] or voice.pitch + nudge(weapon.id)
	return { pitch = pitch, volume = voice.volume }
end

-- Layers for one shot heard from `distance` studs: close shots get the
-- mechanical click, the body punch and the tail; far shots only the tail.
-- A suppressor drops the tail and most of the punch.
function SoundBank.shot(weapon: WeaponLike, distance: number): { Layer }
	local voice = SoundBank.identity(weapon)
	local blast = SoundBank.SOURCES.blast
	local layers: { Layer } = {}
	local close = distance < SoundBank.CLOSE_RANGE
	if close then
		table.insert(layers, layer("Mechanism", SoundBank.SOURCES.click, 0.3, voice.pitch * 0.55))
	end
	if weapon.suppressed then
		if distance < SoundBank.MID_RANGE then
			table.insert(layers, layer("Body", blast, voice.volume * 0.3, voice.pitch * 1.35))
		end
		return layers
	end
	if close then
		table.insert(layers, layer("Body", blast, voice.volume, voice.pitch))
		table.insert(layers, layer("Tail", blast, voice.volume * 0.35, voice.pitch * 0.6))
	elseif distance < SoundBank.MID_RANGE then
		table.insert(layers, layer("Body", blast, voice.volume * 0.55, voice.pitch * 0.9))
		table.insert(layers, layer("Tail", blast, voice.volume * 0.3, voice.pitch * 0.55))
	else
		table.insert(layers, layer("Tail", blast, voice.volume * 0.25, voice.pitch * 0.45))
	end
	return layers
end

-- Which of the seven surfaces a Roblox material name sounds like.
function SoundBank.surface(materialName: string): Surface
	return MATERIAL_SURFACE[materialName] or "Concrete"
end

-- A bullet striking a surface, or a body (armour, never flesh: no gore).
function SoundBank.impact(materialName: string, onCharacter: boolean): Layer
	if onCharacter then
		return layer("ImpactBody", SoundBank.SOURCES.click, 0.45, 0.7)
	end
	local surface = SoundBank.surface(materialName)
	if surface == "Water" then
		return layer("ImpactWater", SoundBank.SOURCES.water, 0.4, 1.4)
	end
	return layer(`Impact{surface}`, SoundBank.SOURCES.blast, 0.12, SURFACE_IMPACT_SPEED[surface])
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

function SoundBank.land(fallSpeed: number): Layer
	local strength = math.clamp(fallSpeed / 60, 0.2, 1)
	return layer("Land", SoundBank.SOURCES.land, 0.25 + 0.5 * strength, 1)
end

function SoundBank.hit(kind: HitKind): Layer
	local speed = if kind == "Head" then 3.2 elseif kind == "Kill" then 1.3 else 2.2
	return layer(`Hit{kind}`, SoundBank.SOURCES.click, if kind == "Kill" then 0.8 else 0.5, speed)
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
