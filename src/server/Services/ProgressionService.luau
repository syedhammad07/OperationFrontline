--!strict
-- Saves each player's profile (GDD, Saving and recovery):
--   * session lock (rules in Shared/Progression/SessionLock): the profile
--     records which server holds it, so two servers never write over each
--     other; a lock older than 10 minutes is from a crashed server and is
--     taken over;
--   * saves at match end, every 3 minutes (which also refreshes the lock), on
--     leave and on shutdown; one save at a time per player, and nothing is
--     written after the release;
--   * load retries with backoff, then saving is turned off for that player and
--     the client shows a banner (also the path an unpublished place takes,
--     because data stores need a published place with API access);
--   * corrupt or newer data is never overwritten;
--   * one backup copy per player per day, in a separate store.
-- Profile maths (totals, history, schema) lives in Shared/Progression/Profile;
-- the progression rules (rewards, unlocks, crates, purchases) in Career. Other
-- services change a profile only through update() and grantPurchase(), and
-- every change is sent to the player's client (ProfileSync).
-- In Studio, Workspace attributes grant test progress (docs/M5_DESIGN.md):
-- OF_DevXp, OF_DevMerits, OF_DevCrates, OF_DevSkip (levels, as a bought skip
-- pays them) and OF_DevWeaponKills
-- ("KR7:150"); each is applied to every player and then cleared.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local SessionLock = require(ReplicatedStorage.Shared.Progression.SessionLock)
local Xp = require(ReplicatedStorage.Shared.Progression.Xp)

local ProgressionService = {}

local STORE_NAME = "PlayerProfiles_v1"
local BACKUP_STORE_NAME = "PlayerProfileBackups_v1"
local AUTOSAVE_SECONDS = 180
local LOAD_BACKOFF_SECONDS = { 1, 2, 4, 8, 16 }
local SAVE_ATTEMPTS = 3
local RELEASE_ATTEMPTS = 6 -- the last chance to keep this session's XP
local SAVE_QUEUE_POLL_SECONDS = 0.1
local SHUTDOWN_WAIT_SECONDS = 25
local DEV_ATTRIBUTES = { "OF_DevXp", "OF_DevMerits", "OF_DevCrates", "OF_DevWeaponKills", "OF_DevSkip" }

type LoadedListener = (player: Player, profile: Profile.Profile) -> ()

-- What a player did in the match they are leaving, or nil. Called once.
type LeavingStats = (player: Player) -> Profile.PlayedStats?

type Session = {
	profile: Profile.Profile,
	loaded: boolean, -- the stored profile was read and may be written
	savingEnabled: boolean,
	dirty: boolean,
	pending: { Profile.MatchSummary }, -- matches that ended before loading finished
	unfinished: Profile.PlayedStats?, -- from a match left before its end
	collected: boolean, -- `unfinished` was asked for already
	saving: boolean, -- a save is in flight; the next one waits
	released: boolean, -- the lock was given up; nothing more is written
	leaving: boolean, -- the player left; a load that finishes now releases at once
}

local sessions: { [Player]: Session } = {}
local activeSaves = 0 -- saves in flight, which shutdown waits for
local activeLoads = 0 -- loads in flight; one that lands during shutdown releases at once
local store: DataStore? = nil
local backupStore: DataStore? = nil
local storeProblem: string? = nil
local loadedListeners: { LoadedListener } = {}
local leavingStats: LeavingStats? = nil
local syncRemote: RemoteEvent? = nil
local syncLimiter = RateLimiter.new({ capacity = 3, refillPerSecond = 0.5 })

local function keyFor(player: Player): string
	return `u_{player.UserId}`
end

-- The player's own profile for their client; purchase ids stay on the server.
local function snapshot(profile: Profile.Profile): { [string]: any }
	local stored = Profile.toStored(profile)
	stored.receipts = nil
	return stored
end

local function publishProgress(player: Player, profile: Profile.Profile)
	local level, into, needed = Xp.levelFor(profile.xp)
	player:SetAttribute("Xp", profile.xp)
	player:SetAttribute("Level", level)
	player:SetAttribute("LevelXp", into)
	player:SetAttribute("LevelXpNeeded", needed)
	player:SetAttribute("Merits", profile.merits)
	player:SetAttribute("Crates", profile.crates)
	-- Career totals, for the Stats page and the scoreboard of everyone here.
	player:SetAttribute("CareerKills", profile.kills)
	player:SetAttribute("CareerDeaths", profile.deaths)
	player:SetAttribute("CareerWins", profile.wins)
	player:SetAttribute("CareerMatches", profile.matches)
	if syncRemote and player.Parent == Players then
		syncRemote:FireClient(player, snapshot(profile))
	end
