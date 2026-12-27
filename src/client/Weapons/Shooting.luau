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
local Glass = require(script.Parent.Parent.Effects.Glass)
local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local HitZones = require(ReplicatedStorage.Shared.Combat.HitZones)
local Hud = require(script.Parent.Parent.UI.Hud)
local Projectiles = require(script.Parent.Projectiles)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local ReplayLog = require(script.Parent.Parent.Replay.ReplayLog)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Spread = require(ReplicatedStorage.Shared.Combat.Spread)
local ThirdPerson = require(script.Parent.Parent.Camera.ThirdPerson)
local ViewModel = require(script.Parent.ViewModel)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)
local WorldGuns = require(script.Parent.WorldGuns)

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

-- The mark and the sound of a bullet. A painted car is smooth to look at but
-- still metal: such parts say so in their Surface attribute.
local function showImpact(result: RaycastResult, onCharacter: boolean)
	local metal = result.Instance:GetAttribute("Surface") == "Metal"
	local material = if metal then Enum.Material.Metal else result.Material
	Effects.impact(result.Position, result.Normal, onCharacter, material)
	AudioController.impact(material, result.Position, onCharacter)
end

local function onLocalHit(id: number, pellet: number, result: RaycastResult)
	local part = result.Instance
	local humanoid = humanoidFor(part)
	showImpact(result, humanoid ~= nil)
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
local WHIZ_STUDS = 5 -- how close an enemy round must pass to be heard
local WHIZ_SECONDS = 0.12 -- at most one every so often
local whizAt = 0

-- The snap of an enemy round going past the player's head.
local function whizPast(shooter: Model, origin: Vector3, direction: Vector3)
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	if not camera or now - whizAt < WHIZ_SECONDS then
		return
	end
	local ear = camera.CFrame.Position
	local along = (ear - origin):Dot(direction)
	local closest = origin + direction * along
	if along < 15 or (closest - ear).Magnitude > WHIZ_STUDS then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { shooter, Players.LocalPlayer.Character or shooter }
	if HitCast.cast(Workspace, origin, direction * along, params) then
		return -- stopped by something on the way
	end
	whizAt = now
	AudioController.whiz(closest)
end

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
	-- The shooter: a player's character, or a bot's model.
	local body: Model? = nil
	if typeof(shooter) == "Instance" then
		if shooter:IsA("Player") then
			body = shooter.Character
		elseif shooter:IsA("Model") then
			body = shooter
		end
	end
	local first = (directions :: { any })[1]
	if body and typeof(first) == "Vector3" and first.Magnitude > 0.5 then
		ReplayLog.shot(body, origin, first.Unit, config.id, suppressed == true)
	end
	if ReplayLog.isPlaying() then
		return -- the killcam is on screen: recorded for later, not drawn over it
	end
	AudioController.shot({ id = config.id, class = config.class, suppressed = suppressed == true }, origin)
	local ignore: { Instance } = {}
	local muzzle: Vector3? = nil
	if body then
		table.insert(ignore, body)
		muzzle = WorldGuns.muzzleOf(body)
		if typeof(first) == "Vector3" and first.Magnitude > 0.5 then
			WorldGuns.aimed(body, first.Unit)
			local humanoid = body:FindFirstChildOfClass("Humanoid")
			if humanoid and not isTeammate(humanoid) then
				whizPast(body, origin, first.Unit)
			end
			if muzzle then
				Effects.muzzleFlash(muzzle, first.Unit, if suppressed == true then "Suppressed" else "Normal")
			end
		end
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
				muzzle = muzzle,
				ignore = ignore,
				onHit = function(result: RaycastResult)
					showImpact(result, humanoidFor(result.Instance) ~= nil)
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

-- Fires one round from the eyes with the given spread; returns the direction.
-- Through a scope the flash is kept faint: it sits right over the aiming point.
function Shooting.fire(config: WeaponConfig.Config, spreadDegrees: number, scoped: boolean): Vector3?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local view = ThirdPerson.aim(camera) -- the eyes, in either view
	local origin = view.Position
	local directions = pelletDirections(view, config, spreadDegrees)
	shotId += 1
	local id = shotId
	if fireRemote then
		fireRemote:FireServer(id, origin, directions, Workspace:GetServerTimeNow())
	end
	local character = Players.LocalPlayer.Character
	if character then
		ReplayLog.shot(character, origin, directions[1], config.id, config.suppressed == true)
	end
	local muzzle = if ThirdPerson.active() and character
		then WorldGuns.muzzleOf(character)
		else ViewModel.muzzlePosition()
	if muzzle then
		local style = if config.suppressed or scoped
			then "Suppressed"
			elseif config.flashHidden then "Hidden"
			else "Normal"
		Effects.muzzleFlash(muzzle, directions[1], style)
	end
	AudioController.shot(config, nil)
	Glass.shot(origin, directions, config.maxRange)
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
