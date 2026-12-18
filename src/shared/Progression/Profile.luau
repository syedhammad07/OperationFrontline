--!strict
-- A player's saved profile (GDD, Saving and recovery): totals, XP and the
-- last 20 matches. Versioned: every profile carries a schema number and is
-- upgraded step by step on load. Corrupt or newer data is refused rather than
-- replaced, so a load problem can never overwrite real progress with an empty
-- profile. Pure; the DataStore calls live in the server's ProgressionService.

local Profile = {}

Profile.SCHEMA_VERSION = 1
local HISTORY_LIMIT = 20 -- GDD: match history keeps the last 20 matches

export type Result = "Win" | "Loss" | "Draw"

export type HistoryEntry = {
	read mode: string,
	read map: string,
	read result: Result,
	read score: number,
	read kills: number,
	read deaths: number,
	read at: number, -- Unix seconds
}

export type Profile = {
	read schema: number,
	read xp: number,
	read kills: number,
	read deaths: number,
	read assists: number,
	read headshots: number,
	read wins: number,
	read losses: number,
	read draws: number,
	read matches: number,
	read secondsPlayed: number,
	read history: { HistoryEntry },
}

export type MatchSummary = {
	read mode: string,
	read map: string,
	read result: Result,
	read score: number,
	read kills: number,
	read deaths: number,
	read assists: number,
	read headshots: number,
	read secondsPlayed: number,
	read xp: number,
	read at: number,
}

local COUNTERS = table.freeze({
	"xp",
	"kills",
	"deaths",
	"assists",
	"headshots",
	"wins",
	"losses",
	"draws",
	"matches",
	"secondsPlayed",
})

local RESULTS: { [string]: boolean } = { Win = true, Loss = true, Draw = true }
local MAX_COUNTER = 2 ^ 53

local function freezeProfile(profile: { [string]: any }): Profile
	table.freeze(profile.history)
	return table.freeze(profile) :: any
end

function Profile.default(): Profile
	local profile: { [string]: any } = { schema = Profile.SCHEMA_VERSION, history = {} }
	for _, field in COUNTERS do
		profile[field] = 0
	end
	return freezeProfile(profile)
end

local function isCount(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value <= MAX_COUNTER
end

local function readHistory(raw: unknown): ({ HistoryEntry }?, string?)
	if raw == nil then
		return {}, nil
	end
	if typeof(raw) ~= "table" then
		return nil, "history is not a list"
	end
	local entries: { HistoryEntry } = {}
	for index, item in raw :: { any } do
		if typeof(item) ~= "table" or typeof(item.mode) ~= "string" or typeof(item.map) ~= "string" then
			return nil, `history entry {index} is malformed`
		end
		if not RESULTS[item.result] or not isCount(item.score) or not isCount(item.kills) then
			return nil, `history entry {index} has bad values`
		end
		if not isCount(item.deaths) or not isCount(item.at) then
			return nil, `history entry {index} has bad values`
		end
		table.insert(entries, table.freeze(table.clone(item)) :: any)
		if #entries >= HISTORY_LIMIT then
			break
		end
	end
	return entries, nil
end

-- Reads what the data store returned. nil means a new player. Returns nil and
-- a reason when the data must not be used (and must not be overwritten).
function Profile.fromStored(raw: unknown): (Profile?, string?)
	if raw == nil then
		return Profile.default(), nil
	end
	if typeof(raw) ~= "table" then
		return nil, "stored profile is not a table"
	end
	local data = raw :: { [string]: any }
	local schema = data.schema
	if typeof(schema) ~= "number" or schema < 1 or math.floor(schema) ~= schema then
		return nil, "stored profile has no valid schema"
	end
	if schema > Profile.SCHEMA_VERSION then
		return nil, `stored profile is schema {schema}, newer than this server's {Profile.SCHEMA_VERSION}`
	end
	-- Upgrades from older schemas go here, one step per version.
	local profile: { [string]: any } = { schema = Profile.SCHEMA_VERSION }
	for _, field in COUNTERS do
		local value = data[field]
		if value == nil then
			profile[field] = 0
		elseif isCount(value) then
			profile[field] = value
		else
			return nil, `stored field {field} is invalid`
		end
	end
	local history, reason = readHistory(data.history)
	if not history then
		return nil, reason
	end
	profile.history = history
	return freezeProfile(profile), nil
end

-- A plain copy for the data store.
function Profile.toStored(profile: Profile): { [string]: any }
	local copy = table.clone(profile) :: { [string]: any }
	local history = {}
	for index, entry in profile.history do
		history[index] = table.clone(entry)
	end
	copy.history = history
	return copy
end

function Profile.applyMatch(profile: Profile, summary: MatchSummary): Profile
	local updated = table.clone(profile) :: { [string]: any }
	updated.xp += summary.xp
	updated.kills += summary.kills
	updated.deaths += summary.deaths
	updated.assists += summary.assists
	updated.headshots += summary.headshots
	updated.matches += 1
	updated.secondsPlayed += summary.secondsPlayed
	if summary.result == "Win" then
		updated.wins += 1
	elseif summary.result == "Loss" then
		updated.losses += 1
	else
		updated.draws += 1
	end
	local history: { HistoryEntry } = {
		table.freeze({
			mode = summary.mode,
			map = summary.map,
			result = summary.result,
			score = summary.score,
			kills = summary.kills,
			deaths = summary.deaths,
			at = summary.at,
		}),
	}
	for _, entry in profile.history do
		if #history >= HISTORY_LIMIT then
			break
		end
		table.insert(history, entry)
	end
	updated.history = history
	return freezeProfile(updated)
end

return Profile
