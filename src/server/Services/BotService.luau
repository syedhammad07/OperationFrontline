--!strict
-- Labelled AI bots that fill empty slots (GDD, Retention: bots fill empty
-- slots in Team Deathmatch and Free For All and leave as real players join).
-- Grey-box behaviour: hunt the nearest enemy with PathfindingService, and
-- when one is in sight, turn, wait a human-like reaction time and fire short
-- bursts with spread. Their shots are server raycasts that go through the
-- same DamageService as players' hits, so friendly fire and spawn protection
-- apply. Bots never reload; the pause between bursts stands in for it.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Damage = require(ReplicatedStorage.Shared.Combat.Damage)
local FireControl = require(ReplicatedStorage.Shared.Combat.FireControl)
local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local HitZones = require(ReplicatedStorage.Shared.Combat.HitZones)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Soldier = require(ReplicatedStorage.Shared.Cosmetics.Soldier)
local TeamBalance = require(ReplicatedStorage.Shared.Match.TeamBalance)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local DamageService = require(script.Parent.DamageService)
local SoldierService = require(script.Parent.SoldierService)
local SpawnService = require(script.Parent.SpawnService)
local TargetRegistry = require(script.Parent.TargetRegistry)
local TeamService = require(script.Parent.TeamService)

local BotService = {}

local lookRng = Random.new()

export type BotInfo = { id: string, name: string, team: string? }

type Bot = {
	id: string,
	name: string,
	team: string?,
	weapon: WeaponConfig.Config,
	generation: number,
	model: Model?,
	target: TargetRegistry.Target?,
	waypoints: { PathWaypoint },
	waypointIndex: number,
	pathing: boolean,
	lastPathAt: number,
	lastProgressAt: number,
	lastPosition: Vector3,
	seenSince: number?,
	nextShotAt: number,
	burstLeft: number,
}

-- Placeholder tuning; adjust in play tests.
local THINK_SECONDS = 0.1
local REACTION_SECONDS = 0.45
local SPREAD_DEGREES = 2.2
local HEAD_AIM_CHANCE = 0.15
local BURST_MIN, BURST_MAX = 3, 6
local BURST_PAUSE_MIN, BURST_PAUSE_MAX = 0.35, 0.8
local ENGAGE_RANGE = 350
local REPATH_SECONDS = 4
local STUCK_SECONDS = 2
local WAYPOINT_REACHED = 4
local CORPSE_SECONDS = 3
local BOT_PREFIX = "[BOT] "
local CALL_SIGNS = {
	"Atlas",
	"Birch",
	"Cobalt",
	"Dune",
	"Ember",
	"Flint",
	"Granite",
	"Harbor",
	"Iris",
	"Juniper",
	"Krait",
	"Larch",
	"Mistral",
	"Nettle",
	"Onyx",
	"Pike",
}

local bots: { Bot } = {}
local active = false
local respawnDelay = 5
local folder: Folder? = nil
local relay: UnreliableRemoteEvent? = nil
local random = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function weaponPool(): { WeaponConfig.Config }
	local pool = {}
	for _, config in Registry.all() do
		if config.slot == "Primary" then
			table.insert(pool, config)
		end
	end
	return pool
end

local function unusedCallSign(): string
	local taken: { [string]: boolean } = {}
	for _, bot in bots do
		taken[bot.name] = true
	end
	for _, sign in CALL_SIGNS do
		if not taken[sign] then
			return sign
		end
	end
	return `Unit{#bots + 1}`
end

local function botFolder(): Folder
	local existing = folder
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Bots"
	created.Parent = Workspace
	folder = created
	return created
end

-- Spawning -------------------------------------------------------------------

local function despawn(bot: Bot)
	bot.generation += 1
	local model = bot.model
	bot.model, bot.target = nil, nil
	if model then
		model:Destroy()
	end
end

local spawnBot: (Bot) -> ()

local function scheduleRespawn(bot: Bot, model: Model)
	local mine = bot.generation
	task.delay(CORPSE_SECONDS, function()
		if bot.model == model then
			model:Destroy()
		end
	end)
	task.delay(respawnDelay, function()
		if bot.generation == mine and table.find(bots, bot) then
			spawnBot(bot)
		end
	end)
end

local function build(bot: Bot): Model
	-- A random soldier each life (M7), in the team's colours.
	local colour = TeamService.colour(bot.team)
	local model = SoldierService.model(
		Soldier.random(lookRng),
		{ shirt = colour, pants = colour:Lerp(Color3.new(), 0.4) }
	)
	model.Name = BOT_PREFIX .. bot.name
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = model.Name
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.WalkSpeed = 16
	model:SetAttribute("Team", bot.team)
	model:SetAttribute("IsBot", true)
	return model
end

