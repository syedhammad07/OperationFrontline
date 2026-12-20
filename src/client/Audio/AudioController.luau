--!strict
-- Plays the sounds SoundBank describes. Sounds for the local player's own
-- actions play flat (2D); everything else plays at its position in the world
-- (3D, fading with distance). A cap on voices keeps a firefight from
-- stacking hundreds of sounds. Also runs footsteps (by distance walked and
-- floor material, for the local player and anyone within earshot) and
-- landings. Grey box: the sources are placeholders (see SoundBank).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local MovementController = require(script.Parent.Parent.Movement.MovementController)
local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)
local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)
local SettingsModule = require(ReplicatedStorage.Shared.Settings.Settings)

type Category = SettingsModule.Category

local AudioController = {}

local LIFETIME_SECONDS = 3 -- backstop: a voice is normally freed when its sound ends
local MAX_VOICES = 32
-- World sounds (impacts, others' footsteps and shots) stop here, leaving the
-- rest of the voices for the player's own shots and hit confirms.
local WORLD_VOICES = 24
local EARSHOT = 90 -- studs: other people's footsteps beyond this are skipped
local STEP_SCAN_SECONDS = 0.1
local ROLL_OFF_MAX = 700

type WeaponLike = SoundBank.WeaponLike
type Walker = { last: Vector3, travelled: number }

local player = Players.LocalPlayer
local voices = 0
local walkers: { [Model]: Walker } = {}
local own = { travelled = 0, lastFallSpeed = 0 }

local function listener(): Vector3
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

-- `position` nil = the local player's own sound (flat, high priority).
-- `category` picks the volume setting it follows (M6 Settings).
local function playLayer(layer: SoundBank.Layer, position: Vector3?, category: Category)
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
	sound:Play()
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

function AudioController.hit(kind: SoundBank.HitKind)
	local settings = SettingsClient.get()
	playLayer(SoundBank.hit(kind, settings.hitSound, settings.killSound), nil, "interface")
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

local function ownFootsteps(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return
	end
	local velocity = root.AssemblyLinearVelocity
	if humanoid.FloorMaterial == Enum.Material.Air then
		own.lastFallSpeed = math.max(own.lastFallSpeed, -velocity.Y)
		return
	end
	if own.lastFallSpeed > 12 then
		playLayer(SoundBank.land(own.lastFallSpeed), nil, "effects")
	end
	own.lastFallSpeed = 0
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

local function othersFootsteps()
	local ear = listener()
	local seen: { [Model]: boolean } = {}
	for _, model in otherCharacters() do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart")
		if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 then
			local position = root.Position
			if (position - ear).Magnitude <= EARSHOT and humanoid.FloorMaterial ~= Enum.Material.Air then
				seen[model] = true
				local walker = walkers[model] or { last = position, travelled = 0 }
				local flat = Vector3.new(position.X - walker.last.X, 0, position.Z - walker.last.Z)
				walker.travelled += flat.Magnitude
				walker.last = position
				local running = root.AssemblyLinearVelocity.Magnitude > 20
				local stance: SoundBank.Stance = if running then "Sprint" else "Walk"
				if walker.travelled >= SoundBank.stride(stance) then
					walker.travelled = 0
					playLayer(
						SoundBank.footstep(humanoid.FloorMaterial.Name, stance, isEnemy(model)),
						position - Vector3.new(0, 2.5, 0),
						"effects"
					)
				end
				walkers[model] = walker
			end
		end
	end
	for model in walkers do
		if not seen[model] then
			walkers[model] = nil
		end
	end
end

function AudioController.start()
	RunService.RenderStepped:Connect(ownFootsteps)
	task.spawn(function()
		while true do
			task.wait(STEP_SCAN_SECONDS)
			othersFootsteps()
		end
	end)
end

return AudioController
