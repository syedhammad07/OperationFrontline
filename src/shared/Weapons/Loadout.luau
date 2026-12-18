--!strict
-- A player's two weapon slots and which one is out. Switching takes the new
-- weapon's draw time (GDD, Animation: 0.3–0.9 s). The server owns the real
-- loadout; the client runs the same code to predict the switch instantly.
-- Every change returns a new state table.

local WeaponConfig = require("./WeaponConfig")

local Loadout = {}

type Slot = WeaponConfig.Slot
export type Lookup = (id: string) -> WeaponConfig.Config?

-- Read-only: a loadout's slots are frozen once created.
export type Slots = {
	read Primary: string,
	read Secondary: string,
}

export type State = {
	slots: Slots,
	equipped: Slot,
	readyAt: number,
}

-- Float sums such as 2 + 0.35 can land a hair below 2.35.
local TIME_EPSILON = 1e-9

local function configFor(lookup: Lookup, id: string, slot: Slot): WeaponConfig.Config
	local config = lookup(id)
	if not config then
		error(`unknown weapon id {id}`, 3)
	end
	if config.slot ~= slot then
		error(`{id} belongs in the {config.slot} slot, not {slot}`, 3)
	end
	return config
end

local function idInSlot(slots: Slots, slot: Slot): string
	return if slot == "Primary" then slots.Primary else slots.Secondary
end

local function assertSlot(slot: any)
	if slot ~= "Primary" and slot ~= "Secondary" then
		error(`unknown slot {tostring(slot)}`, 3)
	end
end

function Loadout.new(slots: Slots, lookup: Lookup, now: number): State
	local primary = configFor(lookup, slots.Primary, "Primary")
	configFor(lookup, slots.Secondary, "Secondary")
	return {
		slots = table.freeze(table.clone(slots)),
		equipped = "Primary",
		readyAt = now + primary.drawSeconds,
	}
end

function Loadout.equippedId(state: State): string
	return idInSlot(state.slots, state.equipped)
end

function Loadout.requestSwitch(state: State, slot: Slot, lookup: Lookup, now: number): State
	assertSlot(slot)
	if slot == state.equipped then
		return state
	end
	local config = configFor(lookup, idInSlot(state.slots, slot), slot)
	return {
		slots = state.slots,
		equipped = slot,
		readyAt = now + config.drawSeconds,
	}
end

function Loadout.isReady(state: State, now: number): boolean
	return now + TIME_EPSILON >= state.readyAt
end

-- The numbers MovementState needs from the weapon in hand.
function Loadout.handling(
	state: State,
	lookup: Lookup
): { moveSpeedMultiplier: number, adsMoveSpeed: number, sprintToFireSeconds: number }
	local config = configFor(lookup, Loadout.equippedId(state), state.equipped)
	return {
		moveSpeedMultiplier = config.moveSpeedMultiplier,
		adsMoveSpeed = config.adsMoveSpeed,
		sprintToFireSeconds = config.sprintToFireSeconds,
	}
end

return Loadout
