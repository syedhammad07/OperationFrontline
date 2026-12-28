--!strict
-- Server authority over shooting (GDD, Server-validated hits). The client
-- reports each shot when fired and each hit when its bullet lands; it never
-- sends damage. For every shot the server checks:
--   1. the equipped weapon is drawn, within its fire rate and has ammo the
--      server tracks (FireControl + a token bucket per weapon);
--   2. the origin is near where the server saw the shooter (HitValidator);
-- and for every hit:
--   3. the target was there when the bullet arrived, rewound by ping;
--   4. nothing solid blocks the line from muzzle to hit point (a raycast);
--   5. the hit lies on the shot's path and within range (HitValidator).
-- Then damage comes from the weapon file, by distance and body part, and is
-- applied through DamageService (friendly fire, spawn protection, kill credit).
-- Every argument first passes Net/Validate's shape checks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Damage = require(ReplicatedStorage.Shared.Combat.Damage)
local FireControl = require(ReplicatedStorage.Shared.Combat.FireControl)
local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local HitValidator = require(ReplicatedStorage.Shared.Combat.HitValidator)
local HitZones = require(ReplicatedStorage.Shared.Combat.HitZones)
local Loadout = require(ReplicatedStorage.Shared.Weapons.Loadout)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local BreakService = require(script.Parent.BreakService)
local DamageService = require(script.Parent.DamageService)
local GlassService = require(script.Parent.GlassService)
local LoadoutService = require(script.Parent.LoadoutService)
local MeleeService = require(script.Parent.MeleeService)
local MovementService = require(script.Parent.MovementService)
local ShotTally = require(script.Parent.ShotTally)
local TargetRegistry = require(script.Parent.TargetRegistry)

local CombatService = {}

type ShotRecord = {
	pellets: { HitValidator.Shot }, -- one per pellet; bullets have one
	landed: { [number]: boolean }, -- pellets that already hit something
	config: WeaponConfig.Config, -- the weapon as fitted when it fired
	counted: boolean, -- already counted as a hit for accuracy (once per shot)
}

type PlayerCombat = {
	fire: { [string]: FireControl.State }, -- by weapon id
	shots: { [number]: ShotRecord },
	shotOrder: { number },
	lastShotId: number,
	lastWarnAt: number,
}

local MAX_SHOT_RECORDS = 64 -- recent shots that can still report a hit
local MAX_SHOT_ID_JUMP = 1000
local DRAW_TOLERANCE_SECONDS = 0.1 -- latency jitter on the draw timer
local RELOAD_TOLERANCE_SECONDS = 0.1 -- latency jitter on the reload timer
local FIRE_RATE_TOLERANCE = 1.15 -- 15% above the weapon's rate, for jitter
local FIRE_BURST = 3 -- shots that may arrive bunched together
local HITCH_SECONDS = 0.5 -- a network stall this long never costs an honest player a shot
local LOS_END_MARGIN = 0.5 -- studs short of the hit point, to skip the target's own surface
local WARN_INTERVAL_SECONDS = 5
local ARM_CENTRE = Vector3.new(0, 0.8, 0) -- chest height above the root part
local ARM_REACH = 1.5 -- studs; the usual hit tolerance is added to it
local LEG_CENTRE = Vector3.new(0, -1.9, 0) -- the knees of someone standing
local LEG_REACH = 1.4

local combat: { [Player]: PlayerCombat } = {}
local fireLimiters: { [string]: { RateLimiter.Limiter } } = {}
-- A shotgun blast lands up to 8 pellet hits at once.
local hitLimiter = RateLimiter.new({ capacity = 16, refillPerSecond = 40 })
local reloadLimiter = RateLimiter.new({ capacity = 3, refillPerSecond = 2 })

local remotes: {
	hitConfirm: RemoteEvent?,
	ammoSync: RemoteEvent?,
	resupply: RemoteEvent?,
	shotRelay: UnreliableRemoteEvent?,
} =
	{}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function gravity(): Vector3
	return Vector3.new(0, -Workspace.Gravity, 0)
end

