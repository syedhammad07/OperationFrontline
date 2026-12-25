--!strict
-- Applies the pure MovementState machine to the local Humanoid each frame:
-- sets WalkSpeed, triggers jumps, locks steering during a slide, and reports
-- landings (with fall speed) to listeners such as the camera.
-- Crouching and sliding lower the whole body, by shortening the legs
-- (HipHeight). The body's height is what the server sees, so its head really is
-- lower there and a shot at standing head height goes over (KI-002).
-- Effects/Locomotion bends the legs to match.
-- Movement stays client-simulated, as Roblox characters are by default; the
-- server's speed and teleport checks arrive with M3's exploit checks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local InputController = require(script.Parent.Parent.Input.InputController)
local Spring = require(ReplicatedStorage.Shared.Math.Spring)
local MovementConfig = require(ReplicatedStorage.Shared.Movement.MovementConfig)
local MovementState = require(ReplicatedStorage.Shared.Movement.MovementState)

local MovementController = {}

type LandedListener = (fallSpeed: number) -> ()

local BODY_DROP = 1.2 -- studs; the least that still climbs a kerb is left under the hips
local DROP_SPRING = { frequency = 5, damping = 1 }

local player = Players.LocalPlayer
local standingHip = 0
local drop = Spring.rest(0)
local humanoid: Humanoid? = nil
local rootPart: BasePart? = nil
local state = MovementState.new()
local RESTING: MovementState.Output = { stance = "Walk", speed = 0, wantsJump = false, landed = false }
local lastOutput: MovementState.Output = RESTING
local slideDirection = Vector3.zero
local lowestAirVelocity = 0
local landedListeners: { LandedListener } = {}

local function onCharacter(character: Model)
	-- Drop the old references first, and set the new ones only after both
	-- waits, so update() never mixes parts of two lives (M1 review finding).
	humanoid, rootPart = nil, nil
	local hum = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	hum.UseJumpPower = false
	hum.JumpHeight = MovementConfig.jumpHeight
	standingHip = hum.HipHeight
	drop = Spring.rest(0)
	state = MovementState.new()
	lastOutput = RESTING
	slideDirection = Vector3.zero
	lowestAirVelocity = 0
	humanoid, rootPart = hum, root
	hum.Died:Connect(function()
		lastOutput = RESTING -- camera and view model stop showing sprint or slide
	end)
end

-- How much of the move input points where the camera looks (0..1).
local function forwardness(moveDirection: Vector3): number
	local camera = Workspace.CurrentCamera
	if not camera or moveDirection.Magnitude < 0.01 then
		return 0
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		return 0
	end
	return math.max(0, moveDirection.Unit:Dot(flat.Unit)) * moveDirection.Magnitude
end

local function pickSlideDirection(
	previous: MovementState.Stance,
	current: MovementState.Stance,
	hum: Humanoid,
	root: BasePart
)
	if current == "Slide" and previous ~= "Slide" then
		local move = hum.MoveDirection
		local look = root.CFrame.LookVector
		slideDirection = if move.Magnitude > 0.01 then move.Unit else Vector3.new(look.X, 0, look.Z).Unit
	end
end

-- Roblox's controls keep running during a slide and call Player:Move in the
-- render step, so the slide's own call goes right after theirs and wins.
-- Switching them off and on again forgot every held key: the player stopped
-- dead after a slide until they let go of W and pressed it again.
local function holdSlideDirection()
	local hum = humanoid
	if hum and hum.Health > 0 and lastOutput.stance == "Slide" then
		player:Move(slideDirection, false)
	end
end

local function trackLanding(landed: boolean, grounded: boolean, root: BasePart)
	if not grounded then
		lowestAirVelocity = math.min(lowestAirVelocity, root.AssemblyLinearVelocity.Y)
		return
	end
	if landed then
		local fallSpeed = -lowestAirVelocity
		for _, listener in landedListeners do
			task.spawn(listener, fallSpeed)
		end
	end
	lowestAirVelocity = 0
end

function MovementController.start()
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
	RunService:BindToRenderStep("OF_SlideMove", Enum.RenderPriority.Input.Value + 1, holdSlideDirection)
end

function MovementController.update(
	frame: InputController.Frame,
	handling: MovementState.WeaponHandling,
	aiming: boolean,
	dt: number
)
	local hum, root = humanoid, rootPart
	if not hum or not root or hum.Health <= 0 then
		return
	end
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local moveDirection = hum.MoveDirection
	local input: MovementState.Input = {
		moveMagnitude = moveDirection.Magnitude,
		sprintHeld = frame.sprintHeld and forwardness(moveDirection) >= MovementConfig.sprintMinInput,
		sprintPressed = frame.sprintPressed,
		crouchActive = frame.crouchActive,
		crouchPressed = frame.crouchPressed,
		jumpPressed = frame.jumpPressed,
		grounded = grounded,
		aiming = aiming,
	}

	local previous = state.stance
	local output
	state, output = MovementState.step(state, input, handling, MovementConfig, dt)
	pickSlideDirection(previous, output.stance, hum, root)
	trackLanding(output.landed, grounded, root)

	hum.WalkSpeed = output.speed
	local low = output.stance == "Crouch" or output.stance == "Slide"
	drop = Spring.step(drop, if low then BODY_DROP else 0, DROP_SPRING, dt)
	hum.HipHeight = standingHip - drop.position
	if output.wantsJump then
		-- Not hum.Jump = true: Roblox's control script writes Jump every frame
		-- from its own jump input, which never sees Space (the game sinks it),
		-- so the flag was cleared before the humanoid acted on it.
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	lastOutput = output
end

function MovementController.stance(): MovementState.Stance
	return lastOutput.stance
end

function MovementController.grounded(): boolean
	return lastOutput.stance ~= "Air"
end

function MovementController.crouched(): boolean
	return lastOutput.stance == "Crouch" or lastOutput.stance == "Slide"
end

-- How much of the movement is sideways: -1 all left → 1 all right.
function MovementController.strafe(): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return 0
	end
	return math.clamp(
		root.AssemblyLinearVelocity:Dot(root.CFrame.RightVector) / MovementConfig.walkSpeed,
		-1,
		1
	)
end

-- How far the body is lowered now, in studs.
function MovementController.bodyDrop(): number
	return drop.position
end

function MovementController.speed(): number
	return lastOutput.speed
end

function MovementController.canFire(handling: MovementState.WeaponHandling): boolean
	return MovementState.canFire(state, handling, MovementConfig)
end

function MovementController.onLanded(listener: LandedListener)
	table.insert(landedListeners, listener)
end

return MovementController
