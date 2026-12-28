--!strict
-- Labelled AI bots that fill empty slots (GDD, Retention: bots fill empty
-- slots in Team Deathmatch and Free For All and leave as real players join).
-- They patrol and hunt with PathfindingService. When an enemy comes into view
-- (they see what is in front of them, and look round when hurt) they turn, wait
-- a human-like reaction time and fire short bursts while sidestepping; the aim
-- settles over the first second. They reload behind cover, back off when badly
-- hurt, and go to look where they last saw someone. How well they do all this
-- comes from Shared/Match/BotSkill, and at most two of them shoot at the same
-- person at once. They turn at a limited speed (AlignOrientation) rather
-- than snapping round, and think at staggered times so no one frame carries
-- them all. Their shots are server raycasts that go through the
-- same DamageService as players' hits, so friendly fire and spawn protection
-- apply.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BotGoals = require(ReplicatedStorage.Shared.Match.BotGoals)
local BotSkill = require(ReplicatedStorage.Shared.Match.BotSkill)
local Damage = require(ReplicatedStorage.Shared.Combat.Damage)
local FireControl = require(ReplicatedStorage.Shared.Combat.FireControl)
local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local HitZones = require(ReplicatedStorage.Shared.Combat.HitZones)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Soldier = require(ReplicatedStorage.Shared.Cosmetics.Soldier)
local TeamBalance = require(ReplicatedStorage.Shared.Match.TeamBalance)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local DamageService = require(script.Parent.DamageService)
local BreakService = require(script.Parent.BreakService)
local GlassService = require(script.Parent.GlassService)
local MapService = require(script.Parent.Parent.Maps.MapService)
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
	nextThinkAt: number,
	turner: AlignOrientation?,
	skill: BotSkill.Skill,
	ammo: number, -- rounds left in the magazine
	reloadUntil: number,
	engaging: Model?, -- who it is shooting at now
	alertUntil: number, -- just hurt: notices enemies behind it too
	lastHealth: number,
	strafe: number, -- -1 left, 0 still, 1 right
	strafeUntil: number,
	lastSeenAt: number,
	lastSeen: Vector3?, -- where it last saw an enemy, until it has looked there
	retreatUntil: number,
	retreatTo: Vector3?,
	nextRetreatAt: number,
	patrolTo: Vector3?, -- a place to walk to instead of straight at someone
	patrolUntil: number,
}