end

local function notifyLoaded(player: Player, profile: Profile.Profile)
	for _, listener in loadedListeners do
		task.spawn(listener, player, profile)
	end
end

-- The client shows a banner while SaveStatus is "Off".
local function disableSaving(player: Player, session: Session, reason: string)
	session.savingEnabled = false
	player:SetAttribute("SaveStatus", "Off")
	player:SetAttribute("SaveMessage", reason)
	warn(`[ProgressionService] saving off for {player.Name}: {reason}`)
end

-- One load attempt. Returns the profile, or nil and whether retrying may help.
local function tryLoad(player: Player): (Profile.Profile?, string?, boolean)
	local dataStore = store :: DataStore
	local loaded: Profile.Profile? = nil
	local problem: string? = nil
	local retry = false
	local ok, message = pcall(function()
		dataStore:UpdateAsync(keyFor(player), function(raw: any)
			-- UpdateAsync may run this more than once; only the last run counts.
			loaded, problem, retry = nil, nil, false
			local status = SessionLock.read(raw, game.JobId, os.time())
			if status == "Elsewhere" then
				problem, retry = "your profile is still open on another server", true
				return nil
			elseif not SessionLock.canLoad(status) then
				problem, retry = "saved data could not be read (not a table)", false
				return nil -- never overwrite data we cannot read
			end
			local profile, reason = Profile.fromStored(SessionLock.data(raw))
			if not profile then
				problem, retry = `saved data could not be read ({reason})`, false
				return nil
			end
			loaded = profile
			return SessionLock.record(Profile.toStored(profile), game.JobId, os.time(), false)
		end)
	end)
	if not ok then
		return nil, `data store error: {message}`, true
	end
	return loaded, problem, retry
end

local function backup(player: Player, profile: Profile.Profile)
	local backups = backupStore
	if not backups then
		return
	end
	local key = `{keyFor(player)}_{os.date("!%Y%m%d")}`
	local ok, message = pcall(function()
		backups:SetAsync(key, Profile.toStored(profile))
	end)
	if not ok then
		warn(`[ProgressionService] daily backup failed for {player.Name}: {message}`)
	end
end

local function applyPending(player: Player, session: Session)
	for _, summary in session.pending do
		session.profile = Career.finishMatch(session.profile, summary)
		session.dirty = true
	end
	table.clear(session.pending)
	local unfinished = session.unfinished
	if unfinished then
		session.profile = Profile.bankStats(session.profile, unfinished)
		session.unfinished = nil
		session.dirty = true
	end
	publishProgress(player, session.profile)
end

-- Keeps the kills and deaths of a match the player is leaving, before the last
-- save. A profile still loading takes them when it lands (applyPending).
local function collectUnfinished(player: Player, session: Session)
	if session.collected then
		return
	end
	session.collected = true
	local ask = leavingStats
	if not ask then
		return
	end
	local ok, result = pcall(ask, player)
	if not ok then
		warn(`[ProgressionService] could not read what {player.Name} did this match: {result}`)
		return
	end
	session.unfinished = result
	if session.loaded then
		applyPending(player, session)
	end
end

local save: (Player, Session, boolean) -> boolean

local function loadWithRetries(player: Player, session: Session)
	if not store then
		disableSaving(player, session, storeProblem or "data store unavailable")
		applyPending(player, session)
		notifyLoaded(player, session.profile)
		return
	end
	local lastProblem = "unknown error"
	for attempt = 1, #LOAD_BACKOFF_SECONDS + 1 do
		if attempt > 1 then
			task.wait(LOAD_BACKOFF_SECONDS[attempt - 1])
		end
		local profile, problem, retry = tryLoad(player)
		if profile then
			session.profile = profile
			session.loaded = true
			if session.leaving or player.Parent ~= Players then
				-- Left while loading: keep any finished match, then release the lock.
				applyPending(player, session)
				save(player, session, true)
				return
			end
			player:SetAttribute("SaveStatus", "On")
			applyPending(player, session)
			notifyLoaded(player, session.profile)
			task.spawn(backup, player, profile)
			return
		end
		lastProblem = problem or lastProblem
		if not retry or session.leaving then
			break -- a player who left gets no more attempts
		end
	end
	disableSaving(player, session, lastProblem)
	applyPending(player, session)
	notifyLoaded(player, session.profile)
end

