--!strict
-- The one path by which anything loses health in a match (players' guns and
-- bots alike). It blocks friendly fire and spawn-protected targets, keeps each
-- life's damage ledger for assists (KillCredit), and reports every death once:
-- with the killer when a hit dealt the final damage, or with no killer for a
-- fall, a reset or anything else nobody caused (those score nothing).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Damage = require(ReplicatedStorage.Shared.Combat.Damage)
local KillCredit = require(ReplicatedStorage.Shared.Progression.KillCredit)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local TargetRegistry = require(script.Parent.TargetRegistry)

local DamageService = {}

type Target = TargetRegistry.Target

export type KillEvent = {
	killerId: string?,
	killerName: string?,
	killerTeam: string?,
	killerModel: Model?, -- for the victim's killcam
	victimId: string,
	victimName: string,
	victimTeam: string?,
	weaponId: string?,
	headshot: boolean,
	assists: { string },
	position: Vector3,
	at: number,
}

type KillListener = (event: KillEvent) -> ()

type LifeState = {
	ledger: KillCredit.Ledger,
	lastDamagedAt: number,
	protectedUntil: number,
	dead: boolean,
}

local PROTECTED_ATTRIBUTE = "SpawnProtected" -- read by the client to show protection

local lives: { [Model]: LifeState } = setmetatable({}, { __mode = "k" }) :: any
local killListeners: { KillListener } = {}
local enabled = true
local damageTaken: RemoteEvent? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function lifeOf(model: Model): LifeState
	local life = lives[model]
	if not life then
		life = {
			ledger = KillCredit.new(),
			lastDamagedAt = -math.huge,
			protectedUntil = -math.huge,
			dead = false,
		}
		lives[model] = life
	end
	return life
end

local function emit(event: KillEvent)
	for _, listener in killListeners do
		task.spawn(listener, event)
	end
end

local function killEvent(
	victim: Target,
	life: LifeState,
	killer: Target?,
	weaponId: string?,
	headshot: boolean
): KillEvent
	local killerId = if killer then killer.id else nil
	return {
		killerId = killerId,
		killerName = if killer then killer.displayName else nil,
		killerTeam = if killer then TargetRegistry.teamOf(killer) else nil,
		killerModel = if killer then killer.model else nil,
		victimId = victim.id,
		victimName = victim.displayName,
		victimTeam = TargetRegistry.teamOf(victim),
		weaponId = weaponId,
		headshot = headshot,
		assists = KillCredit.assists(life.ledger, killerId, now()),
		position = victim.root.Position,
		at = now(),
	}
end

-- Whether `attacker` may hurt `victim` at all right now.
function DamageService.canDamage(attacker: Target, victim: Target): boolean
	if not enabled or attacker.model == victim.model or victim.humanoid.Health <= 0 then
		return false
	end
	local attackerTeam = TargetRegistry.teamOf(attacker)
	if attackerTeam ~= nil and attackerTeam == TargetRegistry.teamOf(victim) then
		return false -- no friendly fire (GDD, Team Deathmatch)
	end
	return now() >= lifeOf(victim.model).protectedUntil
end

-- Applies damage from a hit. Returns the damage dealt and whether it killed.
function DamageService.apply(
	attacker: Target,
	victim: Target,
	amount: number,
	weaponId: string,
	zone: Damage.HitZone
): (number, boolean)
	if amount <= 0 or not DamageService.canDamage(attacker, victim) then
		return 0, false
	end
	local life = lifeOf(victim.model)
	local t = now()
	local dealt = math.min(amount, victim.humanoid.Health)
	life.ledger = KillCredit.record(life.ledger, attacker.id, dealt, t)
	life.lastDamagedAt = t
	victim.humanoid:TakeDamage(amount)
	if victim.player and damageTaken then
		damageTaken:FireClient(victim.player, attacker.root.Position, dealt)
	end
	if victim.humanoid.Health > 0 or life.dead then
		return dealt, false
	end
	life.dead = true
	emit(killEvent(victim, life, attacker, weaponId, zone == "Head"))
	return dealt, true
end

-- Seconds since this model last took damage (for health regeneration).
function DamageService.secondsSinceDamage(model: Model): number
	local life = lives[model]
	return if life then now() - life.lastDamagedAt else math.huge
end

-- Spawn protection (GDD: 1.5 s or until the player fires).
function DamageService.protect(model: Model, seconds: number)
	lifeOf(model).protectedUntil = now() + seconds
	model:SetAttribute(PROTECTED_ATTRIBUTE, true)
	task.delay(seconds, function()
		local life = lives[model]
		if life and now() >= life.protectedUntil then
			model:SetAttribute(PROTECTED_ATTRIBUTE, nil)
		end
	end)
end

function DamageService.unprotect(model: Model)
	local life = lives[model]
	if life and life.protectedUntil > -math.huge then
		life.protectedUntil = -math.huge
		model:SetAttribute(PROTECTED_ATTRIBUTE, nil)
	end
end

-- Off during results and the map vote, so nothing dies between matches.
function DamageService.setEnabled(value: boolean)
	enabled = value
end

function DamageService.onKill(listener: KillListener)
	table.insert(killListeners, listener)
end

-- Deaths that no hit caused still need reporting, once.
local function watch(target: Target)
	target.humanoid.Died:Connect(function()
		local life = lifeOf(target.model)
		if not life.dead then
			life.dead = true
			emit(killEvent(target, life, nil, nil, false))
		end
	end)
end

function DamageService.start()
	damageTaken = Remotes.event("DamageTaken")
	TargetRegistry.onRegistered(watch)
	for _, target in TargetRegistry.all() do
		watch(target)
	end
end

return DamageService