function spawnBot(bot: Bot)
	despawn(bot)
	local mine = bot.generation
	local ok, result = pcall(build, bot)
	if not ok then
		warn(`[BotService] building {bot.name} failed, retrying: {result}`)
		task.delay(respawnDelay, function()
			if bot.generation == mine and table.find(bots, bot) then
				spawnBot(bot)
			end
		end)
		return
	end
	if bot.generation ~= mine or not table.find(bots, bot) then
		result:Destroy() -- removed or respawned while the model was building
		return
	end
	local model = result :: Model
	model:PivotTo(SpawnService.choose(bot.team, nil))
	model.Parent = botFolder()
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root:SetNetworkOwner(nil) -- the server moves bots; no client may
	end
	local target = TargetRegistry.register(model, nil, bot.id)
	bot.model, bot.target = model, target
	bot.waypoints, bot.waypointIndex, bot.seenSince = {}, 1, nil
	bot.lastProgressAt, bot.lastPosition = now(), model:GetPivot().Position
	if not target then
		return
	end
	DamageService.protect(model, SpawnService.PROTECTION_SECONDS)
	target.humanoid.Died:Connect(function()
		if bot.model == model then
			scheduleRespawn(bot, model)
		end
	end)
end

local function addBot(team: string?)
	local name = unusedCallSign()
	local pool = weaponPool()
	local bot: Bot = {
		id = `bot:{name}`,
		name = name, -- the call sign; the model and roster add the [BOT] label
		team = team,
		weapon = pool[random:NextInteger(1, #pool)],
		generation = 0,
		waypoints = {},
		waypointIndex = 1,
		pathing = false,
		lastPathAt = -math.huge,
		lastProgressAt = 0,
		lastPosition = Vector3.zero,
		nextShotAt = 0,
		burstLeft = random:NextInteger(BURST_MIN, BURST_MAX),
	}
	table.insert(bots, bot)
	task.spawn(spawnBot, bot)
end

local function removeBot(bot: Bot)
	local index = table.find(bots, bot)
	if index then
		table.remove(bots, index)
	end
	despawn(bot)
end

-- Senses -------------------------------------------------------------------

local function headOf(model: Model): Vector3
	local head = model:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head.Position else model:GetPivot().Position
end

local function rayParams(ignore: { Instance }): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = false -- HitCast: heads and limbs count, decoration does not
	return params
end

local function canSee(model: Model, enemy: TargetRegistry.Target): boolean
	local from = headOf(model)
	local to = headOf(enemy.model)
	local result = HitCast.cast(Workspace, from, to - from, rayParams({ model }))
	return result ~= nil and result.Instance:IsDescendantOf(enemy.model)
end

local function isEnemy(bot: Bot, other: TargetRegistry.Target): boolean
	if other.model == bot.model or other.humanoid.Health <= 0 then
		return false
	end
	return bot.team == nil or TargetRegistry.teamOf(other) ~= bot.team
end

-- The nearest enemy, and the nearest one in sight within range.
local function scan(bot: Bot, model: Model): (TargetRegistry.Target?, TargetRegistry.Target?)
	local position = model:GetPivot().Position
	local nearest, nearestDistance = nil, math.huge
	local visible, visibleDistance = nil, math.huge
	for _, other in TargetRegistry.all() do
		if isEnemy(bot, other) then
			local distance = (other.root.Position - position).Magnitude
			if distance < nearestDistance then
				nearest, nearestDistance = other, distance
			end
			if distance < visibleDistance and distance <= ENGAGE_RANGE and canSee(model, other) then
				visible, visibleDistance = other, distance
			end
		end
	end
	return nearest, visible
end

-- Actions ------------------------------------------------------------------

local function scatter(direction: Vector3, degrees: number): Vector3
	local spin = random:NextNumber(0, 2 * math.pi)
	local tilt = math.rad(degrees) * math.sqrt(random:NextNumber())
	local frame = CFrame.lookAt(Vector3.zero, direction)
	return (frame * CFrame.Angles(0, 0, spin) * CFrame.Angles(tilt, 0, 0)).LookVector
end

local function shoot(bot: Bot, model: Model, enemy: TargetRegistry.Target)
	local attacker = bot.target
	if not attacker then
		return
	end
	DamageService.unprotect(model) -- firing ends spawn protection, as for players
	local weapon = bot.weapon
	local origin = headOf(model)
	local aimHeight = if random:NextNumber() < HEAD_AIM_CHANCE then 1.5 else random:NextNumber(-0.5, 0.8)
	local aim = (enemy.root.Position + Vector3.new(0, aimHeight, 0) - origin).Unit
	local centre = scatter(aim, SPREAD_DEGREES)
	local params = rayParams({ model })
	local directions: { Vector3 } = {}
	for pellet = 1, weapon.pellets do
		local direction = if pellet == 1 and weapon.pellets == 1
			then centre
			else scatter(centre, weapon.pelletSpreadDegrees or 0)
		table.insert(directions, direction)
		local result = HitCast.cast(Workspace, origin, direction * weapon.maxRange, params)
		local victim = if result then TargetRegistry.forPart(result.Instance) else nil
		if result and victim then
			local zone = HitZones.forPartName(result.Instance.Name)
			local distance = (result.Position - origin).Magnitude
			DamageService.apply(
				attacker,
				victim,
				Damage.forHit(weapon.damage, distance, zone),
				weapon.id,
				zone
			)
		end
	end
	if relay then
		relay:FireAllClients(model, origin, directions, weapon.id)
	end
end

local function face(model: Model, point: Vector3)
	local pivot = model:GetPivot()
	local flat = Vector3.new(point.X, pivot.Position.Y, point.Z)
	if (flat - pivot.Position).Magnitude > 0.1 then
		model:PivotTo(CFrame.lookAt(pivot.Position, flat))
	end
end

local function computePath(bot: Bot, from: Vector3, to: Vector3)
	if bot.pathing then
		return
	end
	bot.pathing = true
	bot.lastPathAt = now()
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function()
			path:ComputeAsync(from, to)
		end)
		bot.pathing = false
		if ok and path.Status == Enum.PathStatus.Success then
			bot.waypoints = path:GetWaypoints()
			bot.waypointIndex = 2 -- the first waypoint is where the bot stands
		else
			bot.waypoints = {}
		end
	end)
