--!strict
-- Owns every player's loadout and which weapon is out. The client predicts a
-- switch instantly and tells the server; the server checks the request and
-- replies with the slot it actually has, so the client can correct itself.
-- CombatService reads LoadoutService.get() to know what a player is holding,
-- and listens for switches to cancel a reload on the weapon put away.
-- Players pick their two weapons with ChooseWeapon (a temporary picker until
-- the M6 loadout screen); the choice applies at the next spawn and is mirrored
-- in the LoadoutPrimary / LoadoutSecondary attributes for the client.
-- Attachments work the same way (ChooseAttachments, applied at the next
-- spawn). configFor() gives the weapon as fitted for this life, built by
-- Attachments.build from the ids alone: the client never sends stats.
-- M5 (docs/M5_DESIGN.md): a gun must be unlocked (player level or Merits) and
-- each attachment unlocked by that gun's weapon level, checked on every choice
-- and again when weapons are fitted at spawn. Choices are saved in the profile
-- and restored when it loads. Without a profile (the test range) nothing is locked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local DefaultLoadout = require(ReplicatedStorage.Shared.Weapons.DefaultLoadout)
local Loadout = require(ReplicatedStorage.Shared.Weapons.Loadout)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local ProgressionService = require(script.Parent.ProgressionService)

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
	chosenAttachments: { [string]: { string } }, -- by weapon id; applied at the next spawn
	fitted: { [string]: WeaponConfig.Config }, -- this life's weapons, by id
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
-- Cycling through options in the picker sends one call per click.
local attachmentLimiter = RateLimiter.new({ capacity = 8, refillPerSecond = 2 })
local equipRemote: RemoteEvent? = nil

-- The same clock clients stamp shots with, so draw times compare directly.
local function now(): number
	return Workspace:GetServerTimeNow()
end

-- This life's fitted weapon, or the plain one if it isn't in the loadout.
local function lookupFor(entry: PlayerEntry): (id: string) -> WeaponConfig.Config?
	return function(id: string): WeaponConfig.Config?
		return entry.fitted[id] or Registry.get(id)
	end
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
		setState(player, entry, Loadout.requestSwitch(entry.state, slot, lookupFor(entry), now()))
	end
	entry.lastSequence = math.max(entry.lastSequence, seq)
	remote:FireClient(player, seq, entry.state.equipped)
end

local function publishChoice(player: Player, slots: Loadout.Slots)
	player:SetAttribute("LoadoutPrimary", slots.Primary)
	player:SetAttribute("LoadoutSecondary", slots.Secondary)
end

-- Unlock checks. No profile (the test range) means everything is open.
local function canUseWeapon(profile: Profile.Profile?, weaponId: string): boolean
	return profile == nil or Career.canUseWeapon(profile, weaponId)
end

local function allowedAttachments(profile: Profile.Profile?, weaponId: string, ids: { string }): { string }
	return if profile then Career.allowedAttachments(profile, weaponId, ids) else ids
end

-- Saves the choices with the profile's next save.
local function persist(player: Player, entry: PlayerEntry)
	ProgressionService.update(player, function(profile)
		return Career.saveLoadout(
			profile,
			entry.chosen.Primary,
			entry.chosen.Secondary,
			entry.chosenAttachments
		),
			nil
	end)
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
	if
		not config
		or config.slot ~= slot
		or not canUseWeapon(ProgressionService.profile(player), weaponId)
	then
		return
	end
	local current = entry.chosen
	entry.chosen = table.freeze({
		Primary = if slot == "Primary" then weaponId else current.Primary,
		Secondary = if slot == "Secondary" then weaponId else current.Secondary,
	})
	publishChoice(player, entry.chosen)
	persist(player, entry)
end

-- Attachment choices, validated shape first, then the rules in Attachments.build.
local function onChooseAttachments(player: Player, rawWeaponId: unknown, rawIds: unknown)
	local entry = entries[player]
	local weaponId, ids = Validate.chooseAttachments(rawWeaponId, rawIds)
	if not entry or not weaponId or not ids then
		return
	end
	if not RateLimiter.tryConsume(attachmentLimiter, tostring(player.UserId), now()) then
		return
	end
	local base = Registry.get(weaponId)
	if not base or not Attachments.build(base, ids) then
		return
	end
	if #allowedAttachments(ProgressionService.profile(player), weaponId, ids) ~= #ids then
		return -- one of them is still locked at this weapon level
	end
	local chosen = table.clone(entry.chosenAttachments)
	chosen[weaponId] = table.freeze(table.clone(ids))
	entry.chosenAttachments = chosen
	player:SetAttribute(`AttChosen_{weaponId}`, Attachments.encode(ids))
	persist(player, entry)
end

