--!strict
-- First-person camera feel (GDD, Animation and camera feel): locked first
-- person at the chosen field of view, eased crouch height, speed-scaled bob,
-- a few degrees of roll into a slide, and a dip on landing scaled by fall speed.
-- Runs right after Roblox's own camera each frame and offsets its result.
-- Bob, dip and roll do not change where the camera looks, so they do not
-- accumulate. Recoil is applied as a change in look direction, which Roblox's
-- camera keeps into the next frame: that is what moves the aim point (GDD,
-- Recoil). Only the change since last frame is applied, so recovery works too;
-- each kick is spread over a few frames, so the view climbs instead of jumping.
-- Aiming down sights scales the field of view and mouse sensitivity.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local FieldOfView = require(ReplicatedStorage.Shared.Camera.FieldOfView)
local MovementController = require(script.Parent.Parent.Movement.MovementController)
local Spring = require(ReplicatedStorage.Shared.Math.Spring)
local ThirdPerson = require(script.Parent.ThirdPerson)

local CameraController = {}

-- Placeholder tuning values; the GDD gives the behaviour, not the numbers.
local HEIGHT_BY_STANCE: { [string]: number } = { Crouch = -1.6, Slide = -2.2 }
local LOOK_LIMIT = math.rad(80) -- the same as Roblox's own camera
local HEIGHT_SPRING = { frequency = 5, damping = 1 } -- settles in about 0.15 s
local ROLL_SPRING = { frequency = 3, damping = 0.85 }
local DIP_SPRING = { frequency = 4, damping = 0.45 }
local BOB_FADE_SPRING = { frequency = 3, damping = 1 }
local SLIDE_ROLL_RADIANS = math.rad(4)
local BOB_RADIANS_PER_STUD = 0.55
local BOB_VERTICAL_STUDS = 0.05
local BOB_HORIZONTAL_STUDS = 0.035
local DIP_VELOCITY_PER_FALL_SPEED = 0.12 -- camera dip speed (studs/s) per stud/s of fall
local MAX_FALL_SPEED = 80
local RECOIL_SNAP_DEGREES = 0.005
local WALK_SPEED_FOR_FULL_BOB = 16
local KICK_SPRING = { frequency = 8, damping = 0.5 }
local RECOIL_CATCH_UP = 38 -- per second: about 85% of a kick lands within 0.05 s
local KICK_ROLL_PER_DEGREE = 0.6 -- roll velocity (degrees/s) per degree of visual kick, x10

local player = Players.LocalPlayer
local chosenFieldOfView = FieldOfView.DEFAULT
local height = Spring.rest(0)
local roll = Spring.rest(0)
local dip = Spring.rest(0)
local bobAmount = Spring.rest(0)
local bobPhase = 0
local kickRoll = Spring.rest(0)
local shakeScale = 1 -- Settings will expose this (GDD: camera shake can be turned down)
local adsProgress = 0
local adsZoom = 1
local recoilTarget = Vector2.zero -- degrees (x = pitch up, y = yaw right)
local recoilApplied = Vector2.zero
local lookDelta = Vector2.zero -- degrees turned by a dragged button (x = up, y = right)
local random = Random.new()

-- Rotates the look direction by small pitch and yaw changes, in degrees.
local function turn(cframe: CFrame, pitchDegrees: number, yawDegrees: number): CFrame
	local position = cframe.Position
	local rotation = cframe - position
	local yawed = CFrame.Angles(0, -math.rad(yawDegrees), 0) * rotation
	return CFrame.new(position) * yawed * CFrame.Angles(math.rad(pitchDegrees), 0, 0)
end

local function applyAim(camera: Camera)
	local zoom = 1 + (adsZoom - 1) * adsProgress
	camera.FieldOfView = FieldOfView.aiming(chosenFieldOfView, zoom)
	UserInputService.MouseDeltaSensitivity = zoom -- the same turn feels the same when zoomed
end

