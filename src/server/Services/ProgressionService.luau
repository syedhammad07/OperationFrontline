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
-- Profile maths (totals, history, schema) lives in Shared/Progression/Profile.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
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

type Session = {
	profile: Profile.Profile,
	loaded: boolean, -- the stored profile was read and may be written
	savingEnabled: boolean,
	dirty: boolean,
	pending: { Profile.MatchSummary }, -- matches that ended before loading finished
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

local function keyFor(player: Player): string
	return `u_{player.UserId}`
end

local function publishProgress(player: Player, profile: Profile.Profile)
	local level, into, needed = Xp.levelFor(profile.xp)
	player:SetAttribute("Xp", profile.xp)
	player:SetAttribute("Level", level)
	player:SetAttribute("LevelXp", into)
	player:SetAttribute("LevelXpNeeded", needed)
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
		session.profile = Profile.applyMatch(session.profile, summary)
		session.dirty = true
	end
	table.clear(session.pending)
	publishProgress(player, session.profile)
end

local save: (Player, Session, boolean) -> ()

local function loadWithRetries(player: Player, session: Session)
	if not store then
		disableSaving(player, session, storeProblem or "data store unavailable")
		applyPending(player, session)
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
-- run one at a time, so the release is always the last write.
function save(player: Player, session: Session, release: boolean)
	activeSaves += 1 -- counted while queued too, so shutdown waits for it
	while session.saving do
		task.wait(SAVE_QUEUE_POLL_SECONDS)
	end
	if session.released or not session.loaded or not session.savingEnabled or not store then
		activeSaves -= 1
		return
	end
	session.saving = true
	local attempts = if release then RELEASE_ATTEMPTS else SAVE_ATTEMPTS
	for attempt = 1, attempts do
		local outcome, message = writeOnce(player, session, release)
		if outcome == "Saved" then
			session.dirty = false
			session.released = release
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
end

function ProgressionService.profile(player: Player): Profile.Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

-- Adds a finished match and saves (GDD: save at match end).
function ProgressionService.applyMatch(player: Player, summary: Profile.MatchSummary)
	local session = sessions[player]
	if not session then
		return
	end
	if not session.loaded and session.savingEnabled then
		table.insert(session.pending, summary) -- still loading; applied once it has
		return
	end
	session.profile = Profile.applyMatch(session.profile, summary)
	session.dirty = true
	publishProgress(player, session.profile)
	task.spawn(save, player, session, false)
end

local function onPlayerAdded(player: Player)
	local session: Session = {
		profile = Profile.default(),
		loaded = false,
		savingEnabled = true,
		dirty = false,
		pending = {},
		saving = false,
		released = false,
		leaving = false,
	}
	sessions[player] = session
	publishProgress(player, session.profile)
	task.spawn(load, player, session)
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	if session then
		session.leaving = true -- a load still in flight releases when it lands
		sessions[player] = nil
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

function ProgressionService.start()
	openStores()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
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
		for _, session in sessions do
			session.leaving = true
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
