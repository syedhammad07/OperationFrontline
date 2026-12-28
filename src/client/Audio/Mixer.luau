--!strict
-- The two busses the game's sounds run through. Everything that happens in the
-- world goes through one with an echo and a limiter: five times a second it
-- feels for walls and a ceiling around the camera, so a shot rings in a room,
-- booms in a hall and dies away in the open, and the limiter keeps a firefight
-- from ever adding up to something painful. Menus and hit marks stay dry.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Acoustics = require(ReplicatedStorage.Shared.Audio.Acoustics)

local Mixer = {}

local FEEL_SECONDS = 0.2
local BLEND = TweenInfo.new(0.35, Enum.EasingStyle.Sine)
local NOTICE = 1 -- decibels: smaller changes are not worth a tween
local NEAR = 10 -- studs: too close for a wall to be in the way
local SHORT_OF_IT = 1.5 -- stop before the surface the sound itself is on
local WALL_MUFFLE = 14 -- decibels off the top
Mixer.WALL_VOLUME = 0.7

local SIDES: { Vector3 } = {}
for step = 0, 5 do
	local angle = step * math.pi / 3
	table.insert(SIDES, Vector3.new(math.cos(angle), 0, math.sin(angle)))
end

local world: SoundGroup? = nil
local inside = false

local function params(): RaycastParams
	local rays = RaycastParams.new()
	rays.RespectCanCollide = true
	rays.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	for _, name in { "Bots", "ClientEffects" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(skip, folder)
		end
	end
	rays.FilterDescendantsInstances = skip
	return rays
end

local function build(): SoundGroup
	local group = Instance.new("SoundGroup")
	group.Name = "OF_World"
	group.Volume = 1
	local echo = Instance.new("ReverbSoundEffect")
	echo.Name = "Echo"
	echo.DryLevel = 0
	echo.WetLevel = -30
	echo.DecayTime = 0.8
	echo.Diffusion = 1
	echo.Priority = 0
	echo.Parent = group
	local limiter = Instance.new("CompressorSoundEffect")
	limiter.Name = "Limiter"
	limiter.Threshold = -14
	limiter.Ratio = 6
	limiter.Attack = 0.004
	limiter.Release = 0.12
	limiter.GainMakeup = 0
	limiter.Priority = -1 -- last, so it catches the echo as well
	limiter.Parent = group
	group.Parent = SoundService
	return group
end

function Mixer.world(): SoundGroup
	local group = world or build()
	world = group
	return group
end

-- Whether the camera is under a roof.
function Mixer.isInside(): boolean
	return inside
end

local function reach(from: Vector3, direction: Vector3, rays: RaycastParams): number
	local hit = Workspace:Raycast(from, direction * Acoustics.REACH, rays)
	return if hit then hit.Distance else Acoustics.REACH
end

local function feel(echo: ReverbSoundEffect)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local from = camera.CFrame.Position
	local rays = params()
	local ceiling = reach(from, Vector3.yAxis, rays)
	local sides = {}
	for index, side in SIDES do
		sides[index] = reach(from, side, rays)
	end
	inside = Acoustics.isInside(ceiling, sides)
	local wanted = Acoustics.echo(ceiling, sides)
	if math.abs(echo.WetLevel - wanted.wet) < NOTICE and math.abs(echo.DecayTime - wanted.decay) < 0.1 then
		return
	end
	TweenService:Create(echo, BLEND, {
		WetLevel = wanted.wet,
		DecayTime = wanted.decay,
		Density = wanted.density,
	}):Play()
end

-- How dull a sound at `position` should be for the walls in between, in
-- decibels: nothing with a clear line to it.
function Mixer.muffle(position: Vector3): number
	local camera = Workspace.CurrentCamera
	if not camera then
		return 0
	end
	local from = camera.CFrame.Position
	local toward = position - from
	local distance = toward.Magnitude
	if distance < NEAR then
		return 0
	end
	local hit = Workspace:Raycast(from, toward.Unit * (distance - SHORT_OF_IT), params())
	if not hit then
		return 0
	end
	local model = hit.Instance:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		return 0 -- a soldier, not a wall
	end
	return WALL_MUFFLE
end

function Mixer.start()
	local echo = Mixer.world():FindFirstChild("Echo") :: ReverbSoundEffect
	task.spawn(function()
		while true do
			feel(echo)
			task.wait(FEEL_SECONDS)
		end
	end)
end

return Mixer