local function update(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	applyAim(camera) -- before the character check, so sensitivity resets without one (review L8)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local stance = MovementController.stance()
	local speed = MovementController.speed()

	local recoilDelta = recoilTarget - recoilApplied
	if recoilDelta.Magnitude > 1e-6 then
		local moved = recoilDelta * (1 - math.exp(-RECOIL_CATCH_UP * dt))
		if recoilDelta.Magnitude < RECOIL_SNAP_DEGREES then
			moved = recoilDelta
		end
		camera.CFrame = turn(camera.CFrame, moved.X, moved.Y)
		recoilApplied += moved
	end
	kickRoll = Spring.step(kickRoll, 0, KICK_SPRING, dt)
	if lookDelta ~= Vector2.zero then
		local zoom = 1 + (adsZoom - 1) * adsProgress
		local pitch = camera.CFrame:ToEulerAnglesYXZ()
		local wanted = math.clamp(pitch + math.rad(lookDelta.X * zoom), -LOOK_LIMIT, LOOK_LIMIT)
		camera.CFrame = turn(camera.CFrame, math.deg(wanted - pitch), lookDelta.Y * zoom)
		lookDelta = Vector2.zero
	end

	height = Spring.step(height, HEIGHT_BY_STANCE[stance] or 0, HEIGHT_SPRING, dt)
	-- Crouching lowers the body too; the camera only makes up the rest.
	humanoid.CameraOffset = Vector3.new(0, height.position + MovementController.bodyDrop(), 0)

	roll = Spring.step(roll, if stance == "Slide" then SLIDE_ROLL_RADIANS else 0, ROLL_SPRING, dt)
	dip = Spring.step(dip, 0, DIP_SPRING, dt)

	local bobbing = stance ~= "Slide" and stance ~= "Air"
	local bobTarget = if bobbing then math.clamp(speed / WALK_SPEED_FOR_FULL_BOB, 0, 1.6) else 0
	bobAmount = Spring.step(bobAmount, bobTarget, BOB_FADE_SPRING, dt)
	bobPhase = (bobPhase + speed * dt * BOB_RADIANS_PER_STUD) % (2 * math.pi)
	local bobX = math.sin(bobPhase) * BOB_HORIZONTAL_STUDS * bobAmount.position
	local bobY = math.sin(bobPhase * 2) * BOB_VERTICAL_STUDS * bobAmount.position

	local finished = camera.CFrame
		* CFrame.new(bobX, bobY + dip.position, 0)
		* CFrame.Angles(0, 0, roll.position + math.rad(kickRoll.position) * shakeScale)
	-- A menu or the killcam holds the camera itself (Scriptable): leave it.
	if camera.CameraType == Enum.CameraType.Scriptable then
		return
	end
	camera.CFrame = ThirdPerson.apply(finished, character :: Model, adsProgress, dt)
end

local function onLanded(fallSpeed: number)
	dip = Spring.impulse(dip, -math.min(fallSpeed, MAX_FALL_SPEED) * DIP_VELOCITY_PER_FALL_SPEED)
end

-- The step the camera is on (radians, two footfalls a turn), how strongly it bobs
-- and how far a landing has pushed it down: the gun moves to the same beat.
function CameraController.bob(): (number, number, number)
	return bobPhase, bobAmount.position, dip.position
end

function CameraController.setFieldOfView(value: number)
	chosenFieldOfView = FieldOfView.clamp(value)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = chosenFieldOfView
	end
end

-- Total recoil offset from the pattern, in degrees.
function CameraController.setRecoil(pitchDegrees: number, yawDegrees: number)
	recoilTarget = Vector2.new(pitchDegrees, yawDegrees)
end

-- Turns the view, in degrees: for a finger dragging a button on a touch screen,
-- which Roblox's own camera ignores. Slower while zoomed in, like the mouse.
function CameraController.look(pitchDegrees: number, yawDegrees: number)
	lookDelta += Vector2.new(pitchDegrees, yawDegrees)
end

-- Visual-only kick per shot: camera roll that springs back, never the aim.
function CameraController.kick(degrees: number)
	local side = if random:NextNumber() < 0.5 then -1 else 1
	kickRoll = Spring.impulse(kickRoll, side * degrees * KICK_ROLL_PER_DEGREE * 10)
end

-- After a respawn: forget applied recoil without turning the new camera.
function CameraController.resetRecoil()
	recoilTarget = Vector2.zero
	recoilApplied = Vector2.zero
end

function CameraController.setAim(progress: number, zoom: number)
	adsProgress = math.clamp(progress, 0, 1)
	adsZoom = math.clamp(zoom, 0.1, 1)
end

-- Roblox does not move the camera to a new body while a menu or the killcam
-- holds it, so a player who respawned meanwhile kept the view from the old one.
local function followBody(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local camera = Workspace.CurrentCamera
	if camera and humanoid and humanoid:IsA("Humanoid") and player.Character == character then
		camera.CameraSubject = humanoid
	end
end

function CameraController.start()
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	player.CharacterAdded:Connect(followBody)
	CameraController.setFieldOfView(chosenFieldOfView)
	MovementController.onLanded(onLanded)
	RunService:BindToRenderStep("OF_CameraEffects", Enum.RenderPriority.Camera.Value + 1, update)
end

return CameraController
