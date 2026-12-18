--!strict
-- Owns every player's loadout and which weapon is out. The client predicts a
-- switch instantly and tells the server; the server checks the request and
-- replies with the slot it actually has, so the client can correct itself.
-- CombatService reads LoadoutService.get() to know what a player is holding,
-- and listens for switches to cancel a reload on the weapon put away.
-- Players pick their two weapons with ChooseWeapon (a temporary picker until
-- the M6 loadout screen); the choice applies at the next spawn and is mirrored
-- in the LoadoutPrimary / LoadoutSecondary attributes for the client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DefaultLoadout = require(ReplicatedStorage.Shared.Weapons.DefaultLoadout)
local Loadout = require(ReplicatedStorage.Shared.Weapons.Loadout)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)

local LoadoutService = {}

type SwitchListener = (player: Player, previousId: string, state: Loadout.State) -> ()

local EQUIPPED_ATTRIBUTE = "EquippedWeapon"
local WARN_INTERVAL_SECONDS = 10
-- After this many refusals in a row, refused calls get no reply at all, so a
-- spam script cannot turn its flood into an equal flood of replies.
local MAX_REPLIED_REFUSALS = 3

type PlayerEntry = {
	state: Loadout.State,
	chosen: Loadout.Slots, -- applied at the next spawn
	lastSequence: number,
	refusalsInRow: number,
	lastWarnAt: number,
}

local entries: { [Player]: PlayerEntry } = {}
local switchListeners: { SwitchListener } = {}
-- Switching is a deliberate action: a burst of 6, then 4 per second, is far
-- above what a person can do and well below what a spam script sends.
local limiter = RateLimiter.new({ capacity = 6, refillPerSecond = 4 })
local chooseLimiter = RateLimiter.new({ capacity = 4, refillPerSecond = 1 })
local equipRemote: RemoteEvent? = nil

-- The same clock clients stamp shots with, so draw times compare directly.
local function now(): number
	return Workspace:GetServerTimeNow()
end

local function setState(player: Player, entry: PlayerEntry, state: Loadout.State)
	local previousId = Loadout.equippedId(entry.state)
	entry.state = state
	player:SetAttribute(EQUIPPED_ATTRIBUTE, Loadout.equippedId(state))
	if previousId ~= Loadout.equippedId(state) then
		for _, listener in switchListeners do
			task.spawn(listener, player, previousId, state)
		end
	end
end

local function warnThrottled(player: Player, entry: PlayerEntry)
	local t = now()
	if t - entry.lastWarnAt >= WARN_INTERVAL_SECONDS then
		entry.lastWarnAt = t
		local refusals = RateLimiter.refusals(limiter, tostring(player.UserId))
		warn(`[LoadoutService] {player.Name} exceeded the EquipSlot budget ({refusals} refusals so far)`)
	end
end

local function onEquipRequest(remote: RemoteEvent, player: Player, rawSlot: unknown, rawSequence: unknown)
	local entry = entries[player]
	local slot, seq = Validate.equip(rawSlot, rawSequence)
	if not entry or not slot or not seq then
		return -- malformed call: drop it without a reply
	end
	if not RateLimiter.tryConsume(limiter, tostring(player.UserId), now()) then
		entry.refusalsInRow += 1
		warnThrottled(player, entry)
		if entry.refusalsInRow > MAX_REPLIED_REFUSALS then
			return
		end
	else
		entry.refusalsInRow = 0
		setState(player, entry, Loadout.requestSwitch(entry.state, slot, Registry.get, now()))
	end
	entry.lastSequence = math.max(entry.lastSequence, seq)
	remote:FireClient(player, seq, entry.state.equipped)
end

local function publishChoice(player: Player, slots: Loadout.Slots)
	player:SetAttribute("LoadoutPrimary", slots.Primary)
	player:SetAttribute("LoadoutSecondary", slots.Secondary)
end

-- A weapon that exists and fits the slot; applied at the next spawn.
local function onChooseWeapon(player: Player, rawSlot: unknown, rawId: unknown)
	local entry = entries[player]
	local slot, weaponId = Validate.chooseWeapon(rawSlot, rawId)
	if not entry or not slot or not weaponId then
		return
	end
	if not RateLimiter.tryConsume(chooseLimiter, tostring(player.UserId), now()) then
		return
	end
	local config = Registry.get(weaponId)
	if not config or config.slot ~= slot then
		return
	end
	local current = entry.chosen
	entry.chosen = table.freeze({
		Primary = if slot == "Primary" then weaponId else current.Primary,
		Secondary = if slot == "Secondary" then weaponId else current.Secondary,
	})
	publishChoice(player, entry.chosen)
end

local function onPlayerAdded(player: Player)
	local entry: PlayerEntry = {
		chosen = DefaultLoadout,
		state = Loadout.new(DefaultLoadout, Registry.get, now()),
		lastSequence = 0,
		refusalsInRow = 0,
		lastWarnAt = -math.huge,
	}
	entries[player] = entry
	publishChoice(player, entry.chosen)
	player:SetAttribute(EQUIPPED_ATTRIBUTE, Loadout.equippedId(entry.state))
	player.CharacterAdded:Connect(function()
		setState(player, entry, Loadout.new(entry.chosen, Registry.get, now()))
		-- Tell the client too: a reply to an older request could otherwise
		-- arrive after its own respawn reset and leave it on the wrong slot.
		if equipRemote then
			equipRemote:FireClient(player, entry.lastSequence, entry.state.equipped)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	entries[player] = nil
	RateLimiter.forget(limiter, tostring(player.UserId))
	RateLimiter.forget(chooseLimiter, tostring(player.UserId))
end

function LoadoutService.start()
	local remote = Remotes.event("EquipSlot")
	equipRemote = remote
	remote.OnServerEvent:Connect(function(player: Player, slot: unknown, sequence: unknown)
		onEquipRequest(remote, player, slot, sequence)
	end)
	Remotes.event("ChooseWeapon").OnServerEvent:Connect(onChooseWeapon)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

function LoadoutService.get(player: Player): Loadout.State?
	local entry = entries[player]
	return if entry then entry.state else nil
end

function LoadoutService.onSwitched(listener: SwitchListener)
	table.insert(switchListeners, listener)
end

return LoadoutService
