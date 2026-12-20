--!strict
-- Music (docs/M6_DESIGN.md, Settings): plays the chosen track on the home
-- screen (Menu music) and, if switched on, during play (Match music), at the
-- Music volume. When a track ends the next one in the list starts. Uses the
-- Audio API (AudioPlayer wired to AudioDeviceOutput), which Roblox recommends
-- for new audio; everything else still plays through Sound (AudioController).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Music = require(ReplicatedStorage.Shared.Audio.Music)
local SettingsModule = require(ReplicatedStorage.Shared.Settings.Settings)

local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)

local MusicPlayer = {}

local BASE_VOLUME = 0.6 -- music sits under the game at full slider
local MATCH_VOLUME = 0.5 -- and lower again while playing

local audioPlayer: AudioPlayer? = nil
local inMenu = true
local playingTrack: string? = nil -- what is loaded now
local chosenTrack: string? = nil -- the Track setting last applied

local function build(): AudioPlayer
	local folder = Instance.new("Folder")
	folder.Name = "OF_Music"
	local playerObject = Instance.new("AudioPlayer")
	playerObject.Name = "Player"
	playerObject.Looping = false
	playerObject.Parent = folder
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "Output"
	output.Parent = folder
	local wire = Instance.new("Wire")
	wire.SourceInstance = playerObject
	wire.TargetInstance = output
	wire.Parent = folder
	folder.Parent = SoundService
	return playerObject
end

local function wanted(settings: SettingsModule.Settings): boolean
	if inMenu then
		return settings.menuMusic
	end
	return settings.matchMusic
end

local function startTrack(target: AudioPlayer, trackId: string)
	local track = Music.get(trackId) or Music.TRACKS[1]
	playingTrack = track.id
	target:Stop()
	target.Asset = track.asset
	target.TimePosition = 0
	target:Play()
end

local function refresh()
	local target = audioPlayer
	if not target then
		return
	end
	local settings = SettingsClient.get()
	local loudness = SettingsModule.loudness(settings, "music")
	target.Volume = BASE_VOLUME * loudness * (if inMenu then 1 else MATCH_VOLUME)
	if not wanted(settings) or loudness <= 0 then
		target:Stop()
		return
	end
	if chosenTrack ~= settings.track or playingTrack == nil then
		-- A new choice starts that track; otherwise the list plays on.
		chosenTrack = settings.track
		startTrack(target, settings.track)
	elseif not target.IsPlaying then
		target:Play()
	end
end

-- The home screen tells the player whether menu or match music applies.
function MusicPlayer.setInMenu(value: boolean)
	if inMenu ~= value then
		inMenu = value
		refresh()
	end
end

-- The track playing now, or nil.
function MusicPlayer.current(): string?
	local target = audioPlayer
	return if target and target.IsPlaying then playingTrack else nil
end

function MusicPlayer.start()
	local target = build()
	audioPlayer = target
	target.Ended:Connect(function()
		if wanted(SettingsClient.get()) then
			startTrack(target, Music.after(playingTrack or Music.DEFAULT).id)
		end
	end)
	SettingsClient.onChanged(function()
		refresh()
	end)
end

return MusicPlayer