-- Two limits per weapon: one on how fast shots may come right now, one on how
-- many anyone can keep up.
local function withinFireRate(player: Player, config: WeaponConfig.Config, t: number): boolean
	local limiters = fireLimiters[config.id]
	if not limiters then
		limiters = {
			RateLimiter.new(FireControl.serverBudget(config, FIRE_RATE_TOLERANCE, FIRE_BURST)),
			RateLimiter.new(FireControl.longRunBudget(config, HITCH_SECONDS)),
		}
		fireLimiters[config.id] = limiters
	end
	local key = tostring(player.UserId)
	for _, limiter in limiters do
		if not RateLimiter.tryConsume(limiter, key, t) then
			return false
		end
	end
	return true
end

-- In Studio, refusals are counted by reason on ServerStorage, so a play test can
-- tell honest shots that were lost from shots that deserved it.
local function countRefusal(reason: string)
	if RunService:IsStudio() then
		local name = "Refused_" .. string.gsub(reason, "%W", "_")
		ServerStorage:SetAttribute(name, ((ServerStorage:GetAttribute(name) :: number?) or 0) + 1)
	end
end

local function reject(player: Player, state: PlayerCombat, reason: string)
	countRefusal(reason)
	local t = now()
	if t - state.lastWarnAt >= WARN_INTERVAL_SECONDS then
		state.lastWarnAt = t
		warn(`[CombatService] rejected {player.Name}: {reason}`)
	end
end

local function fireStateFor(state: PlayerCombat, config: WeaponConfig.Config): FireControl.State
	return state.fire[config.id] or FireControl.new(config)
end

local function rememberShot(state: PlayerCombat, shotId: number, record: ShotRecord)
	state.shots[shotId] = record
	table.insert(state.shotOrder, shotId)
	if #state.shotOrder > MAX_SHOT_RECORDS then
		state.shots[table.remove(state.shotOrder, 1) :: number] = nil
	end
end

local function relayShot(
	shooter: Player,
	origin: Vector3,
	directions: { Vector3 },
	config: WeaponConfig.Config
)
	local relay = remotes.shotRelay
	if not relay then
		return
	end
	for _, other in Players:GetPlayers() do
		if other ~= shooter then
			relay:FireClient(other, shooter, origin, directions, config.id, config.suppressed == true)
		end
	end
end

local function syncAmmo(player: Player, weaponId: string, fire: FireControl.State)
	if remotes.ammoSync then
		remotes.ammoSync:FireClient(player, weaponId, fire.magazine, fire.reserve)
	end
end

