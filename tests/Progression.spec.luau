--!strict
-- Kill credit, XP, levels and the saved profile (GDD, Progression and
-- Saving and recovery). Pure modules; the DataStore wrapper is thin.

local KillCredit = require("../src/shared/Progression/KillCredit")
local Profile = require("../src/shared/Progression/Profile")
local SessionLock = require("../src/shared/Progression/SessionLock")
local Xp = require("../src/shared/Progression/Xp")
local T = require("./lib/TestKit")

T.describe("Kill credit and assists", function()
	T.it("gives an assist to others who did enough damage recently", function()
		local ledger = KillCredit.new()
		ledger = KillCredit.record(ledger, "a", 30, 1)
		ledger = KillCredit.record(ledger, "b", 10, 2)
		ledger = KillCredit.record(ledger, "c", 70, 3)
		local assists = KillCredit.assists(ledger, "c", 4)
		T.equal(#assists, 1)
		T.equal(assists[1], "a")
	end)

	T.it("adds up several hits from the same attacker", function()
		local ledger = KillCredit.new()
		for index = 1, 3 do
			ledger = KillCredit.record(ledger, "b", 8, index)
		end
		T.equal(KillCredit.assists(ledger, "c", 4)[1], "b")
	end)

	T.it("forgets damage older than the assist window", function()
		local ledger = KillCredit.record(KillCredit.new(), "a", 50, 0)
		T.equal(#KillCredit.assists(ledger, "c", 11), 0)
	end)

	T.it("never lists the killer as an assist", function()
		local ledger = KillCredit.record(KillCredit.new(), "a", 50, 0)
		T.equal(#KillCredit.assists(ledger, "a", 1), 0)
	end)

	T.it("never changes the ledger it was given", function()
		local ledger = KillCredit.new()
		KillCredit.record(ledger, "a", 50, 0)
		T.equal(#KillCredit.assists(ledger, "c", 1), 0)
	end)
end)

T.describe("XP (GDD: kill 100, assist 50, headshot +25, win 500, 50 a minute)", function()
	T.it("adds up a match", function()
		local xp = Xp.forMatch({ kills = 10, assists = 4, headshots = 3, won = true, secondsPlayed = 600 })
		T.equal(xp, 1000 + 200 + 75 + 500 + 500)
	end)

	T.it("counts only whole minutes and gives nothing extra for a loss", function()
		local xp = Xp.forMatch({ kills = 0, assists = 0, headshots = 0, won = false, secondsPlayed = 119 })
		T.equal(xp, 50)
	end)

	T.it("each level needs about 5% more XP than the one before", function()
		T.equal(Xp.requiredForLevel(1), 1000)
		T.equal(Xp.requiredForLevel(2), 1050)
		T.near(Xp.requiredForLevel(30) / Xp.requiredForLevel(29), 1.05, 0.001)
	end)

	T.it("turns total XP into a level and progress", function()
		local level, into, needed = Xp.levelFor(0)
		T.equal(level, 1)
		T.equal(into, 0)
		T.equal(needed, 1000)
		level, into, needed = Xp.levelFor(1000 + 1050 + 10)
		T.equal(level, 3)
		T.equal(into, 10)
		T.equal(needed, Xp.requiredForLevel(3))
	end)

	T.it("stops at level 100", function()
		local level, into, needed = Xp.levelFor(1e12)
		T.equal(level, 100)
		T.equal(into, 0)
		T.equal(needed, 0)
	end)
end)

local function summary(result: Profile.Result, index: number): Profile.MatchSummary
	return {
		mode = "TeamDeathmatch",
		map = "ShahiChowk",
		result = result,
		score = 1000,
		kills = 5,
		deaths = 3,
		assists = 2,
		headshots = 1,
		secondsPlayed = 300,
		xp = 900,
		at = 1.8e9 + index,
	}
end

T.describe("Saved profile", function()
	T.it("starts a new player from defaults", function()
		local profile, reason = Profile.fromStored(nil)
		T.equal(reason, nil)
		T.equal((profile :: Profile.Profile).schema, Profile.SCHEMA_VERSION)
		T.equal((profile :: Profile.Profile).xp, 0)
	end)

	T.it("adds a match to totals and keeps the newest 20 in history", function()
		local profile = Profile.default()
		for index = 1, 25 do
			profile = Profile.applyMatch(profile, summary(if index % 2 == 0 then "Win" else "Loss", index))
		end
		T.equal(profile.matches, 25)
		T.equal(profile.kills, 125)
		T.equal(profile.wins, 12)
		T.equal(profile.losses, 13)
		T.equal(profile.xp, 25 * 900)
		T.equal(#profile.history, 20)
		T.equal(profile.history[1].at, 1.8e9 + 25)
	end)

	T.it("loads a stored profile it saved", function()
		local saved = Profile.applyMatch(Profile.default(), summary("Win", 1))
		local loaded, reason = Profile.fromStored(Profile.toStored(saved))
		T.equal(reason, nil)
		T.equal((loaded :: Profile.Profile).wins, 1)
		T.equal(#(loaded :: Profile.Profile).history, 1)
	end)

	T.it("refuses corrupt data instead of replacing it with an empty profile", function()
		local _, wrongType = Profile.fromStored({ schema = 1, xp = "lots" })
		T.equal(wrongType ~= nil, true)
		local _, negative = Profile.fromStored({ schema = 1, xp = -5 })
		T.equal(negative ~= nil, true)
		local _, notTable = Profile.fromStored("hello")
		T.equal(notTable ~= nil, true)
	end)

	T.it("refuses data from a newer schema, so an old server never downgrades it", function()
		local _, reason = Profile.fromStored({ schema = Profile.SCHEMA_VERSION + 1, xp = 10 })
		T.equal(reason ~= nil, true)
	end)

	T.it("fills fields missing from older saves with zero", function()
		local loaded = Profile.fromStored({ schema = 1, xp = 40 }) :: Profile.Profile
		T.equal(loaded.xp, 40)
		T.equal(loaded.kills, 0)
		T.equal(#loaded.history, 0)
	end)
end)

T.describe("Session lock (one server writes a profile at a time)", function()
	local NOW = 1_000_000

	T.it("treats a new player (no record) as free to load", function()
		local status = SessionLock.read(nil, "job-a", NOW)
		T.equal(status, "Missing")
		T.equal(SessionLock.canLoad(status), true)
	end)

	T.it("refuses to load or overwrite a record that is not a table", function()
		for _, raw in { "junk", 42, true } do
			local status = SessionLock.read(raw, "job-a", NOW)
			T.equal(status, "Corrupt")
			T.equal(SessionLock.canLoad(status), false)
			T.equal(SessionLock.canSave(status), false)
		end
	end)

	T.it("loads a released record and one this server already holds", function()
		T.equal(SessionLock.read({ data = {} }, "job-a", NOW), "Free")
		T.equal(
			SessionLock.read({ data = {}, lock = { jobId = "job-a", at = NOW - 5 } }, "job-a", NOW),
			"Mine"
		)
		T.equal(SessionLock.canLoad("Free"), true)
		T.equal(SessionLock.canLoad("Mine"), true)
	end)

	T.it("waits for a fresh lock held by another server", function()
		local status =
			SessionLock.read({ data = {}, lock = { jobId = "job-b", at = NOW - 30 } }, "job-a", NOW)
		T.equal(status, "Elsewhere")
		T.equal(SessionLock.canLoad(status), false)
	end)

	T.it("takes over a lock older than 10 minutes (a crashed server)", function()
		local status = SessionLock.read(
			{ data = {}, lock = { jobId = "job-b", at = NOW - SessionLock.STALE_SECONDS - 1 } },
			"job-a",
			NOW
		)
		T.equal(status, "Stale")
		T.equal(SessionLock.canLoad(status), true)
	end)

	T.it("treats a malformed lock as no lock", function()
		T.equal(SessionLock.read({ data = {}, lock = "x" }, "job-a", NOW), "Free")
		T.equal(SessionLock.read({ data = {}, lock = { jobId = 5, at = NOW } }, "job-a", NOW), "Free")
	end)

	T.it("saves only while this server holds the lock", function()
		T.equal(SessionLock.canSave("Mine"), true)
		for _, status in { "Missing", "Free", "Elsewhere", "Stale", "Corrupt" } do
			T.equal(SessionLock.canSave(status :: any), false)
		end
	end)

	T.it("a save that lands after the release cannot put the lock back", function()
		-- The release wrote lock = nil; a late ordinary save then reads "Free".
		local released = SessionLock.record({ xp = 10 }, "job-a", NOW, true)
		T.equal(released.lock, nil)
		T.equal(SessionLock.canSave(SessionLock.read(released, "job-a", NOW + 1)), false)
	end)

	T.it("writes the data with this server's lock, or none when releasing", function()
		local held = SessionLock.record({ xp = 10 }, "job-a", NOW, false)
		T.equal(held.data.xp, 10)
		T.equal(held.lock and held.lock.jobId, "job-a")
		T.equal(held.lock and held.lock.at, NOW)
	end)
end)

return T.finish()
