--!strict
-- Fighting with what was picked up (Shared/Combat/Melee). A client says only
-- "swing", "throw", "draw", "stow" or "drop", and which way it looks; the
-- server owns what each player carries, times every swing and works out for
-- itself who was hit: in reach and in front, where that soldier was when the
-- attacker saw them, with nothing solid between. Damage goes through
-- DamageService like any bullet's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local PositionHistory = require(ReplicatedStorage.Shared.Combat.PositionHistory)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)

local BreakService = require(script.Parent.BreakService)
local DamageService = require(script.Parent.DamageService)
local GlassService = require(script.Parent.GlassService)
local MovementService = require(script.Parent.MovementService)
local TargetRegistry = require(script.Parent.TargetRegistry)

local MeleeService = {}

type Target = TargetRegistry.Target
type Held = {
	item: Melee.Item,
	uses: number?,
	character: Model,
	out: boolean,
	changedAt: number, -- when it was last drawn or put away
	swungAt: number,
}
type Flying = {
	owner: Target,
	item: Melee.Item,
	uses: number?,
	position: Vector3,
	velocity: Vector3,
	endsAt: number,
}
-- `places` are where to lay it, the best first.
export type DropListener = (item: Melee.Item, uses: number?, places: { CFrame }) -> ()

local TIMING_SLACK = 0.12 -- seconds of latency jitter forgiven on every timer
local REACH_SLACK = 1.2 -- studs forgiven, for people who are moving
local VIEW_DELAY = 0.15 -- how far behind the server a client sees others, beyond its ping
local MAX_REWIND = 0.5
local CHEST = Vector3.new(0, 0.6, 0)
local EYES = Vector3.new(0, 1.5, 0)
local THROW_AHEAD = 1.2 -- studs in front of the eyes a throw leaves from
local LAND_BACK = 0.8 -- studs short of what it struck, so it falls clear of it
local DROP_AHEAD = CFrame.new(0, 0, -1.5)

local held: { [Player]: Held } = {}
local flying: { Flying } = {}
local dropListeners: { DropListener } = {}
local limiter = RateLimiter.new({ capacity = 8, refillPerSecond = 6 })
local fx: RemoteEvent? = nil
local hitConfirm: RemoteEvent? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function tell(kind: string, character: Model?, id: string, ...: any)
	if fx then
		fx:FireAllClients(kind, character, id, ...)
	end
end

local function publish(character: Model, entry: Held?)
	local names = Melee.ATTRIBUTES
	-- The item changes last when there is one and first when it goes, so whoever
	-- listens for it always finds the rest already right (MeleeWorld).
	if not entry then
		character:SetAttribute(names.ITEM, nil)
	end
	character:SetAttribute(names.OUT, if entry and entry.out then true else nil)
	character:SetAttribute(names.USES, if entry then entry.uses else nil)
	if entry then
		character:SetAttribute(names.ITEM, entry.item.id)
	end
end

local function clear(player: Player)
	local entry = held[player]
	held[player] = nil
	if entry then
		publish(entry.character, nil)
	end
end

local function wear(player: Player, entry: Held)
	local uses = entry.uses
	if not uses then
		return
	end
	entry.uses = uses - 1
	if uses <= 1 then
		clear(player)
	else
		publish(entry.character, entry)
	end
end

