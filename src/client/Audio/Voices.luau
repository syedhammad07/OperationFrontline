--!strict
-- Turns SoundBank's layers into playing sounds. The local player's own actions
-- play flat; everything else plays where it happens, fades with distance and
-- is dulled by walls in between. A cap on voices, and on copies of one sound
-- at the same instant, keeps a firefight from stacking hundreds of them.
-- Recordings are loaded before the first match; one that cannot load is
-- swapped for a bundled sound.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Mixer = require(script.Parent.Mixer)
local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)
local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)
local SettingsModule = require(ReplicatedStorage.Shared.Settings.Settings)

type Category = SettingsModule.Category

local Voices = {}

local LIFETIME_SECONDS = 3 -- backstop: a voice is normally freed when its sound ends
local FADE_SECONDS = 0.18
local MAX_VOICES = 56
-- World sounds (impacts, others' footsteps and shots) stop here, leaving the
-- rest of the voices for the player's own shots and hit confirms.
local WORLD_VOICES = 36
local CROWD_SECONDS = 0.05 -- a shotgun's pellets land together:
local CROWD = 3 -- this many of one sound within that time say enough
local SWAY = 0.05 -- pitch wanders this much either way, so no two are the same
local GUN_SWAY = 0.015
-- How far a kind of sound carries, in studs.
local CARRIES: { [string]: number } = { weapons = 700, effects = 220 }
local FULL_VOLUME = 8 -- studs within which it is as loud as it gets

local voices = 0
local failed: { [string]: boolean } = {}
local crowds: { [string]: { at: number, count: number } } = {}
local random = Random.new()

local function isCrowded(name: string): boolean
	local now = os.clock()
	local crowd = crowds[name]
	if not crowd or now - crowd.at > CROWD_SECONDS then
		crowds[name] = { at = now, count = 1 }
		return false
	end
	crowd.count += 1
	return crowd.count > CROWD
end

local function dull(sound: Sound, decibels: number)
	if decibels <= 0 then
		return
	end
	local muffle = Instance.new("EqualizerSoundEffect")
	muffle.LowGain, muffle.MidGain, muffle.HighGain = 0, -decibels / 3, -decibels
	muffle.Parent = sound
end

-- Hangs the sound in the world, or on the player's ears; returns what to destroy.
local function place(sound: Sound, position: Vector3?, category: Category): Instance
	if not position then
		sound.Parent = SoundService
		return sound
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = sound.Name
	attachment.WorldPosition = position
	attachment.Parent = Workspace.Terrain
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = FULL_VOLUME
	sound.RollOffMaxDistance = CARRIES[category] or CARRIES.weapons
	sound.Parent = attachment
	return attachment
end

-- `position` nil = the local player's own sound (flat, high priority).
-- `category` picks the volume setting it follows.
function Voices.play(wanted: SoundBank.Layer, position: Vector3?, category: Category)
	local layer = if failed[wanted.source] then SoundBank.backup(wanted) else wanted
	local limit = if position then WORLD_VOICES else MAX_VOICES
	local loudness = SettingsClient.loudness(category)
	if voices >= limit or loudness <= 0 or (position and isCrowded(layer.name)) then
		return
	end
	local walls = if position then Mixer.muffle(position) else 0
	local sway = if category == "weapons" then GUN_SWAY elseif category == "effects" then SWAY else 0
	local sound = Instance.new("Sound")
	sound.Name = layer.name
	sound.SoundId = layer.source
	sound.Volume = layer.volume * loudness * (if walls > 0 then Mixer.WALL_VOLUME else 1)
	sound.PlaybackSpeed = layer.speed * (1 + random:NextNumber(-sway, sway))
	if category ~= "interface" then
		sound.SoundGroup = Mixer.world()
	end
	dull(sound, math.max(layer.muffle or 0, walls))
	local holder = place(sound, position, category)
	voices += 1
	local released = false
	local function release()
		if not released then
			released = true
			voices -= 1
		end
	end
	sound.Ended:Once(function()
		release()
		holder:Destroy()
	end)
	holder.Destroying:Once(release)
	if layer.start then
		sound.TimePosition = layer.start
	end
	sound:Play()
	local length = layer.length
	if length then
		-- Cut long recordings short with a fade, so automatic fire stays clean.
		task.delay(length / layer.speed, function()
			if not released then
				TweenService:Create(sound, TweenInfo.new(FADE_SECONDS), { Volume = 0 }):Play()
				Debris:AddItem(holder, FADE_SECONDS)
			end
		end)
	end
	Debris:AddItem(holder, LIFETIME_SECONDS)
end

function Voices.playAll(layers: { SoundBank.Layer }, position: Vector3?, category: Category)
	for _, layer in layers do
		Voices.play(layer, position, category)
	end
end

local turns: { [string]: number } = {}

-- The next take of a sound that has several, so none plays twice running.
function Voices.nextTake(name: string): number
	local turn = (turns[name] or 0) + 1
	turns[name] = turn
	return turn
end

-- Fetches every recording once, noting any that Roblox refuses to serve.
function Voices.preload()
	local sounds: { Instance } = {}
	for _, id in SoundBank.recordingIds() do
		local sound = Instance.new("Sound")
		sound.SoundId = id
		table.insert(sounds, sound)
	end
	ContentProvider:PreloadAsync(sounds, function(id: string, status: Enum.AssetFetchStatus)
		if status ~= Enum.AssetFetchStatus.Success then
			failed[id] = true
			warn(`[Voices] {id} did not load ({status.Name}); using a bundled sound`)
		end
	end)
	for _, sound in sounds do
		sound:Destroy()
	end
end

return Voices