-- The weapons this life actually gets: a choice that is no longer unlocked
-- (or never was, e.g. a saved loadout from another server's data) falls back
-- to the default for that slot.
local function effectiveSlots(entry: PlayerEntry, profile: Profile.Profile?): Loadout.Slots
	local function pick(slot: "Primary" | "Secondary"): string
		local id = if slot == "Primary" then entry.chosen.Primary else entry.chosen.Secondary
		local config = Registry.get(id)
		if config and config.slot == slot and canUseWeapon(profile, id) then
			return id
		end
		return if slot == "Primary" then DefaultLoadout.Primary else DefaultLoadout.Secondary
	end
	return table.freeze({ Primary = pick("Primary"), Secondary = pick("Secondary") })
end

-- Fits this life's two weapons from the attachment choices and mirrors them
-- for the client's prediction. Attributes for weapons no longer carried are
-- cleared. Locked attachments are left off rather than refusing the weapon.
local function fitWeapons(player: Player, entry: PlayerEntry): Loadout.Slots
	for id in entry.fitted do
		player:SetAttribute(`AttActive_{id}`, nil)
	end
	local profile = ProgressionService.profile(player)
	local slots = effectiveSlots(entry, profile)
	local fitted: { [string]: WeaponConfig.Config } = {}
	for _, id in { slots.Primary, slots.Secondary } do
		local base = Registry.get(id)
		local ids = allowedAttachments(profile, id, entry.chosenAttachments[id] or {})
		local config = if base then Attachments.build(base, ids) else nil
		if base and not config then
			ids = {}
			config = Attachments.build(base, ids)
		end
		if config then
			fitted[id] = config
			player:SetAttribute(`AttActive_{id}`, Attachments.encode(ids))
		end
	end
	entry.fitted = fitted
	return slots
end

-- Restores the loadout saved in the profile. Unknown guns and attachment
-- lists that no longer build are skipped; locks are applied at spawn.
local function restoreSaved(player: Player, profile: Profile.Profile)
	local entry = entries[player]
	local saved = profile.loadout
	if not entry or not saved then
		return
	end
	local primary = Registry.get(saved.primary)
	local secondary = Registry.get(saved.secondary)
	entry.chosen = table.freeze({
		Primary = if primary and primary.slot == "Primary" then saved.primary else entry.chosen.Primary,
		Secondary = if secondary and secondary.slot == "Secondary"
			then saved.secondary
			else entry.chosen.Secondary,
	})
	local chosen: { [string]: { string } } = {}
	for weaponId, ids in saved.attachments do
		local base = Registry.get(weaponId)
		if base and #ids <= Validate.MAX_ATTACHMENTS and Attachments.build(base, ids) then
			chosen[weaponId] = table.freeze(table.clone(ids))
			player:SetAttribute(`AttChosen_{weaponId}`, Attachments.encode(ids))
		end
	end
	entry.chosenAttachments = chosen
	publishChoice(player, entry.chosen)
end

local function onPlayerAdded(player: Player)
	local entry: PlayerEntry = {
		chosen = DefaultLoadout,
		chosenAttachments = {},
		fitted = {},
		state = Loadout.new(DefaultLoadout, Registry.get, now()),
		lastSequence = 0,
		refusalsInRow = 0,
		lastWarnAt = -math.huge,
	}
	entries[player] = entry
	fitWeapons(player, entry)
	publishChoice(player, entry.chosen)
	player:SetAttribute(EQUIPPED_ATTRIBUTE, Loadout.equippedId(entry.state))
	player.CharacterAdded:Connect(function()
		local slots = fitWeapons(player, entry)
		setState(player, entry, Loadout.new(slots, lookupFor(entry), now()))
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
	RateLimiter.forget(attachmentLimiter, tostring(player.UserId))
end

function LoadoutService.start()
	local remote = Remotes.event("EquipSlot")
	equipRemote = remote
	remote.OnServerEvent:Connect(function(player: Player, slot: unknown, sequence: unknown)
		onEquipRequest(remote, player, slot, sequence)
	end)
	Remotes.event("ChooseWeapon").OnServerEvent:Connect(onChooseWeapon)
	Remotes.event("ChooseAttachments").OnServerEvent:Connect(onChooseAttachments)
	ProgressionService.onLoaded(restoreSaved)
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

-- The weapon as fitted for this life. Every gameplay rule on the server reads
-- weapons through here, never straight from the registry.
function LoadoutService.configFor(player: Player, weaponId: string): WeaponConfig.Config?
	local entry = entries[player]
	if entry and entry.fitted[weaponId] then
		return entry.fitted[weaponId]
	end
	return Registry.get(weaponId)
end

function LoadoutService.onSwitched(listener: SwitchListener)
	table.insert(switchListeners, listener)
end

return LoadoutService