local function mapOnly(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = TargetRegistry.models()
	params.RespectCanCollide = true
	return params
end

-- Everyone this attacker may hurt, and the nearest each came to them lately.
local function candidates(attacker: Target, from: Vector3, ping: number): ({ Target }, { Vector3 })
	local list: { Target }, places: { Vector3 } = {}, {}
	local t = now()
	local since = t - math.min(ping + VIEW_DELAY, MAX_REWIND)
	for _, target in TargetRegistry.all() do
		if DamageService.canDamage(attacker, target) then
			local _, seen = PositionHistory.closestDistance(target.history, from, since, t)
			table.insert(list, target)
			table.insert(places, seen or target.root.Position)
		end
	end
	return list, places
end

local function hurt(
	player: Player,
	attacker: Target,
	victim: Target,
	amount: number,
	item: Melee.Item,
	at: Vector3
)
	local dealt, killed = DamageService.apply(attacker, victim, amount, item.id, "Torso")
	if dealt > 0 and hitConfirm then
		hitConfirm:FireClient(player, 0, "Torso", dealt, killed)
	end
	tell("Hit", attacker.model, item.id, at)
end

-- The moment the blow lands, `windup` after the swing began.
local function strike(player: Player, entry: Held, direction: Vector3)
	local attacker = TargetRegistry.forPlayer(player)
	if
		held[player] ~= entry
		or not entry.out
		or not attacker
		or attacker.model ~= entry.character
		or attacker.humanoid.Health <= 0
	then
		return
	end
	local item = entry.item
	local from = attacker.root.Position
	local list, places = candidates(attacker, from, player:GetNetworkPing())
	local map = mapOnly()
	-- Someone behind a wall is out of the running, not a reason to miss.
	for index = #list, 1, -1 do
		local eyes = from + EYES
		if Workspace:Raycast(eyes, places[index] + CHEST - eyes, map) then
			table.remove(list, index)
			table.remove(places, index)
		end
	end
	local reach = direction * item.range
	GlassService.shot(from + EYES, { direction }, item.range)
	local index = Melee.choose(item, from, direction, places, REACH_SLACK)
	if index then
		local victim = list[index]
		local behind = Melee.isBehind(from, places[index], victim.root.CFrame.LookVector)
		hurt(player, attacker, victim, Melee.damage(item, behind), item, places[index] + CHEST)
		wear(player, entry)
		return
	end
	local wall = Workspace:Raycast(from + EYES, reach, map)
	if wall then
		tell("Wall", attacker.model, item.id, wall.Position)
		if BreakService.strike(wall.Instance, item.damage) or item.uses == 1 then
			wear(player, entry)
		end
	end
end

local function release(player: Player, entry: Held, direction: Vector3)
	local attacker = TargetRegistry.forPlayer(player)
	if held[player] ~= entry or not attacker or attacker.humanoid.Health <= 0 then
		return
	end
	local uses = entry.uses
	clear(player)
	local eyes = attacker.root.Position + EYES
	local wall = Workspace:Raycast(eyes, direction * THROW_AHEAD, mapOnly())
	local from = if wall then eyes else eyes + direction * THROW_AHEAD
	local velocity = direction * Melee.THROW_SPEED
	table.insert(flying, {
		owner = attacker,
		item = entry.item,
		uses = uses,
		position = from,
		velocity = velocity,
		endsAt = now() + Melee.THROW_SECONDS,
	})
	tell("Throw", attacker.model, entry.item.id, from, velocity)
end

local function layDown(item: Melee.Item, uses: number?, places: { CFrame })
	for _, listener in dropListeners do
		task.spawn(listener, item, uses, places)
	end
end

-- A thrown thing has met `victim`, or `part` of the map, at `at`. The bottle
-- breaks; the rest falls there for anyone to pick up.
local function land(shot: Flying, victim: Target?, part: Instance?, at: Vector3)
	local player = shot.owner.player
	local struck = false
	if victim and player and DamageService.canDamage(shot.owner, victim) then
		struck = true
		hurt(player, shot.owner, victim, shot.item.throwDamage, shot.item, at)
	elseif not victim and part then
		BreakService.strike(part, shot.item.damage)
	end
	tell("Land", shot.owner.model, shot.item.id, at, struck)
	local uses = Melee.landed(shot.uses)
	if uses ~= 0 then
		local way = shot.velocity.Unit
		local turned = CFrame.Angles(0, math.atan2(-way.X, -way.Z), 0)
		layDown(shot.item, uses, { CFrame.new(at - way * LAND_BACK) * turned })
	end
end

-- The first enemy a throw brushes on this step, and how far along it.
local function brushed(shot: Flying, step: Vector3): (Target?, number)
	local first: Target?, nearest = nil, math.huge
	for _, target in TargetRegistry.all() do
		local along = Melee.meets(shot.position, shot.position + step, target.root.Position)
		if along and along < nearest and DamageService.canDamage(shot.owner, target) then
			first, nearest = target, along
		end
	end
	return first, nearest
end

local function fly(dt: number)
	if #flying == 0 then
		return
	end
	local t = now()
	local down = Vector3.new(0, -Melee.THROW_GRAVITY, 0)
	for index = #flying, 1, -1 do
		local shot = flying[index]
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { shot.owner.model }
		local step = shot.velocity * dt + down * (dt * dt / 2)
		local hit = HitCast.cast(Workspace, shot.position, step, params)
		local victim, along = brushed(shot, step)
		if victim and (not hit or along * step.Magnitude <= (hit.Position - shot.position).Magnitude) then
			local at = shot.position + step * along
			GlassService.shot(shot.position, { step.Unit }, step.Magnitude * along)
			land(shot, victim, nil, at)
			table.remove(flying, index)
		elseif hit then
			GlassService.shot(shot.position, { step.Unit }, (hit.Position - shot.position).Magnitude)
			land(shot, TargetRegistry.forPart(hit.Instance), hit.Instance, hit.Position)
			table.remove(flying, index)
		elseif t > shot.endsAt then
			table.remove(flying, index)
		else
			GlassService.shot(shot.position, { step.Unit }, step.Magnitude)
			shot.position += step
			shot.velocity += down * dt
		end
	end
end

local function begin(player: Player, entry: Held, action: string, direction: Vector3)
	local t = now()
	local item = entry.item
	if
		not entry.out
		or t < entry.changedAt + Melee.DRAW_SECONDS - TIMING_SLACK
		or t < entry.swungAt + item.cooldown - TIMING_SLACK
	then
		return
	end
	entry.swungAt = t
	DamageService.unprotect(entry.character) -- like firing (GDD)
	MovementService.acted(player)
	tell("Swing", entry.character, item.id, action)
	task.delay(item.windup, if action == "Throw" then release else strike, player, entry, direction)
end

local function onAction(player: Player, rawAction: unknown, rawDirection: unknown)
	local action, direction = Validate.melee(rawAction, rawDirection)
	if not action or not RateLimiter.tryConsume(limiter, tostring(player.UserId), now()) then
		return
	end
	local entry = held[player]
	local soldier = TargetRegistry.forPlayer(player)
	if not entry or not soldier or soldier.model ~= entry.character or soldier.humanoid.Health <= 0 then
		return
	end
	if action == "Drop" then
		MeleeService.drop(player)
	elseif action == "Draw" or action == "Stow" then
		entry.out = action == "Draw"
		entry.changedAt = now()
		publish(entry.character, entry)
	elseif direction then
		begin(player, entry, action, direction)
	end
end

-- Puts an item in a living player's hand; false if they cannot take it.
-- Whatever they carried before is dropped.
function MeleeService.give(player: Player, id: string, uses: number?): boolean
	local item = Melee.get(id)
	local soldier = TargetRegistry.forPlayer(player)
	if not item or not soldier or soldier.humanoid.Health <= 0 then
		return false
	end
	MeleeService.drop(player)
	local entry: Held = {
		item = item,
		uses = uses or item.uses,
		character = soldier.model,
		out = true,
		changedAt = now(),
		swungAt = -math.huge,
	}
	held[player] = entry
	publish(soldier.model, entry)
	tell("Grab", soldier.model, item.id)
	return true
end

-- Lets go of what the player carries, to lie at their feet.
function MeleeService.drop(player: Player)
	local entry = held[player]
	if not entry then
		return
	end
	clear(player)
	local at = entry.character:GetPivot()
	local ahead = at * DROP_AHEAD
	-- Facing a crate or a wall, `ahead` is inside it, where nobody could reach.
	local blocked = Workspace:Raycast(at.Position, ahead.Position - at.Position, mapOnly())
	layDown(entry.item, entry.uses, if blocked then { at } else { ahead, at })
end

function MeleeService.onDropped(listener: DropListener)
	table.insert(dropListeners, listener)
end

-- Whether a player's gun is out of their hands: they hold something else, or
-- have only just put it away. CombatService refuses their shots.
function MeleeService.blocksGun(player: Player): boolean
	local entry = held[player]
	if not entry then
		return false
	end
	return entry.out or now() < entry.changedAt + Melee.STOW_SECONDS - TIMING_SLACK * 2
end

local function onPlayerAdded(player: Player)
	player.CharacterRemoving:Connect(function()
		held[player] = nil
	end)
end

function MeleeService.start()
	fx = Remotes.event("MeleeFx")
	hitConfirm = Remotes.event("HitConfirm")
	Remotes.event("Melee").OnServerEvent:Connect(onAction)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		held[player] = nil
		RateLimiter.forget(limiter, tostring(player.UserId))
	end)
	-- The dead let go of what they held.
	TargetRegistry.onRegistered(function(target)
		local player = target.player
		if player then
			target.humanoid.Died:Connect(function()
				local entry = held[player]
				if entry and entry.character == target.model then
					MeleeService.drop(player)
				end
			end)
		end
	end)
	RunService.Heartbeat:Connect(fly)
end

return MeleeService
