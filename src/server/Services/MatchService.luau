--!strict
-- Runs matches (GDD, Game modes > Shared match system): the MatchState phase
-- clock, the scoreboard roster, kill scoring, results and XP, and the map
-- vote. Clients read everything from attributes on ReplicatedStorage.Match:
--   Match:  Mode, Goal (what wins it), Objective ("Zones", "Flags" or none), Teams, Map, Phase, PhaseEndsAt, MatchNumber, ScoreLimit,
--           Winner, WinnerName, EndReason, Score_<team>, Vote1..Vote3 (live
--           vote counts). Teams is empty in Free For All, where the roster's
--           Kills are the scores.
--   Match.Roster.<id>: Name, Team, IsBot, UserId, Score, Kills, Deaths,
--           Assists, Headshots, Ping (ms)
-- Kills, results and the vote choices go out through remotes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BotSkill = require(ReplicatedStorage.Shared.Match.BotSkill)
local MatchState = require(ReplicatedStorage.Shared.Match.MatchState)
local ModeList = require(ReplicatedStorage.Shared.Match.ModeList)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Results = require(ReplicatedStorage.Shared.Match.Results)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)

local AnalyticsReporter = require(script.Parent.AnalyticsReporter)
local BotService = require(script.Parent.BotService)
local DamageService = require(script.Parent.DamageService)
local MapService = require(script.Parent.Parent.Maps.MapService)
local MovementService = require(script.Parent.MovementService)
local TimeOfDay = require(script.Parent.Parent.Maps.TimeOfDay)
local ObjectiveService = require(script.Parent.ObjectiveService)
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
	objectives: number, -- XP earned with zones and flags
	playingSince: number?, -- server time this participant joined the live match
	activeSeconds: number, -- of the live match, actually playing
	row: Folder,
}

local TICK_SECONDS = 0.25
local ROSTER_SECONDS = 1
local PING_SECONDS = 2
local CURTAIN_SECONDS = 0.3 -- for clients to cover the screen before the map goes

-- Where a new server may open: the maps that look best by day.
local OPENING_MAPS = { "JadeHarbour", "CanalDorato", "MorroAzul", "PaseoAzul" }
local OPENING_TIME: TimeOfDay.Time = "Day"
local IDLE_SECONDS = 15 -- without moving or firing before a player counts as away

local mode: MatchState.Mode = ModeList.DEFAULT
local timing = MatchState.DEFAULT_TIMING
local state = MatchState.new()
local stats: { [string]: Stats } = {}
local matchFolder: Folder
local rosterFolder: Folder
type VoteChoice = { read id: string, read time: TimeOfDay.Time, read mode: MatchState.Mode }
local voteChoices: { VoteChoice } = {}
-- Chance a vote choice shows its map at the time it was made for; the rest
-- are spread over the other three times.
local NATIVE_TIME_CHANCE = 0.4
local votes: { [Player]: number } = {}
local remotes: {
	killFeed: RemoteEvent?,
	killcam: RemoteEvent?,
	results: RemoteEvent?,
	mapVote: RemoteEvent?,
} =
	{}
local voteLimiter = RateLimiter.new({ capacity = 3, refillPerSecond = 1 })

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- Roster -------------------------------------------------------------------

local function scoreOf(entry: Stats): number
	return Results.score(entry.kills, entry.assists, entry.headshots, entry.objectives)
end

local function writeRow(entry: Stats)
	local row = entry.row
	row:SetAttribute("Name", entry.name)
	row:SetAttribute("Team", entry.team)
	row:SetAttribute("IsBot", entry.isBot)
	row:SetAttribute("Kills", entry.kills)
	row:SetAttribute("Deaths", entry.deaths)
	row:SetAttribute("Assists", entry.assists)
	row:SetAttribute("Headshots", entry.headshots)
	row:SetAttribute("Score", scoreOf(entry))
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
		objectives = 0,
		playingSince = if state.phase == "Live" then now() else nil,
		activeSeconds = 0,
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
		entry.objectives = 0
		entry.playingSince = t
		entry.activeSeconds = 0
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

-- The winner as people should read it: a team, or in Free For All a person.
local function winnerName(): string?
	local winner = state.winner
	if not winner or #mode.teams > 0 then
		return winner
	end
	local entry = stats[winner]
	return if entry then entry.name else "A player who left"
end

-- Match attributes -----------------------------------------------------------