-- Check 1 and 2, then spend a round.
local function onFire(player: Player, ...: unknown)
	local state = combat[player]
	local payload = Validate.fire(...)
	if not state or not payload then
		return
	end
	local id = payload.shotId
	if id <= state.lastShotId or id > state.lastShotId + MAX_SHOT_ID_JUMP then
		return -- replayed or nonsense id
	end
	state.lastShotId = id
	local loadout = LoadoutService.get(player)
	local shooter = TargetRegistry.forPlayer(player)
	if not loadout or not shooter or shooter.humanoid.Health <= 0 then
		return
	end
	local config = LoadoutService.configFor(player, Loadout.equippedId(loadout))
	if not config then
		return
	end
	if MeleeService.blocksGun(player) then
		return reject(player, state, "fired with a melee item in hand")
	end
	local t = now()
	if not Loadout.isReady(loadout, t + DRAW_TOLERANCE_SECONDS) then
		return reject(player, state, "fired while drawing")
	end
	if not withinFireRate(player, config, t) then
		return reject(player, state, "fire rate")
	end
	local pelletsOk, pelletReason =
		HitValidator.checkPellets(payload.directions, config.pellets, config.pelletSpreadDegrees or 0)
	if not pelletsOk then
		return reject(player, state, pelletReason or "bad pellets")
	end
	local pellets: { HitValidator.Shot } = {}
	for index, direction in payload.directions do
		pellets[index] = { origin = payload.origin, direction = direction, firedAt = payload.firedAt }
	end
	local ok, reason = HitValidator.checkShot({
		shot = pellets[1],
		now = t,
		ping = player:GetNetworkPing(),
		shooterHistory = shooter.history,
		shooterSpeed = (shooter.root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude,
		shooterFall = -shooter.root.AssemblyLinearVelocity.Y,
		tuning = HitValidator.DEFAULT_TUNING,
	})
	if not ok then
		return reject(player, state, reason or "bad shot")
	end
	local fire, consumed, ammoReason =
		FireControl.serverConsume(fireStateFor(state, config), config, t, RELOAD_TOLERANCE_SECONDS)
	state.fire[config.id] = fire
	if not consumed then
		syncAmmo(player, config.id, fire)
		return reject(player, state, ammoReason or "no ammo")
	end
	DamageService.unprotect(shooter.model) -- firing ends spawn protection (GDD)
	rememberShot(state, id, { pellets = pellets, landed = {}, config = config, counted = false })
	ShotTally.fired(player, config.id)
	MovementService.acted(player)
	GlassService.shot(payload.origin, payload.directions, config.maxRange)
	BreakService.shot(payload.origin, payload.directions, config.maxRange, config.damage.maxDamage)
	relayShot(player, payload.origin, payload.directions, config)
end

-- Check 4: a straight line from muzzle to hit point. At long range the real
-- path is an arc; the chord is a close approximation (see known issues).
-- Only the map can block it. Other soldiers are left out: the shooter's screen
-- shows them a moment late, so a bullet that passed someone there could be
-- refused because of where they stand now (B-27).
local function isBlocked(origin: Vector3, hitPosition: Vector3): boolean
	local offset = hitPosition - origin
	local length = offset.Magnitude
	if length <= LOS_END_MARGIN then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = TargetRegistry.models()
	params.RespectCanCollide = true
	return Workspace:Raycast(origin, offset.Unit * (length - LOS_END_MARGIN), params) ~= nil
end

-- Checks 3, 4 and 5, then applies damage.
local function onHit(player: Player, ...: unknown)
	local state = combat[player]
	local payload = Validate.hit(...)
	if not state or not payload then
		return
	end
	local part = payload.part
	if not part:IsA("BasePart") or not part:IsDescendantOf(Workspace) then
		return
	end
	if not RateLimiter.tryConsume(hitLimiter, tostring(player.UserId), now()) then
		return reject(player, state, "hit rate")
	end
	local record = state.shots[payload.shotId]
	local shot = record and record.pellets[payload.pellet]
	if not record or not shot or record.landed[payload.pellet] then
		return
	end
	local target = TargetRegistry.forPart(part)
	local shooter = TargetRegistry.forPlayer(player)
	if not target or not shooter or shooter.humanoid.Health <= 0 then
		return -- a dead shooter's bullets in flight do no damage (review L1)
	end
	if not DamageService.canDamage(shooter, target) then
		return -- teammate, spawn-protected or already dead
	end
	local position = payload.position
	local partOffset = part.Position - target.root.Position
	local partRadius = part.Size.Magnitude / 2
	if HitCast.isArm(part) then
		-- Clients pose the arms on the gun; the server only sees them at the
		-- soldier's sides. An arm can be anywhere within reach of the chest.
		-- It still only ever scores a limb hit.
		partOffset, partRadius = ARM_CENTRE, ARM_REACH
	elseif HitCast.isLeg(part) then
		-- Likewise the legs (Locomotion): the server never sees them step.
		partOffset, partRadius = LEG_CENTRE, LEG_REACH
	end
	local config = record.config
	local ok, reason, _, rootAtHit = HitValidator.checkHit({
		shot = shot,
		hitPosition = position,
		speed = config.muzzleVelocity,
		maxRange = config.maxRange,
		gravity = gravity(),
		now = now(),
		ping = player:GetNetworkPing(),
		targetHistory = target.history,
		partOffset = partOffset,
		partRadius = partRadius,
		tuning = HitValidator.DEFAULT_TUNING,
	})
	if not ok then
		return reject(player, state, reason or "bad hit")
	end
	if isBlocked(shot.origin, position) then
		return reject(player, state, "line of sight blocked")
	end
	record.landed[payload.pellet] = true
	local zone =
		HitZones.resolve(part.Name, position - (rootAtHit or target.root.Position), partOffset, part.Size)
	local distance = (position - shot.origin).Magnitude
	local dealt, killed =
		DamageService.apply(shooter, target, Damage.forHit(config.damage, distance, zone), config.id, zone)
	if dealt > 0 and not record.counted then
		record.counted = true
		ShotTally.hit(player, config.id)
	end
	if dealt > 0 and remotes.hitConfirm then
		remotes.hitConfirm:FireClient(player, payload.shotId, zone, dealt, killed)
	end
end

local function onReload(player: Player, rawAction: unknown)
	local action = Validate.reload(rawAction)
	if not action then
		return
	end
	local state = combat[player]
	local loadout = LoadoutService.get(player)
	if not state or not loadout then
		return
	end
	local t = now()
	if not RateLimiter.tryConsume(reloadLimiter, tostring(player.UserId), t) then
		return reject(player, state, "reload rate")
	end
	local config = LoadoutService.configFor(player, Loadout.equippedId(loadout))
	if config then
		-- Apply a reload whose timer already ran out before starting another (review H4).
		local fire = FireControl.update(fireStateFor(state, config), config, t)
		state.fire[config.id] = if action == "cancel"
			then FireControl.cancelReload(fire) -- the client sprinted (review M4)
			else FireControl.startReload(fire, config, t)
	end
end

-- Putting a weapon away cancels its reload (GDD, Mechanics > Reloading).
local function onSwitched(player: Player, previousId: string)
	local state = combat[player]
	local fire = state and state.fire[previousId]
	local config = LoadoutService.configFor(player, previousId)
	if state and fire and config then
		-- A reload that already finished counts; only an unfinished one is cancelled (review H4).
		state.fire[previousId] = FireControl.cancelReload(FireControl.update(fire, config, now()))
	end
end

-- A kill is worth a spare magazine, so a good run does not end on 0 / 0.
local function onKill(event: DamageService.KillEvent)
	local player = if event.killerModel then Players:GetPlayerFromCharacter(event.killerModel) else nil
	local state = player and combat[player]
	if not player or not state or not event.weaponId or event.killerId == event.victimId then
		return
	end
	local config = LoadoutService.configFor(player, event.weaponId)
	if not config then
		return
	end
	local fire = FireControl.update(fireStateFor(state, config), config, now())
	state.fire[config.id] = FireControl.resupply(fire, config)
	if remotes.resupply then
		remotes.resupply:FireClient(player, config.id)
	end
end

local function onPlayerAdded(player: Player)
	local state: PlayerCombat =
		{ fire = {}, shots = {}, shotOrder = {}, lastShotId = 0, lastWarnAt = -math.huge }
	combat[player] = state
	player.CharacterAdded:Connect(function()
		-- New life, fresh ammo; shot ids keep counting so old ones cannot replay.
		table.clear(state.fire)
		table.clear(state.shots)
		table.clear(state.shotOrder)
	end)
end

local function onPlayerRemoving(player: Player)
	combat[player] = nil
	ShotTally.forget(player) -- a player who leaves mid-match gets no match result
	local key = tostring(player.UserId)
	for _, limiters in fireLimiters do
		for _, limiter in limiters do
			RateLimiter.forget(limiter, key)
		end
	end
	RateLimiter.forget(hitLimiter, key)
	RateLimiter.forget(reloadLimiter, key)
end

function CombatService.start()
	remotes.hitConfirm = Remotes.event("HitConfirm")
	remotes.ammoSync = Remotes.event("AmmoSync")
	remotes.resupply = Remotes.event("Resupply")
	DamageService.onKill(onKill)
	remotes.shotRelay = Remotes.unreliable("ShotRelay")
	Remotes.event("Fire").OnServerEvent:Connect(onFire)
	Remotes.event("Hit").OnServerEvent:Connect(onHit)
	Remotes.event("Reload").OnServerEvent:Connect(onReload)
	LoadoutService.onSwitched(onSwitched)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return CombatService
