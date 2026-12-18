--!strict
-- One shot on the client (GDD, Server-validated hits): the bullet is drawn and
-- simulated at once, the hit marker plays as soon as the local bullet lands,
-- and the server is told where the shot came from, its direction and time, and
-- later which part was hit. The client never sends damage; a kill marker
-- waits for the server's confirmation. Other players' shots arrive as cosmetic
-- relays and are drawn as tracers only. Shotguns send every pellet's direction
-- in one Fire message; each pellet's bullet reports its own hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local Effects = require(script.Parent.Effects)
local HitZones = require(ReplicatedStorage.Shared.Combat.HitZones)
local Hud = require(script.Parent.Parent.UI.Hud)
local Projectiles = require(script.Parent.Projectiles)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Spread = require(ReplicatedStorage.Shared.Combat.Spread)
local ViewModel = require(script.Parent.ViewModel)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local Shooting = {}

local fireRemote: RemoteEvent? = nil
local hitRemote: RemoteEvent? = nil
local shotId = 0
local random = Random.new()

local function humanoidFor(part: Instance): Humanoid?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			return humanoid
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- Teammates (players on the same Team, bots with the same Team attribute).
local function isTeammate(humanoid: Humanoid): boolean
	local localPlayer = Players.LocalPlayer
	local myTeam = localPlayer.Team
	if not myTeam then
		return false
	end
	local model = humanoid.Parent
	if not model or not model:IsA("Model") then
		return false
	end
	local owner = Players:GetPlayerFromCharacter(model)
	if owner then
		return owner.Team == myTeam
	end
	return model:GetAttribute("Team") == myTeam.Name
end

local function onLocalHit(id: number, pellet: number, result: RaycastResult)
	local part = result.Instance
	local humanoid = humanoidFor(part)
	Effects.impact(result.Position, result.Normal, humanoid ~= nil, result.Material)
	AudioController.impact(result.Material, result.Position, humanoid ~= nil)
	if not humanoid or humanoid.Health <= 0 or isTeammate(humanoid) then
		return
	end
	if hitRemote then
		hitRemote:FireServer(id, pellet, part, result.Position)
	end
	local kind = if HitZones.forPartName(part.Name) == "Head" then "Head" else "Body"
	Hud.hitMarker(kind)
	AudioController.hit(kind)
end

local function onConfirm(_: unknown, _: unknown, _: unknown, killed: unknown)
	if killed == true then
		Hud.hitMarker("Kill")
		AudioController.hit("Kill")
	end
end

local MAX_RELAY_PELLETS = 12

local function onRelay(
	shooter: unknown,
	origin: unknown,
	directions: unknown,
	weaponId: unknown,
	suppressed: unknown
)
	if typeof(origin) ~= "Vector3" or typeof(directions) ~= "table" or typeof(weaponId) ~= "string" then
		return
	end
	local config = Registry.get(weaponId)
	if not config then
		return
	end
	AudioController.shot({ id = config.id, class = config.class, suppressed = suppressed == true }, origin)
	local ignore: { Instance } = {}
	if typeof(shooter) == "Instance" and shooter:IsA("Player") then
		local character = shooter.Character
		if character then
			table.insert(ignore, character)
		end
	elseif typeof(shooter) == "Instance" and shooter:IsA("Model") then
		table.insert(ignore, shooter) -- a bot
	end
	for index, direction in directions :: { any } do
		if index > MAX_RELAY_PELLETS then
			break
		end
		if typeof(direction) == "Vector3" and direction.Magnitude > 0.5 then
			Projectiles.fire({
				origin = origin,
				direction = direction.Unit,
				speed = config.muzzleVelocity,
				maxRange = config.maxRange,
				ignore = ignore,
				onHit = function(result: RaycastResult)
					local onCharacter = humanoidFor(result.Instance) ~= nil
					Effects.impact(result.Position, result.Normal, onCharacter, result.Material)
					AudioController.impact(result.Material, result.Position, onCharacter)
				end,
			})
		end
	end
end

-- Directions for each pellet: the first bullet (or the shotgun's pattern
-- centre) uses the aim spread; extra pellets scatter inside the pellet cone.
local function pelletDirections(view: CFrame, config: WeaponConfig.Config, spreadDegrees: number): { Vector3 }
	local pitch, yaw = Spread.offset(spreadDegrees, random:NextNumber(), random:NextNumber())
	local centre = view * CFrame.Angles(pitch, yaw, 0)
	if config.pellets <= 1 then
		return { centre.LookVector }
	end
	local cone = config.pelletSpreadDegrees or 0
	local directions: { Vector3 } = {}
	for _ = 1, config.pellets do
		local p, y = Spread.offset(cone, random:NextNumber(), random:NextNumber())
		table.insert(directions, (centre * CFrame.Angles(p, y, 0)).LookVector)
	end
	return directions
end

-- Fires one round from the camera with the given spread; returns the direction.
function Shooting.fire(config: WeaponConfig.Config, spreadDegrees: number): Vector3?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local view = camera.CFrame
	local origin = view.Position
	local directions = pelletDirections(view, config, spreadDegrees)
	shotId += 1
	local id = shotId
	if fireRemote then
		fireRemote:FireServer(id, origin, directions, Workspace:GetServerTimeNow())
	end
	local muzzle = ViewModel.muzzlePosition()
	if muzzle then
		local style = if config.suppressed
			then "Suppressed"
			elseif config.flashHidden then "Hidden"
			else "Normal"
		Effects.muzzleFlash(muzzle, directions[1], style)
	end
	AudioController.shot(config, nil)
	for pellet, direction in directions do
		Projectiles.fire({
			origin = origin,
			direction = direction,
			speed = config.muzzleVelocity,
			maxRange = config.maxRange,
			muzzle = muzzle,
			onHit = function(result: RaycastResult)
				onLocalHit(id, pellet, result)
			end,
		})
	end
	return directions[1]
end

function Shooting.start()
	fireRemote = Remotes.event("Fire")
	hitRemote = Remotes.event("Hit")
	Remotes.event("HitConfirm").OnClientEvent:Connect(onConfirm)
	Remotes.unreliable("ShotRelay").OnClientEvent:Connect(onRelay)
	assert(Players.LocalPlayer, "Shooting runs on the client")
end

return Shooting