local function publishState()
	matchFolder:SetAttribute("Phase", state.phase)
	matchFolder:SetAttribute("PhaseEndsAt", state.phaseEndsAt)
	matchFolder:SetAttribute("MatchNumber", state.matchNumber)
	matchFolder:SetAttribute("Winner", state.winner)
	-- Named once, as the match ends: the winner may have left by the vote.
	if state.phase == "Results" or not state.winner then
		matchFolder:SetAttribute("WinnerName", winnerName())
	end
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
			score = scoreOf(entry),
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
			local seconds =
				math.min(entry.activeSeconds, if entry.playingSince then t - entry.playingSince else 0)
			local present = if entry.playingSince then t - entry.playingSince else 0
			local xp = Results.xpBreakdown({
				kills = entry.kills,
				assists = entry.assists,
				headshots = entry.headshots,
				objectives = entry.objectives,
				won = outcome == "Win" and Results.tookPart(seconds, present),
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
				score = scoreOf(entry),
				kills = entry.kills,
				deaths = entry.deaths,
				assists = entry.assists,
				headshots = entry.headshots,
				secondsPlayed = math.floor(seconds),
				xp = xp.total,
				at = os.time(),
			})
			AnalyticsReporter.match(player, mode.id, mapId, outcome, entry.kills)
			AnalyticsReporter.step(player, "FirstMatch")
			local profile = ProgressionService.profile(player)
			if profile and rewards then
				AnalyticsReporter.merits(player, rewards.merits, profile.merits, "Gameplay", "Match")
				if profile.matches >= 3 then
					AnalyticsReporter.step(player, "ThirdMatch")
				end
			end
			local resultsRemote = remotes.results
			if resultsRemote then
				resultsRemote:FireClient(player, {
					outcome = outcome,
					winner = state.winner,
					winnerName = winnerName(),
					modeName = mode.displayName,
					endReason = state.endReason,
					scores = state.scores,
					top = top,
					xp = xp,
					rewards = rewards, -- nil while the profile is still loading
					map = MapService.displayName(mapId),
					totalXp = if profile and rewards then profile.xp else nil,
				})
			end
		end
	end
end

-- Mode ---------------------------------------------------------------------

local function publishMode()
	matchFolder:SetAttribute("Mode", mode.displayName)
	matchFolder:SetAttribute("Goal", mode.goal)
	matchFolder:SetAttribute("Objective", mode.objective)
	matchFolder:SetAttribute("ScoreLimit", mode.scoreLimit)
	matchFolder:SetAttribute("Teams", table.concat(mode.teams, ","))
end

-- Changes what is played next. Teams are set up again when the warm-up starts.
local function setMode(new: MatchState.Mode)
	if new ~= mode then
		for _, team in mode.teams do
			matchFolder:SetAttribute(`Score_{team}`, nil)
		end
	end
	mode = new
	publishMode()
	SpawnService.setRespawnDelay(mode.respawnSeconds)
	BotService.setRespawnDelay(mode.respawnSeconds)
end

-- Map vote -----------------------------------------------------------------

-- "Canal Dorato · Evening"; a map under a roof has no hour worth naming.
local function voteName(choice: VoteChoice): string
	local name = MapService.displayName(choice.id)
	return if MapService.indoors(choice.id) then name else `{name} · {TimeOfDay.NAMES[choice.time]}`
end

