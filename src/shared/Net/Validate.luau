--!strict
-- Shape checks for every client-to-server remote (GDD, Security). Each
-- returns the cleaned payload, or nil when anything is off: wrong types, NaN,
-- infinity, values far outside the map, oversized or padded tables, tables
-- with metatables or over-long strings. Handlers call these first and drop
-- the call silently on nil. Game-rule checks (weapon owned, fire rate, hit
-- geometry) come after, in the services.

local Validate = {}

Validate.MAX_PELLETS = 12
Validate.MAX_COORDINATE = 1e5 -- studs; maps are far smaller
Validate.MAX_VOTE_CHOICES = 3
local MAX_ID = 2 ^ 31
local MAX_SEQUENCE = 2 ^ 31
local MAX_WEAPON_ID_LENGTH = 40

export type FirePayload = {
	read shotId: number,
	read origin: Vector3,
	read directions: { Vector3 },
	read firedAt: number,
}

export type HitPayload = {
	read shotId: number,
	read pellet: number,
	read part: Instance,
	read position: Vector3,
}

export type Slot = "Primary" | "Secondary"

local function isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isWhole(value: unknown, low: number, high: number): boolean
	return isFiniteNumber(value)
		and math.floor(value :: number) == value
		and (value :: number) >= low
		and (value :: number) <= high
end

local function isPosition(value: unknown): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	local v = value :: Vector3
	for _, axis in { v.X, v.Y, v.Z } do
		if not isFiniteNumber(axis) or math.abs(axis) > Validate.MAX_COORDINATE then
			return false
		end
	end
	return true
end

-- A plain list of 1..max Vector3s with no other keys and no metatable.
local function readDirections(value: unknown): { Vector3 }?
	if typeof(value) ~= "table" or getmetatable(value :: any) ~= nil then
		return nil
	end
	local list = value :: { [any]: any }
	local count = 0
	for _ in list do
		count += 1
		if count > Validate.MAX_PELLETS then
			return nil
		end
	end
	if count == 0 then
		return nil
	end
	local directions: { Vector3 } = {}
	for index = 1, count do
		local item = list[index]
		if not isPosition(item) then
			return nil -- also catches gaps and non-numeric keys
		end
		directions[index] = item
	end
	return directions
end

function Validate.fire(shotId: unknown, origin: unknown, directions: unknown, firedAt: unknown): FirePayload?
	if not isWhole(shotId, 1, MAX_ID) or not isPosition(origin) then
		return nil
	end
	if not isFiniteNumber(firedAt) or (firedAt :: number) < 0 then
		return nil
	end
	local list = readDirections(directions)
	if not list then
		return nil
	end
	return table.freeze({
		shotId = shotId :: number,
		origin = origin :: Vector3,
		directions = table.freeze(list),
		firedAt = firedAt :: number,
	})
end

function Validate.hit(shotId: unknown, pellet: unknown, part: unknown, position: unknown): HitPayload?
	if not isWhole(shotId, 1, MAX_ID) or not isWhole(pellet, 1, Validate.MAX_PELLETS) then
		return nil
	end
	if typeof(part) ~= "Instance" or not isPosition(position) then
		return nil
	end
	return table.freeze({
		shotId = shotId :: number,
		pellet = pellet :: number,
		part = part :: Instance,
		position = position :: Vector3,
	})
end

function Validate.reload(action: unknown): ("start" | "cancel")?
	if action == "start" then
		return "start"
	elseif action == "cancel" then
		return "cancel"
	end
	return nil
end

local function readSlot(value: unknown): Slot?
	if value == "Primary" then
		return "Primary"
	elseif value == "Secondary" then
		return "Secondary"
	end
	return nil
end

function Validate.equip(slot: unknown, sequence: unknown): (Slot?, number?)
	local cleanSlot = readSlot(slot)
	if not cleanSlot or not isWhole(sequence, 0, MAX_SEQUENCE) then
		return nil, nil
	end
	return cleanSlot, sequence :: number
end

-- Shape only: whether the weapon exists and fits the slot is the service's check.
function Validate.chooseWeapon(slot: unknown, weaponId: unknown): (Slot?, string?)
	local cleanSlot = readSlot(slot)
	if not cleanSlot or typeof(weaponId) ~= "string" then
		return nil, nil
	end
	local id = weaponId :: string
	if #id == 0 or #id > MAX_WEAPON_ID_LENGTH or string.find(id, "[^%w_]") then
		return nil, nil
	end
	return cleanSlot, id
end

function Validate.vote(choice: unknown): number?
	if isWhole(choice, 1, Validate.MAX_VOTE_CHOICES) then
		return choice :: number
	end
	return nil
end

return Validate
