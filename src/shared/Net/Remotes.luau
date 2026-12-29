--!strict
-- One place that names every remote. The server creates them once at start-up;
-- clients wait for them. Payload rules for each remote live with its server
-- handler, which validates every field before doing anything (GDD, Security).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

-- EquipSlot: client -> server (slot: "Primary" | "Secondary", seq: integer);
--            server -> client (seq: integer, equippedSlot: string) as the reply,
--            and unprompted after a respawn resets the loadout.
-- Fire:      client -> server (shotId: integer, origin: Vector3, directions: { Vector3 }, firedAt: number);
--            one direction per pellet (one for bullets, up to 12 for shotguns)
-- Hit:       client -> server (shotId: integer, pellet: integer, part: BasePart, position: Vector3)
-- Reload:    client -> server (action: "start" | "cancel"; the equipped weapon)
-- HitConfirm: server -> client (shotId: integer, zone: string, damage: number, killed: boolean)
-- DamageTaken: server -> the victim only (from: Vector3, amount: number) where a
--            hit came from, for the damage arrow
-- AmmoSync:  server -> client (weaponId: string, magazine: integer, reserve: integer)
-- Resupply:  server -> client (weaponId: string) a kill earned a spare magazine
--            when the server's count disagrees with a shot the client sent.
-- ChooseWeapon: client -> server (slot: "Primary" | "Secondary", weaponId: string);
--            takes effect at the next spawn. The server mirrors the choice in
--            the player attributes LoadoutPrimary / LoadoutSecondary.
-- ChooseAttachments: client -> server (weaponId: string, attachmentIds: { string });
--            takes effect at the next spawn. The server mirrors the choice in
--            the player attribute AttChosen_<weaponId>, and the attachments
--            fitted for the current life in AttActive_<weaponId>.
-- KillFeed:  server -> all clients (killerName: string?, killerTeam: string?,
--            victimName: string, victimTeam: string?, weaponId: string?, headshot: boolean,
--            killEffect: string? (the killer's equipped effect), position: Vector3? (where the victim fell))
-- Killcam:   server -> the victim only (killer: Model, a player's character or a
--            bot); the victim's client replays the kill from its own recording
-- Objective: server -> all clients (kind: "ZoneCaptured" | "ZoneLost" | "FlagTaken" |
--            "FlagDropped" | "FlagReturned" | "FlagCaptured", team: string (who did it;
--            for FlagDropped and a flag that went home by itself, whose flag it is),
--            zone: string? (its letter), who: { number } (user ids it earns XP for))
-- MatchResults: server -> one client (results: table, see MatchService.resultsFor)
-- MapVote:   server -> all clients (choices: { { id, name, time, mode: string } },
--            endsAt: number), and to anyone who joins during the vote;
--            client -> server (choice: integer, 1 to the number of choices)
-- ProfileSync: client -> server (no arguments) asks for a copy;
--            server -> client (profile: table) sends the player's own profile
--            (Profile.toStored without purchase ids) after every change.
-- UnlockWeapon: client -> server (weaponId: string) spends Merits on an early unlock;
--            server -> client (weaponId: string, ok: boolean, message: string?)
-- OpenCrate: client -> server (no arguments);
--            server -> client (result: { item, rarity, duplicate, merits }?, message: string?)
-- EquipCosmetic: client -> server ("Skin", skinId or "", weaponId) or ("Outfit", outfitId)
--            or ("Card" | "Title" | "Sight", id) or ("KillEffect" | "Charm" | "Headgear", id or "");
--            server -> client (ok: boolean, message: string?). The server mirrors
--            the equipped card, title and kill effect in the player attributes
--            Card, Title and KillEffect, for other clients to draw.
-- BuyCosmetic: client -> server (kind: string, id: string) buys a cosmetic that has
--            a Merit price and equips it;
--            server -> client (ok: boolean, message: string?)
-- SaveSettings: client -> server (settings: table, see Shared/Settings); saved
--            in the profile. No reply: the client already applied them.
-- EquipSoldier: client -> server (look: { body, face, skin, hair, facialHair,
--            expression }: option keys, see Shared/Cosmetics/Soldier) wears it
--            and rebuilds the player's preview model in
--            ReplicatedStorage.SoldierPreviews (named by UserId);
--            server -> client (ok: boolean, message: string?)
-- Deploy:    client -> server (no arguments) leaves the lobby and asks to spawn.
--            The server keeps the player attribute InMenu (just joined) or
--            AwaitingDeploy (died, or a new match) until then, and holds an
--            early request until the attribute RespawnAt (server time).
-- Melee:     client -> server (action: "Swing" | "Throw" | "Draw" | "Stow" | "Drop",
--            direction: Vector3? for the first two) with the item carried. What a
--            soldier carries is in the character's attributes (Combat/Melee.ATTRIBUTES).
-- MeleeFx:   server -> all clients (kind: "Swing" | "Hit" | "Wall" | "Throw" | "Shatter" |
--            "Grab", character: Model?, itemId: string, ...) for sights and sounds
-- ShotRelay (unreliable, cosmetic only): server -> other clients
--            (shooter: Player | Model (a bot), origin: Vector3, directions: { Vector3 }, weaponId: string,
--            suppressed: boolean?) -- suppressed shots sound quieter and carry less far
-- Match state (phase, timer, scores, roster) is replicated as attributes on
-- ReplicatedStorage.Match, not through remotes.
export type EventName =
	"EquipSlot"
	| "Fire"
	| "Hit"
	| "Reload"
	| "HitConfirm"
	| "DamageTaken"
	| "AmmoSync"
	| "Resupply"
	| "ChooseWeapon"
	| "ChooseAttachments"
	| "KillFeed"
	| "Killcam"
	| "Objective"
	| "MatchResults"
	| "MapVote"
	| "ProfileSync"
	| "UnlockWeapon"
	| "OpenCrate"
	| "EquipCosmetic"
	| "BuyCosmetic"
	| "SaveSettings"
	| "Deploy"
	| "EquipSoldier"
	| "Melee"
	| "MeleeFx"
export type UnreliableName = "ShotRelay"

local EVENT_NAMES: { EventName } = {
	"EquipSlot",
	"Fire",
	"Hit",
	"Reload",
	"HitConfirm",
	"DamageTaken",
	"AmmoSync",
	"Resupply",
	"ChooseWeapon",
	"ChooseAttachments",
	"KillFeed",
	"Killcam",
	"Objective",
	"MatchResults",
	"MapVote",
	"ProfileSync",
	"UnlockWeapon",
	"OpenCrate",
	"EquipCosmetic",
	"BuyCosmetic",
	"SaveSettings",
	"Deploy",
	"EquipSoldier",
	"Melee",
	"MeleeFx",
}
local UNRELIABLE_NAMES: { UnreliableName } = { "ShotRelay" }
local FOLDER_NAME = "Remotes"
local WAIT_TIMEOUT_SECONDS = 30

function Remotes.createAll()
	assert(RunService:IsServer(), "only the server creates remotes")
	assert(not ReplicatedStorage:FindFirstChild(FOLDER_NAME), "remotes were already created")
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, name in EVENT_NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in UNRELIABLE_NAMES do
		local remote = Instance.new("UnreliableRemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

local function find(name: string): Instance
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, WAIT_TIMEOUT_SECONDS)
	assert(folder, "the Remotes folder never appeared; did the server start?")
	local remote = folder:WaitForChild(name, WAIT_TIMEOUT_SECONDS)
	assert(remote, `remote {name} is missing`)
	return remote
end

function Remotes.event(name: EventName): RemoteEvent
	local remote = find(name)
	assert(remote:IsA("RemoteEvent"), `remote {name} is not a RemoteEvent`)
	return remote
end

-- Unreliable remotes may drop or reorder messages: cosmetic use only.
function Remotes.unreliable(name: UnreliableName): UnreliableRemoteEvent
	local remote = find(name)
	assert(remote:IsA("UnreliableRemoteEvent"), `remote {name} is not an UnreliableRemoteEvent`)
	return remote
end

return Remotes
