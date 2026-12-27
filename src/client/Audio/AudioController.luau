--!strict
-- Plays the sounds SoundBank describes. Sounds for the local player's own
-- actions play flat (2D); everything else plays at its position in the world
-- (3D, fading with distance). A cap on voices keeps a firefight from
-- stacking hundreds of sounds. Also runs footsteps (by distance walked and
-- floor material), jumps, landings and falls, for the local player and anyone
-- within earshot, in place of Roblox's own (src/quiet). Recordings are loaded before the first match; one that cannot
-- load is swapped for a bundled sound (SoundBank.backup).

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local MovementController = require(script.Parent.Parent.Movement.MovementController)
local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)
local AirTime = require(ReplicatedStorage.Shared.Audio.AirTime)
local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)
local SettingsModule = require(ReplicatedStorage.Shared.Settings.Settings)

type Category = SettingsModule.Category

local AudioController = {}

local LIFETIME_SECONDS = 3 -- backstop: a voice is normally freed when its sound ends
local FADE_SECONDS = 0.18
local MAX_VOICES = 56
-- World sounds (impacts, others' footsteps and shots) stop here, leaving the
-- rest of the voices for the player's own shots and hit confirms.
local WORLD_VOICES = 36
local EARSHOT = 90 -- studs: other people's footsteps beyond this are skipped
local STEP_SCAN_SECONDS = 0.1
local ROLL_OFF_MAX = 700

type WeaponLike = SoundBank.WeaponLike
type Walker = { last: Vector3, travelled: number, floor: string, flight: AirTime.Flight }

local player = Players.LocalPlayer
local voices = 0
local failed: { [string]: boolean } = {} -- recordings that could not load
local walkers: { [Model]: Walker } = {}
local own = { travelled = 0, floor = "Concrete", flight = AirTime.new(), alive = false }

local function listener(): Vector3
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

-- `position` nil = the local player's own sound (flat, high priority).
-- `category` picks the volume setting it follows (M6 Settings).
local function playLayer(wanted: SoundBank.Layer, position: Vector3?, category: Category)
	local layer = if failed[wanted.source] then SoundBank.backup(wanted) else wanted
	local limit = if position then WORLD_VOICES else MAX_VOICES
	local loudness = SettingsClient.loudness(category)
	if voices >= limit or loudness <= 0 then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = layer.name
	sound.SoundId = layer.source
	sound.Volume = layer.volume * loudness
	sound.PlaybackSpeed = layer.speed
	if layer.muffle then
		local muffle = Instance.new("EqualizerSoundEffect")
		muffle.LowGain, muffle.MidGain, muffle.HighGain = 0, -layer.muffle / 3, -layer.muffle
		muffle.Parent = sound
	end
	local holder: Instance = sound
	if position then
		local attachment = Instance.new("Attachment")
		attachment.Name = layer.name
		attachment.WorldPosition = position
		attachment.Parent = Workspace.Terrain
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 8
		sound.RollOffMaxDistance = ROLL_OFF_MAX
		sound.Parent = attachment
		holder = attachment
	else
		sound.Parent = SoundService
	end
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

local function playAll(layers: { SoundBank.Layer }, position: Vector3?, category: Category)
	for _, layer in layers do
		playLayer(layer, position, category)
	end
end

-- A shot: the local player's own (no origin) or someone else's at `origin`.
function AudioController.shot(weapon: WeaponLike, origin: Vector3?)
	if origin then
		local distance = (origin - listener()).Magnitude
		playAll(SoundBank.shot(weapon, distance, SettingsClient.get().gunPack), origin, "weapons")
	else
		playAll(SoundBank.shot(weapon, 0, SettingsClient.get().gunPack), nil, "weapons")
	end
end

function AudioController.impact(material: Enum.Material, position: Vector3, onCharacter: boolean)
	playLayer(SoundBank.impact(material.Name, onCharacter), position, "effects")
end

-- The player's own hands: reload steps, the pump, drawing, a dry trigger.
function AudioController.handling(kind: SoundBank.HandlingKind, class: string)
	playLayer(SoundBank.handling(kind, class), nil, "weapons")
end

function AudioController.glass(position: Vector3)
	playLayer(SoundBank.glass(), position, "effects")
end

-- Something loose going to pieces: a pot, a crate of fruit, a lantern.
function AudioController.breaking(kind: string, position: Vector3)
	playAll(SoundBank.breaking(kind), position, "effects")
end

function AudioController.whiz(position: Vector3)
	playLayer(SoundBank.whiz(), position, "effects")
end

function AudioController.hit(kind: SoundBank.HitKind)
	local settings = SettingsClient.get()
	playLayer(SoundBank.hit(kind, settings.hitSound, settings.killSound), nil, "interface")
end

local LEVEL_NOTE_SECONDS = 0.13 -- between the notes

-- A rising three-note call.
function AudioController.levelUp()
	for index, note in SoundBank.levelUp() do
		task.delay(LEVEL_NOTE_SECONDS * (index - 1), playLayer, note, nil, "interface")
	end
end

function AudioController.ui(kind: SoundBank.UiKind)
	playLayer(SoundBank.ui(kind), nil, "interface")
end

-- Plays the tone for an announcement and returns its on-screen text.
function AudioController.announce(kind: SoundBank.Announcement): string
	local text, layer = SoundBank.announcement(kind)
	playLayer(layer, nil, "interface")
	return text
end

local function stepStance(): SoundBank.Stance?
	local stance = MovementController.stance()
	if stance == "Sprint" or stance == "TacticalSprint" then
		return "Sprint"
	elseif stance == "Crouch" then
		return "Crouch"
	elseif stance == "Walk" then
		return "Walk"
	end
	return nil -- airborne or sliding: no steps
end

local function isEnemy(model: Model): boolean
	local myTeam = player.Team
	if not myTeam then
		return true
	end
	local owner = Players:GetPlayerFromCharacter(model)
	if owner then
		return owner.Team ~= myTeam
	end
	return model:GetAttribute("Team") ~= myTeam.Name
end

-- Plays a jump or a landing, if `flight` has just come to one.
local function airSounds(
	flight: AirTime.Flight,
	floor: string,
	grounded: boolean,
	rise: number,
	position: Vector3?,
	enemy: boolean
)
	local event, fall = AirTime.step(flight, grounded, rise)
	if event == "Jump" then
		playAll(SoundBank.jump(floor, enemy), position, "effects")
	elseif event == "Land" then
		playAll(SoundBank.land(fall, floor, enemy), position, "effects")
	end
end

local function ownFootsteps(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	if humanoid.Health <= 0 then
		if own.alive then
			own.alive = false
			own.flight = AirTime.new()
			playAll(SoundBank.fall(own.floor), nil, "effects")
		end
		return
	end
	own.alive = true
	local velocity = root.AssemblyLinearVelocity
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	if grounded then
		own.floor = humanoid.FloorMaterial.Name
	end
	airSounds(own.flight, own.floor, grounded, velocity.Y, nil, false)
	if not grounded then
		return
	end
	local stance = stepStance()
	if not stance then
		return
	end
	own.travelled += Vector3.new(velocity.X, 0, velocity.Z).Magnitude * dt
	if own.travelled >= SoundBank.stride(stance) then
		own.travelled = 0
		playLayer(SoundBank.footstep(humanoid.FloorMaterial.Name, stance, false), nil, "effects")
	end
end

-- Everyone else's steps, in the world, louder for enemies (GDD).
local function otherCharacters(): { Model }
	local list: { Model } = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			table.insert(list, other.Character)
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, model in bots:GetChildren() do
			if model:IsA("Model") then
				table.insert(list, model)
			end
		end
	end
	return list
end

-- One look at somebody else: a step, a jump or a landing.
local function othersMove(model: Model, walker: Walker, humanoid: Humanoid, root: BasePart)
	local position, velocity = root.Position, root.AssemblyLinearVelocity
	local feet = position - Vector3.new(0, 2.5, 0)
	local flat = Vector3.new(position.X - walker.last.X, 0, position.Z - walker.last.Z)
	walker.last = position
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	if grounded then
		walker.floor = humanoid.FloorMaterial.Name
	end
	airSounds(walker.flight, walker.floor, grounded, velocity.Y, feet, isEnemy(model))
	if not grounded then
		return
	end
	walker.travelled += flat.Magnitude
	local stance: SoundBank.Stance = if velocity.Magnitude > 20 then "Sprint" else "Walk"
	if walker.travelled >= SoundBank.stride(stance) then
		walker.travelled = 0
		playLayer(SoundBank.footstep(walker.floor, stance, isEnemy(model)), feet, "effects")
	end
end

local function othersFootsteps()
	local ear = listener()
	local seen: { [Model]: boolean } = {}
	for _, model in otherCharacters() do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart")
		if humanoid and root and root:IsA("BasePart") then
			local position = root.Position
			local known = walkers[model]
			if humanoid.Health <= 0 then
				if known then -- heard alive a moment ago
					playAll(SoundBank.fall(known.floor), position, "effects")
				end
			elseif (position - ear).Magnitude <= EARSHOT then
				seen[model] = true
				local walker = known
					or { last = position, travelled = 0, floor = "Concrete", flight = AirTime.new() }
				walkers[model] = walker
				othersMove(model, walker, humanoid, root)
			end
		end
	end
	for model in walkers do
		if not seen[model] then
			walkers[model] = nil
		end
	end
end

-- Fetches every recording once, noting any that Roblox refuses to serve.
local function preload()
	local sounds: { Instance } = {}
	for _, id in SoundBank.recordingIds() do
		local sound = Instance.new("Sound")
		sound.SoundId = id
		table.insert(sounds, sound)
	end
	ContentProvider:PreloadAsync(sounds, function(id: string, status: Enum.AssetFetchStatus)
		if status ~= Enum.AssetFetchStatus.Success then
			failed[id] = true
			warn(`[AudioController] {id} did not load ({status.Name}); using a bundled sound`)
		end
	end)
	for _, sound in sounds do
		sound:Destroy()
	end
end

function AudioController.start()
	task.spawn(preload)
	RunService.RenderStepped:Connect(ownFootsteps)
	task.spawn(function()
		while true do
			task.wait(STEP_SCAN_SECONDS)
			othersFootsteps()
		end
	end)
end

return AudioController