local function load(player: Player, session: Session)
	activeLoads += 1
	local ok, problem = pcall(loadWithRetries, player, session)
	activeLoads -= 1
	if not ok then
		warn(`[ProgressionService] loading {player.Name} failed: {problem}`)
	end
end

-- One write. Returns "Saved", "Lost" (another server holds the profile, or the
-- record is unreadable) or "Failed" (a data store error; worth retrying).
local function writeOnce(
	player: Player,
	session: Session,
	release: boolean
): ("Saved" | "Lost" | "Failed", string?)
	local dataStore = store :: DataStore
	local lostReason: string? = nil
	local ok, message = pcall(function()
		dataStore:UpdateAsync(keyFor(player), function(raw: any)
			lostReason = nil -- UpdateAsync may run this more than once
			local status = SessionLock.read(raw, game.JobId, os.time())
			if not SessionLock.canSave(status) then
				lostReason = if status == "Corrupt"
					then "saved data could not be read (not a table)"
					else "another server took over your profile"
				return nil
			end
			return SessionLock.record(Profile.toStored(session.profile), game.JobId, os.time(), release)
		end)
	end)
	if not ok then
		return "Failed", tostring(message)
	end
	return if lostReason then "Lost" else "Saved", lostReason
end

-- Writes the profile if this server still holds the lock. Saves for one player
-- run one at a time, so the release is always the last write. Returns whether
-- this profile is now in the data store.
function save(player: Player, session: Session, release: boolean): boolean
	activeSaves += 1 -- counted while queued too, so shutdown waits for it
	while session.saving do
		task.wait(SAVE_QUEUE_POLL_SECONDS)
	end
	if session.released or not session.loaded or not session.savingEnabled or not store then
		activeSaves -= 1
		return false
	end
	session.saving = true
	local saved = false
	local attempts = if release then RELEASE_ATTEMPTS else SAVE_ATTEMPTS
	for attempt = 1, attempts do
		local outcome, message = writeOnce(player, session, release)
		if outcome == "Saved" then
			session.dirty = false
			session.released = release
			saved = true
			break
		elseif outcome == "Lost" then
			disableSaving(player, session, message or "another server took over your profile")
			break
		end
		warn(`[ProgressionService] save attempt {attempt} for {player.Name} failed: {message}`)
		if attempt == attempts then
			warn(`[ProgressionService] gave up saving {player.Name}; unsaved progress is lost`)
		else
			task.wait(attempt)
		end
	end
	session.saving = false
	activeSaves -= 1
	return saved
end

function ProgressionService.profile(player: Player): Profile.Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

-- Adds a finished match with everything it earns, and saves (GDD: save at
-- match end). Returns what was earned, or nil while the profile is loading.
function ProgressionService.applyMatch(player: Player, summary: Profile.MatchSummary): Career.Grants?
	local session = sessions[player]
	if not session then
		return nil
	end
	if not session.loaded and session.savingEnabled then
		table.insert(session.pending, summary) -- still loading; applied once it has
		return nil
	end
	local updated, grants = Career.finishMatch(session.profile, summary)
	session.profile = updated
	session.dirty = true
	publishProgress(player, session.profile)
	task.spawn(save, player, session, false)
	return grants
end

-- Whether this player's profile may be changed now: loaded, or known to be
-- unsaveable (an unpublished place), and not yet released.
local function editable(session: Session?): boolean
	return session ~= nil and not session.released and (session.loaded or not session.savingEnabled)
end

-- Applies a change from Career. `change` returns the new profile, or nil and
-- a reason to refuse. The change is saved with the next save.
function ProgressionService.update(
	player: Player,
	change: (Profile.Profile) -> (Profile.Profile?, string?)
): (boolean, string?)
	local session = sessions[player]
	if not editable(session) then
		return false, "your profile is still loading"
	end
	local live = session :: Session
	local updated, reason = change(live.profile)
	if not updated then
		return false, reason
	end
	live.profile = updated
	live.dirty = true
	publishProgress(player, updated)
	return true, nil
end

-- Grants a Robux purchase; `grant` must give nothing for a receipt it has
-- already seen (Career.grantPurchase, Career.grantSkip). Roblox retries a receipt until it
-- hears PurchaseGranted, so that answer is given only once the grant is saved;
-- the purchase id stored with it stops a retry from granting twice.
function ProgressionService.grantPurchase(
	player: Player,
	grant: (Profile.Profile) -> Profile.Profile
): Enum.ProductPurchaseDecision
	local session = sessions[player]
	if not session or not session.loaded or not session.savingEnabled or session.released then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local updated = grant(session.profile)
	if updated ~= session.profile then
		session.profile = updated
		session.dirty = true
		publishProgress(player, updated)
	end
	if save(player, session, false) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Who to ask for the stats of a match a player is leaving (MatchService).
