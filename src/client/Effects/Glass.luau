--!strict
-- Breaking windows. The server breaks panes (GlassService) and marks them; this
-- throws the splinters and plays the crash. The player's own shots break the
-- glass on their screen at once instead of waiting for the server's answer.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local Effects = require(script.Parent.Parent.Weapons.Effects)
local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local Glass = {}

local SHOWN = "Shattered" -- attribute on this client only: splinters already thrown
local MAX_DISTANCE = 220 -- studs from the camera; further away it just vanishes
local SPLINTERS = 26
local SPLINTER_COLOR = Color3.fromRGB(206, 228, 236)

local function splinters(pane: BasePart)
	local burst = Instance.new("Part")
	burst.Name = "Splinters"
	burst.Anchored = true
	burst.CanCollide, burst.CanQuery, burst.CanTouch = false, false, false
	burst.Transparency = 1
	burst.Size = pane.Size
	burst.CFrame = pane.CFrame
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(SPLINTER_COLOR)
	emitter.LightInfluence = 1
	emitter.Size = NumberSequence.new(0.28, 0.12)
	emitter.Transparency = NumberSequence.new(0.1, 0.8)
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Speed = NumberRange.new(2, 7)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-300, 300)
	emitter.Acceleration = Vector3.new(0, -45, 0)
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.Rate = 0
	emitter.Parent = burst
	burst.Parent = Effects.folder()
	emitter:Emit(SPLINTERS)
	Debris:AddItem(burst, 1)
end

local function shatter(pane: BasePart)
	if pane:GetAttribute(SHOWN) then
		return
	end
	pane:SetAttribute(SHOWN, true)
	pane.Transparency = 1
	pane.CanQuery = false
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - pane.Position).Magnitude < MAX_DISTANCE then
		splinters(pane)
		AudioController.glass(pane.Position)
	end
end

-- The player has just fired.
function Glass.shot(origin: Vector3, directions: { Vector3 }, range: number)
	local panes = RaycastParams.new()
	panes.FilterType = Enum.RaycastFilterType.Include
	panes.FilterDescendantsInstances = CollectionService:GetTagged(GlassCast.TAG)
	local solid = RaycastParams.new()
	solid.FilterDescendantsInstances = { Players.LocalPlayer.Character :: any, Effects.folder() }
	solid.RespectCanCollide = true
	for _, direction in directions do
		GlassCast.along(Workspace, panes, solid, origin, direction * range, shatter)
	end
end

local function watch(pane: Instance)
	if not pane:IsA("BasePart") then
		return
	end
	if pane:GetAttribute(GlassCast.BROKEN) then
		pane:SetAttribute(SHOWN, true) -- broken before this player joined
		return
	end
	pane:GetAttributeChangedSignal(GlassCast.BROKEN):Connect(function()
		shatter(pane)
	end)
end

function Glass.start()
	CollectionService:GetInstanceAddedSignal(GlassCast.TAG):Connect(watch)
	for _, pane in CollectionService:GetTagged(GlassCast.TAG) do
		watch(pane)
	end
end

return Glass
