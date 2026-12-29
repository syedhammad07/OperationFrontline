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
Validate.MAX_VOTE_CHOICES = 15 -- every map; the vote screen has room for 15
Validate.MAX_ATTACHMENTS = 5 -- Attachments.MAX_GAMEPLAY
Validate.MAX_ATTACHMENT_ID_LENGTH = 24 -- Attachments.MAX_ID_LENGTH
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

local function isWord(value: unknown, maxLength: number): boolean
	if typeof(value) ~= "string" then
		return false
	end
	local text = value :: string
	return #text > 0 and #text <= maxLength and string.find(text, "[^%w_]") == nil
end

-- ChooseAttachments: a weapon id and a plain list of 0..5 attachment ids.
-- Whether the attachments exist and fit is checked by Attachments.build.
function Validate.chooseAttachments(weaponId: unknown, ids: unknown): (string?, { string }?)
	if not isWord(weaponId, MAX_WEAPON_ID_LENGTH) then
		return nil, nil
	end
	if typeof(ids) ~= "table" or getmetatable(ids :: any) ~= nil then
		return nil, nil
	end
	local list = ids :: { [any]: any }
	local count = 0
	for _ in list do
		count += 1
		if count > Validate.MAX_ATTACHMENTS then
			return nil, nil
		end
	end
	local clean: { string } = {}
	for index = 1, count do
		local item = list[index]
		if not isWord(item, Validate.MAX_ATTACHMENT_ID_LENGTH) then
			return nil, nil -- also catches gaps and non-numeric keys
		end
		clean[index] = item
	end
	return weaponId :: string, clean
end

-- UnlockWeapon: one weapon id. Whether it exists and its price are Career's check.
function Validate.unlockWeapon(weaponId: unknown): string?
	return if isWord(weaponId, MAX_WEAPON_ID_LENGTH) then weaponId :: string else nil
end

-- EquipCosmetic: ("Skin", skinId or "" for the plain finish, weaponId) or
-- ("Outfit", outfitId). Ownership is Career's check.
function Validate.equipCosmetic(kind: unknown, id: unknown, weaponId: unknown): (string?, string?, string?)
	if kind == "Outfit" and isWord(id, MAX_WEAPON_ID_LENGTH) and weaponId == nil then
		return "Outfit", id :: string, nil
	end
	if kind == "Skin" and isWord(weaponId, MAX_WEAPON_ID_LENGTH) then
		if id == "" then
			return "Skin", "", weaponId :: string
		elseif isWord(id, MAX_WEAPON_ID_LENGTH) then
			return "Skin", id :: string, weaponId :: string
		end
	end
	-- M6: cards, titles and sight colours always name an item; kill effects and charms may be
	-- "" to take them off.
	if
		(kind == "Card" or kind == "Title" or kind == "Sight")
		and isWord(id, MAX_WEAPON_ID_LENGTH)
		and weaponId == nil
	then
		return kind :: string, id :: string, nil
	end
	if (kind == "KillEffect" or kind == "Charm" or kind == "Headgear") and weaponId == nil then
		if id == "" or isWord(id, MAX_WEAPON_ID_LENGTH) then
			return kind :: string, id :: string, nil
		end
	end
	return nil, nil, nil
end

-- BuyCosmetic: a kind and an id. Whether it is for sale is Career's check.
function Validate.buyCosmetic(kind: unknown, id: unknown): (string?, string?)
	if isWord(kind, MAX_WEAPON_ID_LENGTH) and isWord(id, MAX_WEAPON_ID_LENGTH) then
		return kind :: string, id :: string
	end
	return nil, nil
end

-- EquipSoldier (M7): a table of at most the six look slots, each a short
-- word. Whether each key is a real option is Soldier.sanitize's check.
local SOLDIER_SLOTS =
	{ body = true, face = true, skin = true, hair = true, facialHair = true, expression = true }
function Validate.equipSoldier(look: unknown): { [string]: string }?
	if typeof(look) ~= "table" then
		return nil
	end
	local out: { [string]: string } = {}
	local count = 0
	for slot, key in look :: { [unknown]: unknown } do
		count += 1
		if count > 6 or typeof(slot) ~= "string" or not SOLDIER_SLOTS[slot] or not isWord(key, 32) then
			return nil
		end
		out[slot :: string] = key :: string
	end
	return out
end

-- Melee: an action, and for a blow or a throw the way the player looks (made a
-- unit vector here, so its length means nothing).
local MELEE_ACTIONS = { Swing = true, Throw = true, Draw = false, Stow = false, Drop = false }
function Validate.melee(action: unknown, direction: unknown): (string?, Vector3?)
	local aimed = if typeof(action) == "string" then MELEE_ACTIONS[action] else nil
	if aimed == nil then
		return nil, nil
	elseif not aimed then
		return action :: string, nil
	end
	if not isPosition(direction) or (direction :: Vector3).Magnitude < 0.5 then
		return nil, nil
	end
	return action :: string, (direction :: Vector3).Unit
end

function Validate.vote(choice: unknown): number?
	if isWhole(choice, 1, Validate.MAX_VOTE_CHOICES) then
		return choice :: number
	end
	return nil
end

return Validate
