--!strict
-- What the rest of the client calls to make a noise: shots, impacts, hands on
-- the gun, things breaking, hit marks, menus and announcements. SoundBank says
-- what each is made of; Voices plays it, through Mixer; BodySounds does steps.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BodySounds = require(script.Parent.BodySounds)
local Mixer = require(script.Parent.Mixer)
local Voices = require(script.Parent.Voices)
local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)
local PropSounds = require(ReplicatedStorage.Shared.Audio.PropSounds)
local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)

local AudioController = {}

type WeaponLike = SoundBank.WeaponLike

local RICOCHET_CHANCE = 0.16
local CASING_SECONDS = 0.45 -- from the breech to the floor

local function listener(): Vector3
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

-- A shot: the local player's own (no origin) or someone else's at `origin`.
function AudioController.shot(weapon: WeaponLike, origin: Vector3?)
	if origin then
		local distance = (origin - listener()).Magnitude
		Voices.playAll(SoundBank.shot(weapon, distance, SettingsClient.get().gunPack), origin, "weapons")
	else
		Voices.playAll(SoundBank.shot(weapon, 0, SettingsClient.get().gunPack), nil, "weapons")
		task.delay(CASING_SECONDS, Voices.play, SoundBank.casing(), nil, "effects")
	end
end

-- A bullet arriving; now and then one glances off something hard and whines.
function AudioController.impact(material: Enum.Material, position: Vector3, onCharacter: boolean)
	local take = Voices.nextTake(`Impact{SoundBank.surface(material.Name)}`)
	Voices.play(SoundBank.impact(material.Name, onCharacter, take), position, "effects")
	local glance = if onCharacter then nil else SoundBank.ricochet(material.Name)
	if glance and math.random() < RICOCHET_CHANCE then
		Voices.play(glance, position, "effects")
	end
end

-- Something picked up, dropped, swung or landed (PropSounds): the player's own
-- without a position, anybody else's with one.
function AudioController.prop(kind: string, position: Vector3?)
	Voices.playAll(PropSounds.get(kind), position, "effects")
end

-- The player's own hands: reload steps, the pump, drawing, a dry trigger.
function AudioController.handling(kind: SoundBank.HandlingKind, class: string)
	Voices.play(SoundBank.handling(kind, class), nil, "weapons")
end

function AudioController.glass(position: Vector3)
	Voices.play(SoundBank.glass(), position, "effects")
end

-- Something loose going to pieces: a pot, a crate of fruit, a lantern.
function AudioController.breaking(kind: string, position: Vector3)
	Voices.playAll(SoundBank.breaking(kind), position, "effects")
end

function AudioController.whiz(position: Vector3)
	Voices.play(SoundBank.whiz(), position, "effects")
end

function AudioController.hit(kind: SoundBank.HitKind)
	local settings = SettingsClient.get()
	Voices.play(SoundBank.hit(kind, settings.hitSound, settings.killSound), nil, "interface")
end

local LEVEL_NOTE_SECONDS = 0.13 -- between the notes

-- A rising three-note call.
function AudioController.levelUp()
	for index, note in SoundBank.levelUp() do
		task.delay(LEVEL_NOTE_SECONDS * (index - 1), Voices.play, note, nil, "interface")
	end
end

function AudioController.ui(kind: SoundBank.UiKind)
	Voices.play(SoundBank.ui(kind), nil, "interface")
end

-- Plays the tone for an announcement and returns its on-screen text.
function AudioController.announce(kind: SoundBank.Announcement): string
	local text, layer = SoundBank.announcement(kind)
	Voices.play(layer, nil, "interface")
	return text
end

function AudioController.start()
	Mixer.start()
	task.spawn(Voices.preload)
	BodySounds.start()
end

return AudioController
