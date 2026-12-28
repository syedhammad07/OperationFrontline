--!strict
-- The noises bodies make: footsteps (by distance walked and what the floor is
-- made of), slides, jumps, landings and falls, for the local player and anyone
-- within earshot, in place of Roblox's own (src/quiet).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MovementController = require(script.Parent.Parent.Movement.MovementController)
local Voices = require(script.Parent.Voices)
local AirTime = require(ReplicatedStorage.Shared.Audio.AirTime)
local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)

local BodySounds = {}

local EARSHOT = 90 -- studs: other people's footsteps beyond this are skipped
local STEP_SCAN_SECONDS = 0.1

type Walker = { last: Vector3, travelled: number, floor: string, flight: AirTime.Flight }

local player = Players.LocalPlayer
local walkers: { [Model]: Walker } = {}
local own = {
	travelled = 0,
	floor = "Concrete",
	flight = AirTime.new(),
	alive = false,
	sliding = false,
}

local function listener(): Vector3
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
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

local function step(floor: string, stance: SoundBank.Stance, enemy: boolean): SoundBank.Layer
	return SoundBank.footstep(floor, stance, enemy, Voices.nextTake(`Step{SoundBank.surface(floor)}`))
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
		Voices.playAll(SoundBank.jump(floor, enemy), position, "effects")
	elseif event == "Land" then
		Voices.playAll(SoundBank.land(fall, floor, enemy), position, "effects")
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
			Voices.playAll(SoundBank.fall(own.floor), nil, "effects")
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
	local sliding = MovementController.stance() == "Slide"
	if sliding and not own.sliding then
		Voices.playAll(SoundBank.slide(own.floor, false), nil, "effects")
	end
	own.sliding = sliding
	local stance = stepStance()
	if not stance then
		return
	end
	own.travelled += Vector3.new(velocity.X, 0, velocity.Z).Magnitude * dt
	if own.travelled >= SoundBank.stride(stance) then
		own.travelled = 0
		Voices.play(step(own.floor, stance, false), nil, "effects")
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
		Voices.play(step(walker.floor, stance, isEnemy(model)), feet, "effects")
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
					Voices.playAll(SoundBank.fall(known.floor), position, "effects")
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

function BodySounds.start()
	RunService.RenderStepped:Connect(ownFootsteps)
	task.spawn(function()
		while true do
			task.wait(STEP_SCAN_SECONDS)
			othersFootsteps()
		end
	end)
end

return BodySounds
