--!strict
-- Runs matches (GDD, Game modes > Shared match system): the MatchState phase
-- clock, the scoreboard roster, kill scoring, results and XP, and the map
-- vote. Clients read everything from attributes on ReplicatedStorage.Match:
--   Match:  Mode, Map, Phase, PhaseEndsAt, MatchNumber, ScoreLimit, Winner,
--           EndReason, Score_<team>, Vote1..Vote3 (live vote counts)
--   Match.Roster.<id>: Name, Team, IsBot, UserId, Score, Kills, Deaths,
--           Assists, Headshots, Ping (ms)
-- Kills, results and the vote choices go out through remotes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MatchState = require(ReplicatedStorage.Shared.Match.MatchState)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Results = require(ReplicatedStorage.Shared.Match.Results)
local TeamDeathmatch = require(ReplicatedStorage.Shared.Match.Modes.TeamDeathmatch)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)

local BotService = require(script.Parent.BotService)
local DamageService = require(script.Parent.DamageService)
local MapService = require(script.Parent.Parent.Maps.MapService)
local TimeOfDay = require(script.Parent.Parent.Maps.TimeOfDay)
local ProgressionService = require(script.Parent.ProgressionService)
local ShotTally = require(script.Parent.ShotTally)
local SpawnService = require(script.Parent.SpawnService)
local TargetRegistry = require(script.Parent.TargetRegistry)
local TeamService = require(script.Parent.TeamService)

local MatchService = {}

type Stats = {
	name: string,
	team: string?,
	isBot: boolean,
	player: Player?,
	kills: number,
	deaths: number,
	assists: number,
	headshots: number,
	playingSince: number?, -- server time this participant joined the live match
	row: Folder,
}

local TICK_SECONDS = 0.25
local ROSTER_SECONDS = 1
local PING_SECONDS = 2

local mode: MatchState.Mode = TeamDeathmatch
local timing = MatchState.DEFAULT_TIMING
local state = MatchState.new()
local stats: { [string]: Stats } = {}
local matchFolder: Folder
local rosterFolder: Folder
type VoteChoice = { read id: string, read time: TimeOfDay.Time }
local voteChoices: { VoteChoice } = {}
-- Chance a vote choice shows its map at the time it was made for; the rest
-- are spread over the other three times.
local NATIVE_TIME_CHANCE = 0.4
local votes: { [Player]: number } = {}
local remotes: { killFeed: RemoteEvent?, results: RemoteEvent?, mapVote: RemoteEvent? } = {}
local voteLimiter = RateLimiter.new({ capacity = 3, refillPerSecond = 1 })

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Roster -------------------------------------------------------------------

local function writeRow(entry: Stats)
	local row = entry.row
	row:SetAttribute("Name", entry.name)
	row:SetAttribute("Team", entry.team)
	row:SetAttribute("IsBot", entry.isBot)
	row:SetAttribute("Kills", entry.kills)
	row:SetAttribute("Deaths", entry.deaths)
	row:SetAttribute("Assists", entry.assists)
	row:SetAttribute("Headshots", entry.headshots)
	row:SetAttribute("Score", Results.score(entry.kills, entry.assists, entry.headshots))
end

local function addRow(id: string, name: string, team: string?, player: Player?): Stats
	local row = Instance.new("Folder")
	row.Name = id
	if player then
		row:SetAttribute("UserId", player.UserId)
	end
	local entry: Stats = {
		name = name,
		team = team,
		isBot = player == nil,
		player = player,
		kills = 0,
		deaths = 0,
		assists = 0,
		headshots = 0,
		playingSince = if state.phase == "Live" then now() else nil,
		row = row,
	}
	writeRow(entry)
	row.Parent = rosterFolder
	stats[id] = entry
	return entry
end

local function resetStats()
	ShotTally.resetAll()
	local t = now()
	for _, entry in stats do
		entry.kills, entry.deaths, entry.assists, entry.headshots = 0, 0, 0, 0
		entry.playingSince = t
		writeRow(entry)
	end