end

local function walk(bot: Bot, model: Model, humanoid: Humanoid, goal: Vector3, t: number)
	local position = model:GetPivot().Position
	if (position - bot.lastPosition).Magnitude > 1 then
		bot.lastPosition, bot.lastProgressAt = position, t
	elseif t - bot.lastProgressAt > STUCK_SECONDS then
		bot.waypoints = {} -- stuck: jump and find a new path
		humanoid.Jump = true
		bot.lastProgressAt = t
	end
	if #bot.waypoints == 0 or t - bot.lastPathAt > REPATH_SECONDS then
		computePath(bot, position, goal)
	end
	local waypoint = bot.waypoints[bot.waypointIndex]
	if not waypoint then
		humanoid:MoveTo(goal)
		return
	end
	if (waypoint.Position - position).Magnitude < WAYPOINT_REACHED then
		bot.waypointIndex += 1
		waypoint = bot.waypoints[bot.waypointIndex]
		if not waypoint then
			return
		end
	end
	if waypoint.Action == Enum.PathWaypointAction.Jump then
		humanoid.Jump = true
	end
	humanoid:MoveTo(waypoint.Position)
end

local function think(bot: Bot, t: number)
	local model, target = bot.model, bot.target
	if not model or not target or target.humanoid.Health <= 0 then
		return
	end
	local humanoid = target.humanoid
	if not active then
		humanoid:Move(Vector3.zero)
		return
	end
	local nearest, visible = scan(bot, model)
	if visible then
		humanoid:Move(Vector3.zero)
		face(model, visible.root.Position)
		bot.seenSince = bot.seenSince or t
		if t - (bot.seenSince :: number) >= REACTION_SECONDS and t >= bot.nextShotAt then
			shoot(bot, model, visible)
			bot.burstLeft -= 1
			if bot.burstLeft <= 0 then
				bot.burstLeft = random:NextInteger(BURST_MIN, BURST_MAX)
				bot.nextShotAt = t + random:NextNumber(BURST_PAUSE_MIN, BURST_PAUSE_MAX)
			else
				bot.nextShotAt = t + 1 / FireControl.sustainedShotsPerSecond(bot.weapon)
			end
		end
		return
	end
	bot.seenSince = nil
	if nearest then
		walk(bot, model, humanoid, nearest.root.Position, t)
	end
end

-- Public ---------------------------------------------------------------------

-- Adds or removes bots so each team reaches its size (free-for-all: the whole match).
function BotService.sync(teams: { string }, teamSize: number, realCounts: { [string]: number })
	local wanted: { [string]: number } = {}
	if #teams > 0 then
		wanted = TeamBalance.botsWanted(teams, teamSize, realCounts)
	else
		local real = 0
		for _, count in realCounts do
			real += count
		end
		wanted[""] = if real > 0 then math.max(0, teamSize - real) else 0
	end
	local have: { [string]: { Bot } } = {}
	for _, bot in bots do
		local key = bot.team or ""
		have[key] = have[key] or {}
		table.insert(have[key], bot)
	end
	for key, list in have do
		local excess = #list - (wanted[key] or 0)
		for index = #list, #list - excess + 1, -1 do
			removeBot(list[index])
		end
	end
	for key, count in wanted do
		local current = if have[key] then #have[key] else 0
		for _ = current + 1, count do
			addBot(if key == "" then nil else key)
		end
	end
end

function BotService.list(): { BotInfo }
	local list: { BotInfo } = {}
	for _, bot in bots do
		table.insert(list, { id = bot.id, name = BOT_PREFIX .. bot.name, team = bot.team })
	end
	return list
end

function BotService.respawnAll()
	for _, bot in bots do
		task.spawn(spawnBot, bot)
	end
end

function BotService.setActive(value: boolean)
	active = value
end

function BotService.setRespawnDelay(seconds: number)
	respawnDelay = seconds
end

function BotService.start()
	relay = Remotes.unreliable("ShotRelay")
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < THINK_SECONDS then
			return
		end
		elapsed = 0
		local t = now()
		for _, bot in table.clone(bots) do
			think(bot, t)
		end
	end)
end

return BotService