function ProgressionService.setLeavingStats(ask: LeavingStats)
	leavingStats = ask
end

-- Called once per player when their profile has loaded (or saving was turned
-- off and the default profile is in use).
function ProgressionService.onLoaded(listener: LoadedListener)
	table.insert(loadedListeners, listener)
end

local function onPlayerAdded(player: Player)
	local session: Session = {
		profile = Profile.default(),
		loaded = false,
		savingEnabled = true,
		dirty = false,
		pending = {},
		unfinished = nil,
		collected = false,
		saving = false,
		released = false,
		leaving = false,
	}
	sessions[player] = session
	publishProgress(player, session.profile)
	task.spawn(load, player, session)
end

local function onPlayerRemoving(player: Player)
	RateLimiter.forget(syncLimiter, tostring(player.UserId))
	local session = sessions[player]
	if session then
		session.leaving = true -- a load still in flight releases when it lands
		sessions[player] = nil
		collectUnfinished(player, session)
		save(player, session, true)
	end
end

local function openStores()
	if game.PlaceId == 0 then
		storeProblem = "this place is not published, so progress cannot be saved"
		return
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if not ok then
		storeProblem = `data store unavailable: {result}`
		return
	end
	store = result
	local backupOk, backupResult = pcall(function()
		return DataStoreService:GetDataStore(BACKUP_STORE_NAME)
	end)
	backupStore = if backupOk then backupResult else nil
end

-- Studio only: grants from the OF_Dev* Workspace attributes.
local function applyDevGrant(name: string)
	local value = Workspace:GetAttribute(name)
	if value == nil then
		return
	end
	Workspace:SetAttribute(name, nil)
	local xp = if name == "OF_DevXp" and typeof(value) == "number" then value else 0
	local merits = if name == "OF_DevMerits" and typeof(value) == "number" then value else 0
	local crates = if name == "OF_DevCrates" and typeof(value) == "number" then math.floor(value) else 0
	local skip = if name == "OF_DevSkip" and typeof(value) == "number" then math.floor(value) else 0
	local weaponId, kills = nil, nil
	if name == "OF_DevWeaponKills" and typeof(value) == "string" then
		local id, count = string.match(value, "^([%w_]+):(%d+)$")
		weaponId, kills = id, tonumber(count)
	end
	for player in sessions do
		ProgressionService.update(player, function(profile)
			if skip > 0 then
				local skipped = Career.grantSkip(profile, `dev_{os.time()}`, skip)
				return skipped, nil
			end
			local updated = Career.devGrant(profile, xp, merits, weaponId, kills)
			return Profile.edit(updated, function(u)
				u.crates += math.max(0, crates)
			end), nil
		end)
	end
	print(`[ProgressionService] dev grant {name} = {tostring(value)}`)
end

local function startDevGrants()
	if not RunService:IsStudio() then
		return
	end
	for _, name in DEV_ATTRIBUTES do
		Workspace:GetAttributeChangedSignal(name):Connect(function()
			applyDevGrant(name)
		end)
		applyDevGrant(name)
	end
end

function ProgressionService.start()
	openStores()
	local remote = Remotes.event("ProfileSync")
	syncRemote = remote
	remote.OnServerEvent:Connect(function(player: Player)
		local session = sessions[player]
		if
			session
			and RateLimiter.tryConsume(syncLimiter, tostring(player.UserId), Workspace:GetServerTimeNow())
		then
			remote:FireClient(player, snapshot(session.profile))
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	startDevGrants()
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			-- Every loaded profile, dirty or not, so the lock stays fresh.
			for player, session in sessions do
				task.spawn(save, player, session, false)
			end
		end
	end)
	game:BindToClose(function()
		-- Mark everyone as leaving first, so a load that lands now releases.
		for player, session in sessions do
			session.leaving = true
			collectUnfinished(player, session)
		end
		local remaining = 0
		for player, session in sessions do
			remaining += 1
			task.spawn(function()
				save(player, session, true)
				remaining -= 1
			end)
		end
		local deadline = Workspace:GetServerTimeNow() + SHUTDOWN_WAIT_SECONDS
		while
			(remaining > 0 or activeSaves > 0 or activeLoads > 0)
			and Workspace:GetServerTimeNow() < deadline
		do
			task.wait(0.2)
		end
	end)
end

return ProgressionService