end

-- Keeps one row per player and bot; called every second.
local function syncRoster()
	local present: { [string]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local id = TargetRegistry.playerId(player)
		local team = if player.Team then player.Team.Name else nil
		present[id] = true
		local entry = stats[id] or addRow(id, player.DisplayName, team, player)
		if entry.team ~= team then
			entry.team = team
			writeRow(entry)
		end
	end
	for _, bot in BotService.list() do
		present[bot.id] = true
		if not stats[bot.id] then
			addRow(bot.id, bot.name, bot.team, nil)
		end
	end
	for id, entry in stats do
		if not present[id] then
			entry.row:Destroy()
			stats[id] = nil
		end
	end
end

-- Match attributes -----------------------------------------------------------

local function publishState()
	matchFolder:SetAttribute("Phase", state.phase)
	matchFolder:SetAttribute("PhaseEndsAt", state.phaseEndsAt)
	matchFolder:SetAttribute("MatchNumber", state.matchNumber)
	matchFolder:SetAttribute("Winner", state.winner)
	matchFolder:SetAttribute("EndReason", state.endReason)
	for _, team in mode.teams do
		matchFolder:SetAttribute(`Score_{team}`, state.scores[team] or 0)
	end
	local map = MapService.current()
	matchFolder:SetAttribute("Map", if map then MapService.displayName(map) else nil)
	matchFolder:SetAttribute("TimeOfDay", MapService.currentTime())
end

-- Results ------------------------------------------------------------------

local function sideOf(id: string, entry: Stats): string?
	return if #mode.teams > 0 then entry.team else id
end

local function rowsForResults(): { Results.Row }
	local rows: { Results.Row } = {}
	for _, entry in stats do
		table.insert(rows, {
			name = entry.name,
			team = entry.team,
			score = Results.score(entry.kills, entry.assists, entry.headshots),
			kills = entry.kills,
			deaths = entry.deaths,
		})
	end
	return rows
end

local function finishMatch()
	local t = now()
	local top = Results.topThree(rowsForResults())
	local mapId = MapService.current() or "Unknown"
	for id, entry in stats do
		local player = entry.player
		if player then
			local outcome = Results.outcome(sideOf(id, entry), state.winner)
			local seconds = if entry.playingSince then t - entry.playingSince else 0
			local xp = Results.xpBreakdown({
				kills = entry.kills,
				assists = entry.assists,
				headshots = entry.headshots,
				won = outcome == "Win",
				secondsPlayed = seconds,
			})
			local tally = ShotTally.take(player)
			local rewards = ProgressionService.applyMatch(player, {
				shotsFired = tally.shotsFired,
				shotsHit = tally.shotsHit,
				weapons = tally.weapons :: any, -- ShotTally.WeaponTally has Profile.WeaponStats' fields
				mode = mode.id,
				map = mapId,
				result = outcome,
				score = Results.score(entry.kills, entry.assists, entry.headshots),
				kills = entry.kills,
				deaths = entry.deaths,
				assists = entry.assists,
				headshots = entry.headshots,
				secondsPlayed = math.floor(seconds),
				xp = xp.total,
				at = os.time(),
			})
			local resultsRemote = remotes.results
			if resultsRemote then
				resultsRemote:FireClient(player, {
					outcome = outcome,
					winner = state.winner,
					endReason = state.endReason,
					scores = state.scores,
					top = top,
					xp = xp,
					rewards = rewards, -- nil while the profile is still loading
					map = MapService.displayName(mapId),
				})
			end
		end
	end
end

-- Map vote -----------------------------------------------------------------

local function openVote()
	local ids = MapService.ids()
	local shuffled = table.clone(ids)
	for index = #shuffled, 2, -1 do
		local other = math.random(index)
		shuffled[index], shuffled[other] = shuffled[other], shuffled[index]
	end
	voteChoices = {}
	for index = 1, math.min(Validate.MAX_VOTE_CHOICES, #shuffled) do
		local id = shuffled[index]
		local native = MapService.nativeTime(id)
		local time = native
		if math.random() >= NATIVE_TIME_CHANCE then
			local others = {}
			for _, other in TimeOfDay.TIMES do
				if other ~= native then
					table.insert(others, other)
				end
			end
			time = others[math.random(#others)]
		end
		table.insert(voteChoices, { id = id, time = time })
	end
	table.clear(votes)
	local payload = {}
	for index, choice in voteChoices do
		table.insert(payload, {
			id = choice.id,
			time = choice.time,
			name = `{MapService.displayName(choice.id)} · {TimeOfDay.NAMES[choice.time]}`,
		})
		matchFolder:SetAttribute(`Vote{index}`, 0)
	end
	local voteRemote = remotes.mapVote
	if voteRemote then
		voteRemote:FireAllClients(payload, state.phaseEndsAt)
	end
end

local function countVotes(): { number }
	local counts = table.create(#voteChoices, 0)
	for _, choice in votes do
		counts[choice] += 1
	end
	return counts
end

local function onVote(player: Player, rawChoice: unknown)
	if not RateLimiter.tryConsume(voteLimiter, tostring(player.UserId), now()) then
		return
	end
	local choice = Validate.vote(rawChoice)
	if state.phase ~= "Vote" or not choice or choice > #voteChoices or votes[player] == choice then
		return
	end
	votes[player] = choice
	for index, count in countVotes() do
		matchFolder:SetAttribute(`Vote{index}`, count)
	end
end

-- Most votes wins; ties and no votes are settled at random.
local function closeVote()
	if #voteChoices == 0 then
		return
	end
	local counts = countVotes()
	local best = math.max(table.unpack(counts))
	local leaders: { VoteChoice } = {}
	for index, count in counts do
		if count == best then
			table.insert(leaders, voteChoices[index])
		end
	end
	local winner = leaders[math.random(#leaders)]
	for index = 1, Validate.MAX_VOTE_CHOICES do
		matchFolder:SetAttribute(`Vote{index}`, nil)
	end
	voteChoices = {}
	if winner.id ~= MapService.current() then
		MapService.load(winner.id, winner.time)
	elseif winner.time ~= MapService.currentTime() then
		MapService.relight(winner.time) -- same map, new time: no rebuild
	end
end

-- Phases -------------------------------------------------------------------

local function enterPhase(previous: MatchState.Phase, phase: MatchState.Phase)
	if phase == "WarmUp" then
		if previous == "Vote" then
			closeVote()
			TeamService.configure(mode.teams) -- rebalance for the new match
		end
		DamageService.setEnabled(true)
		resetStats()
		SpawnService.spawnAll()
		BotService.respawnAll()
	elseif phase == "Live" then
		resetStats()
		SpawnService.spawnAll()
		BotService.respawnAll()
	elseif phase == "Results" then
		DamageService.setEnabled(false)
		BotService.setActive(false)
		finishMatch()
	elseif phase == "Vote" then
		openVote()
	elseif phase == "Waiting" then
		DamageService.setEnabled(true)
	end
	if phase == "WarmUp" or phase == "Live" then
		BotService.setActive(true)
	end
end

-- An error handler for xpcall that logs where it happened, with a traceback.
local function reportError(where: string): (any) -> ()
	return function(problem: any)
		warn(`[MatchService] {where} failed: {debug.traceback(tostring(problem), 2)}`)
	end
end

-- The phase still advances if a phase's setup throws (retrying it could award
-- XP twice), but the error is logged with a traceback and the clock keeps going.
local function setState(newState: MatchState.State)
	local previous = state.phase
	state = newState
	if newState.phase ~= previous then
		xpcall(enterPhase, reportError(`entering {newState.phase}`), previous, newState.phase)
	end
	publishState()
end

local function onKill(event: DamageService.KillEvent)
	local feed = remotes.killFeed
	if feed then
		-- The killer's equipped kill effect (M6), drawn where the victim fell.
		local killerEntry = if event.killerId then stats[event.killerId] else nil
		local killerPlayer = if killerEntry then killerEntry.player else nil
		local effect = if killerPlayer and event.killerId ~= event.victimId
			then killerPlayer:GetAttribute("KillEffect")
			else nil
		-- Names are display names; clients find players by user id (M6).
		local victimEntry = stats[event.victimId]
		local victimPlayer = if victimEntry then victimEntry.player else nil
		feed:FireAllClients(
			event.killerName,
			event.killerTeam,
			event.victimName,
			event.victimTeam,
			event.weaponId,
			event.headshot,
			if typeof(effect) == "string" then effect else nil,
			event.position,
			if killerPlayer then killerPlayer.UserId else nil,
			if victimPlayer then victimPlayer.UserId else nil
		)
	end
	if state.phase ~= "Live" then
		return
	end
	local victim = stats[event.victimId]
	if victim then
		victim.deaths += 1
		writeRow(victim)
	end
	local killerId = event.killerId
	local killer = if killerId then stats[killerId] else nil
	if killer and killerId ~= event.victimId then
		killer.kills += 1
		if event.headshot then
			killer.headshots += 1
		end
		writeRow(killer)
		if killer.player and event.weaponId then
			ShotTally.kill(killer.player, event.weaponId, event.headshot)
		end
	end
	for _, assistId in event.assists do
		local helper = stats[assistId]
		if helper then
			helper.assists += 1
			writeRow(helper)
		end
	end
	setState(MatchState.recordKill(state, mode, timing, event, now()))
end

local function teamCounts(): { [string]: number }
	return TeamService.counts()
end

local lastRoster, lastPing = 0, 0

local function tick()
	local t = now()
	setState(MatchState.update(state, mode, timing, now(), #Players:GetPlayers()))
	if t - lastRoster >= ROSTER_SECONDS then
		lastRoster = t
		local active = state.phase == "WarmUp" or state.phase == "Live"
		BotService.sync(mode.teams, mode.teamSize, if active then teamCounts() else {})
		syncRoster()
	end
	if t - lastPing >= PING_SECONDS then
		lastPing = t
		for _, player in Players:GetPlayers() do
			local entry = stats[TargetRegistry.playerId(player)]
			if entry then
				entry.row:SetAttribute("Ping", math.round(player:GetNetworkPing() * 1000))
			end
		end
	end
end

-- One error must not stop matches for good: each tick is protected.
local function loop()
	while true do
		task.wait(TICK_SECONDS)
		xpcall(tick, reportError("tick"))
	end
end

local function createFolders()
	matchFolder = Instance.new("Folder")
	matchFolder.Name = "Match"
	matchFolder:SetAttribute("Mode", mode.displayName)
	matchFolder:SetAttribute("ScoreLimit", mode.scoreLimit)
	matchFolder:SetAttribute("Teams", table.concat(mode.teams, ","))
	rosterFolder = Instance.new("Folder")
	rosterFolder.Name = "Roster"
	rosterFolder.Parent = matchFolder
	matchFolder.Parent = ReplicatedStorage
end

function MatchService.start()
	createFolders()
	remotes.killFeed = Remotes.event("KillFeed")
	remotes.results = Remotes.event("MatchResults")
	remotes.mapVote = Remotes.event("MapVote")
	Remotes.event("MapVote").OnServerEvent:Connect(onVote)
	TeamService.configure(mode.teams)
	SpawnService.setRespawnDelay(mode.respawnSeconds)
	BotService.setRespawnDelay(mode.respawnSeconds)
	local first = MapService.ids()[1]
	if not MapService.load(first) then
		warn(`[MatchService] the first map ({first}) failed to build`)
	end
	DamageService.onKill(onKill)
	Players.PlayerRemoving:Connect(function(player)
		votes[player] = nil
		RateLimiter.forget(voteLimiter, tostring(player.UserId))
	end)
	publishState()
	task.spawn(loop)
end

return MatchService
