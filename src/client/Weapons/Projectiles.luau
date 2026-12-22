--!strict
-- Client bullet simulation (GDD, Mechanics > Shooting). Every bullet flies
-- with its weapon's muzzle velocity and gravity drop and is stepped by a
-- raycast each frame. The first step happens at once, so short-range shots
-- land in the frame they are fired. The tracer starts at the visible muzzle
-- and converges on the true path (which starts at the camera) within a few
-- hundredths of a second.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Ballistics = require(ReplicatedStorage.Shared.Combat.Ballistics)
local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local Effects = require(script.Parent.Effects)

local Projectiles = {}

export type HitCallback = (result: RaycastResult) -> ()

export type Launch = {
	origin: Vector3,
	direction: Vector3, -- unit
	speed: number,
	maxRange: number,
	muzzle: Vector3?, -- where the tracer should appear to start
	ignore: { Instance }?, -- e.g. the shooter's character for other players' shots
	onHit: HitCallback?,
}

type Bullet = {
	launch: Launch,
	velocity: Vector3,
	gravity: Vector3,
	age: number,
	maxAge: number,
	position: Vector3,
	tracer: Part?, -- nil when too many are already in the air
	params: RaycastParams,
}

local FIRST_STEP_SECONDS = 1 / 60
local TRACER_TAIL_STUDS = 12
local CONVERGE_SECONDS = 0.05
local MAX_BULLETS = 200 -- safety cap; oldest are dropped first

local bullets: { Bullet } = {}

local function raycastParams(extraIgnore: { Instance }?): RaycastParams
	local ignore: { Instance } = { Effects.folder() }
	local camera = Workspace.CurrentCamera
	if camera then
		table.insert(ignore, camera) -- view models live under the camera
	end
	local character = Players.LocalPlayer.Character
	if character then
		table.insert(ignore, character)
	end
	if extraIgnore then
		for _, instance in extraIgnore do
			table.insert(ignore, instance)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = false -- HitCast: heads and limbs count, decoration does not
	return params
end

local function drawTracer(bullet: Bullet, head: Vector3)
	local launch, tracer = bullet.launch, bullet.tracer
	if not tracer then
		return
	end
	local offset = Vector3.zero
	if launch.muzzle then
		local fade = math.clamp(1 - bullet.age / CONVERGE_SECONDS, 0, 1)
		offset = (launch.muzzle - launch.origin) * fade
	end
	local travelled = (head - launch.origin).Magnitude
	local tail = head - launch.direction * math.min(TRACER_TAIL_STUDS, travelled)
	Effects.placeTracer(tracer, tail + offset, head + offset)
end

-- Advances one bullet; returns false once it has hit something or expired.
local function step(bullet: Bullet, dt: number): boolean
	local age = math.min(bullet.age + dt, bullet.maxAge)
	local nextPosition = Ballistics.positionAt(bullet.launch.origin, bullet.velocity, bullet.gravity, age)
	local result = HitCast.cast(Workspace, bullet.position, nextPosition - bullet.position, bullet.params)
	bullet.age = age
	if result then
		result =
			HitCast.pastArms(Workspace, result, nextPosition - bullet.position, bullet.params) :: RaycastResult
		drawTracer(bullet, result.Position)
		local onHit = bullet.launch.onHit
		if onHit then
			onHit(result)
		end
		return false
	end
	bullet.position = nextPosition
	drawTracer(bullet, nextPosition)
	return age < bullet.maxAge
end

local function remove(index: number)
	local bullet = table.remove(bullets, index) :: Bullet
	Effects.freeTracer(bullet.tracer)
end

function Projectiles.fire(launch: Launch)
	local bullet: Bullet = {
		launch = launch,
		velocity = launch.direction * launch.speed,
		gravity = Vector3.new(0, -Workspace.Gravity, 0),
		age = 0,
		maxAge = launch.maxRange / launch.speed,
		position = launch.origin,
		tracer = Effects.newTracer(),
		params = raycastParams(launch.ignore),
	}
	if not step(bullet, FIRST_STEP_SECONDS) then
		task.delay(FIRST_STEP_SECONDS, Effects.freeTracer, bullet.tracer) -- show the hit for one frame
		return
	end
	table.insert(bullets, bullet)
	if #bullets > MAX_BULLETS then
		remove(1)
	end
end

local function stepAll(dt: number)
	for index = #bullets, 1, -1 do
		if not step(bullets[index], dt) then
			remove(index)
		end
	end
end

function Projectiles.start()
	RunService.Heartbeat:Connect(stepAll)
end

return Projectiles
