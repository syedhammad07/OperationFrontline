--!strict
-- The session-lock rules for saved profiles (GDD, Saving and recovery), kept
-- pure so they are unit-tested. ProgressionService calls these inside its
-- DataStore UpdateAsync callbacks:
--   * read() classifies the stored record for this server;
--   * a profile loads when the record is new, released, ours, or locked by a
--     server that stopped refreshing it 10 minutes ago (a crash);
--   * a save writes only while the record still carries this server's lock,
--     so a save that lands after the release, or after another server took
--     over, writes nothing;
--   * a record that is not a table is never loaded or overwritten.

local SessionLock = {}

SessionLock.STALE_SECONDS = 600

export type Status = "Missing" | "Corrupt" | "Free" | "Mine" | "Elsewhere" | "Stale"
export type Lock = { jobId: string, at: number }
export type Record = { data: any, lock: Lock? }

local function validLock(lock: unknown): Lock?
	if typeof(lock) ~= "table" then
		return nil
	end
	local candidate = lock :: { [string]: unknown }
	if typeof(candidate.jobId) ~= "string" or typeof(candidate.at) ~= "number" then
		return nil
	end
	return lock :: Lock
end

-- Classifies a stored record for the server `jobId` at Unix time `now`.
function SessionLock.read(raw: unknown, jobId: string, now: number): Status
	if raw == nil then
		return "Missing"
	end
	if typeof(raw) ~= "table" then
		return "Corrupt"
	end
	local lock = validLock((raw :: { [string]: unknown }).lock)
	if not lock then
		return "Free"
	end
	if lock.jobId == jobId then
		return "Mine"
	end
	return if now - lock.at < SessionLock.STALE_SECONDS then "Elsewhere" else "Stale"
end

-- The stored data of a record already classified as loadable.
function SessionLock.data(raw: unknown): any
	return if typeof(raw) == "table" then (raw :: { [string]: any }).data else nil
end

function SessionLock.canLoad(status: Status): boolean
	return status == "Missing" or status == "Free" or status == "Mine" or status == "Stale"
end

function SessionLock.canSave(status: Status): boolean
	return status == "Mine"
end

-- The record to write: the data with this server's lock, or no lock when
-- releasing the profile.
function SessionLock.record(data: any, jobId: string, now: number, release: boolean): Record
	return {
		data = data,
		lock = if release then nil else { jobId = jobId, at = now },
	}
end

return SessionLock