-- Placeholder tuning; adjust in play tests.
local THINK_SECONDS = 0.1
local HEADGEAR_SHARE = 0.7 -- of bots wear a hat, helmet or mask
local WALK_SPEED = 16
local FIGHT_SPEED = 9 -- aiming while moving, as for players
local ENGAGE_RANGE = 350
local REPATH_SECONDS = 4
local STUCK_SECONDS = 2
local BODY_RADIUS = 1.5 -- studs; a soldier is solid for about 1, and house stairs leave little more than 4
local WAYPOINT_REACHED = 4
local CORPSE_SECONDS = 3
local FIELD_OF_VIEW_DOT = 0.15 -- sees about 80 degrees to each side
local NOTICE_STUDS = 18 -- hears someone this close, whichever way it faces
local ALERT_SECONDS = 3
local STRAFE_MIN, STRAFE_MAX = 0.5, 1.3
local TOO_CLOSE_STUDS = 12
local STEP_AHEAD_STUDS = 5
local DROP_STUDS = 7 -- a floor further down than this counts as a drop
local COVER_DISTANCES = { 12, 22 }
local COVER_DIRECTIONS = 8
local RETREAT_SECONDS = 4
local RETREAT_COOLDOWN = 9
local SEARCH_SECONDS = 6 -- how long it remembers where it last saw someone
local PATROL_CHANCE = 0.45
local PATROL_SECONDS = 9
local INDOOR_CHANCE = 0.4 -- of the rest: a room, roof or cellar nearby instead
local INDOOR_STUDS = 110
local INDOOR_SECONDS = 14 -- stairs take longer than streets
local RELOAD_MIN, RELOAD_MAX = 1.6, 4
local TURN_RESPONSIVENESS = 40
local URGENT_FIGHT_STUDS = 45 -- a flag carrier ignores anyone further off
local FACING_DOT = 0.9 -- must be within about 25 degrees of the target to fire
local RESPAWN_STAGGER_SECONDS = 0.06 -- between bots when a whole team spawns
local EQUIPPED_ATTRIBUTE = "EquippedWeapon" -- clients draw this gun in the bot's hands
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
-- What the match wants a bot to do (ObjectiveService); nil = hunt and patrol.
local goalFor: ((id: string, team: string?, from: Vector3) -> BotGoals.Goal?)? = nil
local lobbyLevel = 1 -- how experienced the people here are (BotSkill)
local random = Random.new()

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- The class first, then a gun of it, so no class crowds the match.
local function pickWeapon(skill: BotSkill.Skill): WeaponConfig.Config
	local pools: { [string]: { WeaponConfig.Config } } = {}
	local classes: { string } = {}
	for _, config in Registry.all() do
		if config.slot == "Primary" and (skill.oneShotGuns or config.class ~= "Sniper") then
			if not pools[config.class] then
				pools[config.class] = {}
				table.insert(classes, config.class)
			end
			table.insert(pools[config.class], config)
		end
	end
	local pool = pools[classes[random:NextInteger(1, #classes)]]
	return pool[random:NextInteger(1, #pool)]
end

-- How far away a bot bothers to fire this gun.
local function engageRange(config: WeaponConfig.Config): number
	if config.pellets > 1 then
		return config.damage.falloffEnd * 0.9
	end
	return math.clamp(config.damage.falloffEnd * 1.3, 70, ENGAGE_RANGE)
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
	bot.model, bot.target, bot.turner = nil, nil, nil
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
	-- A random soldier, rig and hat each life (M7, M9), in the team's colours.
	local colour = TeamService.colour(bot.team)
	local rigs, hats = Catalog.RIGS, Catalog.HEADGEAR_STYLES
	local model = SoldierService.model(Soldier.random(lookRng), {
		shirt = colour,
		pants = colour:Lerp(Color3.new(), 0.4),
		rig = rigs[lookRng:NextInteger(1, #rigs)],
		headgear = if lookRng:NextNumber() < HEADGEAR_SHARE
			then {
				style = hats[lookRng:NextInteger(1, #hats)],
				main = colour:Lerp(Color3.new(), 0.55),
				trim = colour:Lerp(Color3.new(), 0.3),
			}
			else nil,
	})
	model.Name = BOT_PREFIX .. bot.name
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = model.Name
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- clients draw team markers
	humanoid.WalkSpeed = WALK_SPEED
	model:SetAttribute("Team", bot.team)
	model:SetAttribute("IsBot", true)
	model:SetAttribute(EQUIPPED_ATTRIBUTE, bot.weapon.id)
	return model
end

-- Turns the root towards a heading at a limited speed; off while walking,
-- when the humanoid turns itself.
local function addTurner(root: BasePart, speed: number): AlignOrientation
	local attachment = Instance.new("Attachment")
	attachment.Name = "TurnAttachment"
	attachment.Parent = root
	local turner = Instance.new("AlignOrientation")
	turner.Name = "Turner"
	turner.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turner.Attachment0 = attachment
	turner.MaxTorque = math.huge
	turner.MaxAngularVelocity = speed
	turner.Responsiveness = TURN_RESPONSIVENESS
	turner.Enabled = false
	turner.Parent = root
	return turner
end

function spawnBot(bot: Bot)
	despawn(bot)
	local mine = bot.generation
	bot.skill = BotSkill.pick(lobbyLevel, random:NextNumber())
	bot.weapon = pickWeapon(bot.skill)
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
		bot.turner = addTurner(root, bot.skill.turnSpeed)
	end
	local target = TargetRegistry.register(model, nil, bot.id)
	bot.model, bot.target = model, target
	bot.waypoints, bot.waypointIndex, bot.seenSince = {}, 1, nil
	bot.lastProgressAt, bot.lastPosition = now(), model:GetPivot().Position
	bot.ammo, bot.reloadUntil, bot.engaging = bot.weapon.magazineSize, 0, nil
	bot.alertUntil, bot.strafe, bot.strafeUntil = 0, 0, 0
	bot.lastSeen, bot.lastSeenAt = nil, 0
	bot.retreatUntil, bot.retreatTo, bot.nextRetreatAt = 0, nil, 0
	bot.patrolTo, bot.patrolUntil = nil, 0
	bot.burstLeft = random:NextInteger(bot.skill.burstMin, bot.skill.burstMax)
	if not target then
		return
	end
	bot.lastHealth = target.humanoid.Health
	target.humanoid.HealthChanged:Connect(function(health)
		if health < bot.lastHealth and bot.model == model then
			bot.alertUntil = now() + ALERT_SECONDS
		end
		bot.lastHealth = health
	end)
	DamageService.protect(model, SpawnService.PROTECTION_SECONDS)
	target.humanoid.Died:Connect(function()
		if bot.model == model then
			scheduleRespawn(bot, model)
		end
	end)
end

local function addBot(team: string?)
	local name = unusedCallSign()
	local skill = BotSkill.pick(lobbyLevel, random:NextNumber())
	local bot: Bot = {
		id = `bot:{name}`,
		name = name, -- the call sign; the model and roster add the [BOT] label
		team = team,
		weapon = pickWeapon(skill), -- picked again at every spawn
		skill = skill,
		generation = 0,
		waypoints = {},
		waypointIndex = 1,
		pathing = false,
		lastPathAt = -math.huge,
		lastProgressAt = 0,
		lastPosition = Vector3.zero,
		nextShotAt = 0,
		burstLeft = 0,
		nextThinkAt = now() + random:NextNumber(0, THINK_SECONDS),
		ammo = 0,
		reloadUntil = 0,
		alertUntil = 0,
		lastHealth = 0,
		strafe = 0,
		strafeUntil = 0,
		lastSeenAt = 0,
		retreatUntil = 0,
		nextRetreatAt = 0,
		patrolUntil = 0,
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

-- Whether the bot could be aware of someone there: in front of it, very close,
-- or anywhere at all just after being hurt.
local function notices(bot: Bot, root: BasePart, position: Vector3, t: number): boolean
	local offset = position - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude <= NOTICE_STUDS or t < bot.alertUntil then
		return true
	end
	return root.CFrame.LookVector:Dot(flat.Unit) >= FIELD_OF_VIEW_DOT
end

-- Whether enough other bots are already shooting at this person.
local function isCrowded(bot: Bot, enemy: TargetRegistry.Target): boolean
	if not enemy.player then
		return false
	end
	local attackers = 0
	for _, other in bots do
		if other ~= bot and other.engaging == enemy.model and other.model then
			attackers += 1
		end
	end
	return attackers >= BotSkill.MAX_ATTACKERS
end

-- The nearest enemy, and the nearest one in sight that is free to shoot at.
-- The third value is one in sight that others are already dealing with.
local function scan(
	bot: Bot,
	model: Model,
	root: BasePart,
	t: number
): (TargetRegistry.Target?, TargetRegistry.Target?, TargetRegistry.Target?)
	local position = root.Position
	local nearest, nearestDistance = nil, math.huge
	local visible, visibleDistance = nil, engageRange(bot.weapon)
	local crowded: TargetRegistry.Target? = nil
	for _, other in TargetRegistry.all() do
		if isEnemy(bot, other) then
			local distance = (other.root.Position - position).Magnitude
			if distance < nearestDistance then
				nearest, nearestDistance = other, distance
			end
			if
				distance < visibleDistance
				and (bot.engaging == other.model or notices(bot, root, other.root.Position, t))
				and canSee(model, other)
			then
				if isCrowded(bot, other) then
					crowded = other
				else
					visible, visibleDistance = other, distance
				end
			end
		end
	end
	return nearest, visible, crowded
end

-- A ray that sees only the map.
local function mapRay(from: Vector3, direction: Vector3): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = TargetRegistry.models()
	params.RespectCanCollide = true
	return Workspace:Raycast(from, direction, params)
end

-- Whether a few steps this way are clear and have a floor.
local function canStep(root: BasePart, direction: Vector3, studs: number): boolean
	if mapRay(root.Position, direction * studs) then
		return false
	end
	return mapRay(root.Position + direction * studs, Vector3.new(0, -DROP_STUDS, 0)) ~= nil
end

-- A nearby spot the enemy cannot see, or nil.
local function findCover(root: BasePart, enemyHead: Vector3): Vector3?
	local start = random:NextNumber(0, 2 * math.pi)
	for _, distance in COVER_DISTANCES do
		for index = 1, COVER_DIRECTIONS do
			local angle = start + index * 2 * math.pi / COVER_DIRECTIONS
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local spot = root.Position + direction * distance
			if mapRay(enemyHead, spot - enemyHead) and canStep(root, direction, distance) then
				return spot
			end
		end
	end
	return nil
end

-- Actions ------------------------------------------------------------------

local function scatter(direction: Vector3, degrees: number): Vector3
	local spin = random:NextNumber(0, 2 * math.pi)
	local tilt = math.rad(degrees) * math.sqrt(random:NextNumber())
	local frame = CFrame.lookAt(Vector3.zero, direction)
	return (frame * CFrame.Angles(0, 0, spin) * CFrame.Angles(tilt, 0, 0)).LookVector
end

local function shoot(bot: Bot, model: Model, enemy: TargetRegistry.Target, sinceFirstShot: number)
	local attacker = bot.target
	if not attacker then
		return
	end
	DamageService.unprotect(model) -- firing ends spawn protection, as for players
	local weapon = bot.weapon
	local origin = headOf(model)
	local aimHeight = if random:NextNumber() < bot.skill.headAimChance
		then 1.5
		else random:NextNumber(-0.5, 0.8)
	local aim = (enemy.root.Position + Vector3.new(0, aimHeight, 0) - origin).Unit
	local centre =
		scatter(aim, BotSkill.spread(bot.skill, sinceFirstShot, enemy.root.AssemblyLinearVelocity.Magnitude))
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
	GlassService.shot(origin, directions, weapon.maxRange)
	BreakService.shot(origin, directions, weapon.maxRange, weapon.damage.maxDamage)
	if relay then
		relay:FireAllClients(model, origin, directions, weapon.id)
	end
end

-- Starts (or keeps) turning towards a point; returns whether the bot is
-- already facing it closely enough to fire.
local function face(bot: Bot, target: TargetRegistry.Target, point: Vector3): boolean
	local position = target.root.Position
	local flat = Vector3.new(point.X - position.X, 0, point.Z - position.Z)
	local turner = bot.turner
	if not turner or flat.Magnitude < 0.1 then
		return true
	end
	target.humanoid.AutoRotate = false
	turner.CFrame = CFrame.lookAt(Vector3.zero, flat)
	turner.Enabled = true
	return target.root.CFrame.LookVector:Dot(flat.Unit) >= FACING_DOT
end

-- Hands turning back to the humanoid, which faces the way it walks.
local function stopFacing(bot: Bot, humanoid: Humanoid)
	if bot.turner then
		bot.turner.Enabled = false
	end
	humanoid.AutoRotate = true
end

local function computePath(bot: Bot, from: Vector3, to: Vector3)
	if bot.pathing then
		return
	end
	bot.pathing = true
	bot.lastPathAt = now()
	task.spawn(function()
		local path =
			PathfindingService:CreatePath({ AgentRadius = BODY_RADIUS, AgentHeight = 5, AgentCanJump = true })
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

-- Starts running for cover, if there is any. Not again for a while either way.
local function retreat(bot: Bot, root: BasePart, enemyHead: Vector3, t: number)
	bot.nextRetreatAt = t + RETREAT_COOLDOWN
	bot.retreatTo = findCover(root, enemyHead)
	bot.retreatUntil = if bot.retreatTo then t + RETREAT_SECONDS else 0
end

-- Sidesteps while facing the enemy; closes in or backs off to a sensible range.
local function fightMove(bot: Bot, root: BasePart, humanoid: Humanoid, enemy: Vector3, t: number)
	humanoid.WalkSpeed = FIGHT_SPEED
	if t >= bot.strafeUntil then
		bot.strafeUntil = t + random:NextNumber(STRAFE_MIN, STRAFE_MAX)
		bot.strafe = 0
		if random:NextNumber() < bot.skill.strafeChance then
			bot.strafe = if random:NextNumber() < 0.5 then -1 else 1
		end
	end
	local offset = enemy - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude < 0.1 then
		humanoid:Move(Vector3.zero)
		return
	end
	local ahead = flat.Unit
	local approach = 0
	if flat.Magnitude < TOO_CLOSE_STUDS then
		approach = -0.6
	elseif flat.Magnitude > engageRange(bot.weapon) * 0.5 then
		approach = 0.6
	end
	local wanted = Vector3.new(-ahead.Z, 0, ahead.X) * bot.strafe + ahead * approach
	if wanted.Magnitude < 0.1 then
		humanoid:Move(Vector3.zero)
	elseif canStep(root, wanted.Unit, STEP_AHEAD_STUDS) then
		humanoid:Move(wanted.Unit)
	else
		bot.strafe = -bot.strafe -- a wall or a drop: try the other way next time
		humanoid:Move(Vector3.zero)
	end
end

-- One round, and what follows it: the burst pause or the reload.
local function fire(bot: Bot, model: Model, enemy: TargetRegistry.Target, t: number, sinceFirstShot: number)
	local skill = bot.skill
	shoot(bot, model, enemy, sinceFirstShot)
	bot.burstLeft -= 1
	bot.ammo -= 1
	if bot.ammo <= 0 then
		bot.ammo = bot.weapon.magazineSize
		bot.reloadUntil = t + math.clamp(bot.weapon.reloadEmptySeconds, RELOAD_MIN, RELOAD_MAX)
	end
	if bot.burstLeft <= 0 then
		bot.burstLeft = random:NextInteger(skill.burstMin, skill.burstMax)
		bot.nextShotAt = t + random:NextNumber(skill.pauseMin, skill.pauseMax)
	else
		bot.nextShotAt = t + 1 / FireControl.sustainedShotsPerSecond(bot.weapon)
	end
end

local function fight(
	bot: Bot,
	model: Model,
	target: TargetRegistry.Target,
	enemy: TargetRegistry.Target,
	t: number
)
	local humanoid, root = target.humanoid, target.root
	bot.lastSeen, bot.lastSeenAt = enemy.root.Position, t
	local reloading = t < bot.reloadUntil
	local hurt = humanoid.Health < humanoid.MaxHealth * bot.skill.retreatHealth
	if (reloading or hurt) and t >= bot.nextRetreatAt then
		retreat(bot, root, headOf(enemy.model), t)
		if bot.retreatTo then
			return
		end
	end
	local facing = face(bot, target, enemy.root.Position)
	fightMove(bot, root, humanoid, enemy.root.Position, t)
	bot.seenSince = bot.seenSince or t
	local sinceFirstShot = t - (bot.seenSince :: number) - bot.skill.reactionSeconds
	if facing and not reloading and sinceFirstShot >= 0 and t >= bot.nextShotAt then
		fire(bot, model, enemy, t, sinceFirstShot)
	end
end

-- A room of an open house within reach, or nil.
local function nearbyRoom(root: BasePart): Vector3?
	local near: { Vector3 } = {}
	for _, spot in MapService.rooms() do
		if (spot - root.Position).Magnitude < INDOOR_STUDS then
			table.insert(near, spot)
		end
	end
	return if #near > 0 then near[random:NextInteger(1, #near)] else nil
end

-- Where to go with nobody in sight: the last place it saw someone, a spot on
-- the map, or the nearest enemy.
local function destination(bot: Bot, root: BasePart, nearest: TargetRegistry.Target, t: number): Vector3
	local seen = bot.lastSeen
	if seen then
		if
			t - bot.lastSeenAt < SEARCH_SECONDS
			and (seen - root.Position).Magnitude > WAYPOINT_REACHED * 2
		then
			return seen
		end
		bot.lastSeen = nil
	end
	local patrol = bot.patrolTo
	if patrol and (t >= bot.patrolUntil or (patrol - root.Position).Magnitude < WAYPOINT_REACHED * 2) then
		bot.patrolTo, patrol = nil, nil
	end
	if not patrol and t >= bot.patrolUntil then
		bot.patrolUntil = t + PATROL_SECONDS
		local points = MapService.spawns()
		if #points > 0 and random:NextNumber() < PATROL_CHANCE then
			patrol = points[random:NextInteger(1, #points)].cframe.Position
		elseif random:NextNumber() < INDOOR_CHANCE then
			patrol = nearbyRoom(root)
			if patrol then
				bot.patrolUntil = t + INDOOR_SECONDS
			end
		end
		bot.patrolTo = patrol
	end
	return patrol or nearest.root.Position
end

-- Goes to a zone or flag and stays there, shifting about a little.
local function pursue(
	bot: Bot,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	goal: BotGoals.Goal,
	t: number
)
	local offset = goal.position - root.Position
	local close = math.abs(offset.Y) < DROP_STUDS
		and Vector3.new(offset.X, 0, offset.Z).Magnitude <= goal.radius
	if not close then
		walk(bot, model, humanoid, goal.position, t)
		return
	end
	bot.waypoints, bot.lastProgressAt = {}, t
	if t >= bot.strafeUntil then
		bot.strafeUntil = t + random:NextNumber(STRAFE_MIN, STRAFE_MAX) * 2
		local angle = random:NextNumber(0, 2 * math.pi)
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		humanoid:MoveTo(
			if canStep(root, way, STEP_AHEAD_STUDS) then root.Position + way * 4 else root.Position
		)
	end
end

local function think(bot: Bot, t: number)
	local model, target = bot.model, bot.target
	if not model or not target or target.humanoid.Health <= 0 then
		bot.engaging = nil
		return
	end
	local humanoid, root = target.humanoid, target.root
	if not active then
		bot.engaging = nil
		humanoid:Move(Vector3.zero)
		return
	end
	local cover = bot.retreatTo
	if cover and t < bot.retreatUntil then
		bot.engaging, bot.seenSince = nil, nil
		if (cover - root.Position).Magnitude > WAYPOINT_REACHED then
			stopFacing(bot, humanoid)
			humanoid.WalkSpeed = WALK_SPEED
			humanoid:MoveTo(cover)
			return
		end
		bot.retreatTo = nil -- made it: turn round and carry on from here
	elseif cover then
		bot.retreatTo = nil
	end
	local nearest, visible, crowded = scan(bot, model, root, t)
	local goal = if goalFor then goalFor(bot.id, bot.team, root.Position) else nil
	if visible and goal and goal.urgent then
		if (visible.root.Position - root.Position).Magnitude > URGENT_FIGHT_STUDS then
			visible, crowded = nil, nil
		end
	end
	if visible then
		if bot.engaging ~= visible.model then
			bot.engaging, bot.seenSince = visible.model, nil -- a new target needs a new reaction
		end
		fight(bot, model, target, visible, t)
		return
	end
	bot.engaging, bot.seenSince = nil, nil
	if crowded then
		face(bot, target, crowded.root.Position)
		fightMove(bot, root, humanoid, crowded.root.Position, t)
		return
	end
	stopFacing(bot, humanoid)
	humanoid.WalkSpeed = WALK_SPEED
	if goal then
		pursue(bot, model, humanoid, root, goal, t)
	elseif nearest then
		walk(bot, model, humanoid, destination(bot, root, nearest, t), t)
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
	-- One every few frames: eleven soldiers in one frame is a visible hitch.
	for index, bot in bots do
		local mine = bot.generation
		task.delay((index - 1) * RESPAWN_STAGGER_SECONDS, function()
			if bot.generation == mine and table.find(bots, bot) then
				spawnBot(bot)
			end
		end)
	end
end

function BotService.setActive(value: boolean)
	active = value
end

-- How good the bots that spawn from now on should be (BotSkill levels).
function BotService.setLevel(level: number)
	lobbyLevel = level
end

function BotService.setGoals(chooser: (id: string, team: string?, from: Vector3) -> BotGoals.Goal?)
	goalFor = chooser
end

function BotService.setRespawnDelay(seconds: number)
	respawnDelay = seconds
end

function BotService.start()
	relay = Remotes.unreliable("ShotRelay")
	RunService.Heartbeat:Connect(function()
		local t = now()
		for _, bot in table.clone(bots) do
			if t >= bot.nextThinkAt then
				-- Keeps each bot's own offset; skips ahead after a long hitch.
				bot.nextThinkAt = math.max(bot.nextThinkAt + THINK_SECONDS, t)
				think(bot, t)
			end
		end
	end)
end

return BotService