local function openVote()
	local ids = MapService.ids()
	local shuffled = table.clone(ids)
	for index = #shuffled, 2, -1 do
		local other = math.random(index)
		shuffled[index], shuffled[other] = shuffled[other], shuffled[index]
	end
	voteChoices = {}
	local count = math.min(Validate.MAX_VOTE_CHOICES, #shuffled)
	local modes = ModeList.forVote(count, function(): number
		return math.random()
	end)
	for index = 1, count do
		local id = shuffled[index]
		local native = MapService.nativeTime(id)
		local time = native
		if not MapService.indoors(id) and math.random() >= NATIVE_TIME_CHANCE then
			local others = {}
			for _, other in TimeOfDay.TIMES do
				if other ~= native then
					table.insert(others, other)
				end
			end
			time = others[math.random(#others)]
		end
		table.insert(voteChoices, { id = id, time = time, mode = modes[index] })
	end
	table.clear(votes)
	local payload = {}
	for index, choice in voteChoices do
		table.insert(payload, {
			id = choice.id,
			time = choice.time,
			name = voteName(choice),
			mode = choice.mode.displayName,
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
	setMode(winner.mode)
	for index = 1, Validate.MAX_VOTE_CHOICES do
		matchFolder:SetAttribute(`Vote{index}`, nil)
	end
	voteChoices = {}
	if winner.id ~= MapService.current() then
		-- Clients draw a loading curtain over the swap while this is set.
		matchFolder:SetAttribute("LoadingMap", MapService.displayName(winner.id))
		task.wait(CURTAIN_SECONDS)
		local ok, problem = pcall(MapService.load, winner.id, winner.time)
		matchFolder:SetAttribute("LoadingMap", nil)
		if not ok then
			error(problem, 0)
		end
	elseif winner.time ~= MapService.currentTime() then
		MapService.relight(winner.time) -- same map, new time: no rebuild
	end
end

-- Tops the match up with bots, or sends them all away.
local function fillWithBots(wanted: boolean)
	local counts: { [string]: number } = {}
	if wanted then
		counts = if #mode.teams > 0 then TeamService.counts() else { [""] = #Players:GetPlayers() }
	end
	BotService.sync(mode.teams, mode.teamSize, counts)
end

-- Phases -------------------------------------------------------------------

local function enterPhase(previous: MatchState.Phase, phase: MatchState.Phase)
	if phase ~= "Live" then
		ObjectiveService.stop()
	end
	if phase == "WarmUp" then
		if previous == "Vote" then
			closeVote()
			TeamService.configure(mode.teams) -- rebalance for the new match
			fillWithBots(true) -- before the spawns below: the mode may have changed
		end
		DamageService.setEnabled(true)
		resetStats()
		SpawnService.setDeployOpen(true)
		SpawnService.allToLobby()
		BotService.respawnAll()
	elseif phase == "Live" then
		resetStats()
		ObjectiveService.begin(mode)
		SpawnService.spawnAll()
		BotService.respawnAll()
	elseif phase == "Results" then
		DamageService.setEnabled(false)
		SpawnService.setDeployOpen(false)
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

-- Tells a player who killed them, so their client can replay it (the killcam).
local function tellVictim(event: DamageService.KillEvent)
	local entry = stats[event.victimId]
	if remotes.killcam and entry and entry.player and event.killerModel then
		remotes.killcam:FireClient(entry.player, event.killerModel)
	end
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
	tellVictim(event)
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
			if Registry.get(event.weaponId) then -- the saved records are for guns only
				ShotTally.kill(killer.player, event.weaponId, event.headshot)
			end
			AnalyticsReporter.step(killer.player, "FirstKill")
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

-- Zones held, flags brought home, and the people who did it.
local function onObjective(scored: ObjectiveService.Scored)
	if state.phase ~= "Live" then
		return
	end
	for id, amount in scored.earned do
		local entry = stats[id]
		if entry then
			entry.objectives += amount
			writeRow(entry)
		end
	end
	if next(scored.points) then
		setState(MatchState.addScores(state, mode, timing, scored.points, now()))
	end
end

-- Bots play at the level of the average person here, eased off for anyone who
-- is being beaten badly.
local function setBotLevel()
	local total, count = 0, 0
	for _, entry in stats do
		local player = entry.player
		if player then
			local level = player:GetAttribute("Level")
			total += BotSkill.effectiveLevel(
				if typeof(level) == "number" then level else 1,
				entry.kills,
				entry.deaths
			)
			count += 1
		end
	end
	BotService.setLevel(if count > 0 then total / count else 1)
end

local function countActive(seconds: number)
	if state.phase ~= "Live" then
		return
	end
	for _, entry in stats do
		if entry.player and MovementService.idleSeconds(entry.player) < IDLE_SECONDS then
			entry.activeSeconds += seconds
		end
	end
end

local lastRoster, lastPing = 0, 0

local function tick()
	local t = now()
	setState(MatchState.update(state, mode, timing, now(), #Players:GetPlayers()))
	if t - lastRoster >= ROSTER_SECONDS then
		countActive(math.min(t - lastRoster, 2 * ROSTER_SECONDS))
		lastRoster = t
		setBotLevel()
		local active = state.phase == "WarmUp" or state.phase == "Live"
		fillWithBots(active)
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
	publishMode()
	rosterFolder = Instance.new("Folder")
	rosterFolder.Name = "Roster"
	rosterFolder.Parent = matchFolder
	matchFolder.Parent = ReplicatedStorage
end

-- For testing in Studio: the Workspace attributes OF_DevMode and OF_DevMap name
-- the first mode and map. Never read in a published game.
local function studioChoice<T>(attribute: string, find: (string) -> T?): T?
	local value = if RunService:IsStudio() then Workspace:GetAttribute(attribute) else nil
	return if typeof(value) == "string" then find(value) else nil
end

function MatchService.start()
	createFolders()
	remotes.killFeed = Remotes.event("KillFeed")
	remotes.killcam = Remotes.event("Killcam")
	remotes.results = Remotes.event("MatchResults")
	remotes.mapVote = Remotes.event("MapVote")
	Remotes.event("MapVote").OnServerEvent:Connect(onVote)
	setMode(studioChoice("OF_DevMode", ModeList.get) or mode)
	TeamService.configure(mode.teams)
	local first = studioChoice("OF_DevMap", function(id: string): string?
		return if table.find(MapService.ids(), id) then id else nil
	end) or OPENING_MAPS[math.random(#OPENING_MAPS)]
	if not MapService.load(first, OPENING_TIME) then
		warn(`[MatchService] the first map ({first}) failed to build`)
	end
	DamageService.onKill(onKill)
	ObjectiveService.onScored(onObjective)
	Players.PlayerRemoving:Connect(function(player)
		votes[player] = nil
		RateLimiter.forget(voteLimiter, tostring(player.UserId))
	end)
	publishState()
	task.spawn(loop)
end

return MatchService
