--!strict
-- Spawning (GDD, Shared match system > Spawning). Nobody spawns by themselves:
-- a player who joins (attribute InMenu), dies, or starts a new match (attribute
-- AwaitingDeploy) is in the lobby until their client sends Deploy, and never
-- before the mode's respawn delay is over (attribute RespawnAt). A Deploy sent
-- early is kept and used the moment it is allowed. They appear at the spawn
-- point SpawnScoring picks, with 1.5 s of spawn protection that ends early
-- when they fire. Bots use the same spawn choice.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local SpawnScoring = require(ReplicatedStorage.Shared.Match.SpawnScoring)

local AnalyticsReporter = require(script.Parent.AnalyticsReporter)
local DamageService = require(script.Parent.DamageService)
local MapService = require(script.Parent.Parent.Maps.MapService)
local MovementService = require(script.Parent.MovementService)
local TargetRegistry = require(script.Parent.TargetRegistry)

local SpawnService = {}

-- How a player looks when they spawn (CareerService: their soldier, M7);
-- nil = their own Roblox avatar.
local describer: ((Player) -> HumanoidDescription?)? = nil

function SpawnService.setDescriber(describe: (Player) -> HumanoidDescription?)
	describer = describe
end

SpawnService.PROTECTION_SECONDS = 1.5
local RECENT_DEATH_SECONDS = 10
local EYE_HEIGHT = Vector3.new(0, 4.5, 0) -- spawn point is at foot level
local TARGET_HEIGHT = Vector3.new(0, 1.5, 0)
local SPAWN_LIFT = Vector3.new(0, 3, 0) -- root sits ~3 studs above the feet
local FALLBACK = CFrame.new(0, 10, 0)
local VIEW_STEPS = 12 -- directions tried when picking which way to face
local VIEW_RANGE = 60 -- studs; a longer view than this is no better
local RESPAWN_AT_ATTRIBUTE = "RespawnAt" -- server time; the client counts down to it
local IN_MENU_ATTRIBUTE = "InMenu" -- joined, never deployed yet
local AWAITING_ATTRIBUTE = "AwaitingDeploy" -- dead, or between matches

type Death = { position: Vector3, at: number }

local recentDeaths: { Death } = {}
local respawnDelay = 5
local generation: { [Player]: number } = {} -- a newer spawn or death cancels older timers
local spawning: { [Player]: boolean } = {} -- while the character loads
local deployOpen = true -- false while a match is over and the next is voted on

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function pruneDeaths(t: number): { Vector3 }
	local kept: { Death } = {}
	local positions: { Vector3 } = {}
	for _, death in recentDeaths do
		if t - death.at <= RECENT_DEATH_SECONDS then
			table.insert(kept, death)
			table.insert(positions, death.position)
		end
	end
	recentDeaths = kept
	return positions
end

-- Live enemies of `team` (everyone else when there are no teams).
local function enemiesOf(team: string?, exclude: Model?): ({ Vector3 }, { Instance })
	local positions: { Vector3 } = {}
	local models: { Instance } = {}
	for _, target in TargetRegistry.all() do
		table.insert(models, target.model)
		local otherTeam = TargetRegistry.teamOf(target)
		local isEnemy = target.model ~= exclude and (team == nil or otherTeam ~= team)
		if isEnemy and target.humanoid.Health > 0 then
			table.insert(positions, target.root.Position)
		end
	end
	return positions, models
end

-- `spot` turned to look down the longest clear line, so nobody starts a life
-- with their nose against a wall. Close calls keep the way it already faced.
local function facingOpen(spot: CFrame, params: RaycastParams): CFrame
	local eye = spot.Position + EYE_HEIGHT
	local best, bestReach = spot, -1
	for step = 0, VIEW_STEPS - 1 do
		local turned = spot * CFrame.Angles(0, 2 * math.pi * step / VIEW_STEPS, 0)
		local hit = Workspace:Raycast(eye, turned.LookVector * VIEW_RANGE, params)
		local reach = if hit then hit.Distance else VIEW_RANGE
		if reach > bestReach + 1 then
			best, bestReach = turned, reach
		end
	end
	return best
end

-- The spawn CFrame for a member of `team`.
function SpawnService.choose(team: string?, exclude: Model?): CFrame
	local points = if team then MapService.spawns() else MapService.openSpawns()
	if #points == 0 then
		return FALLBACK
	end
	local enemies, models = enemiesOf(team, exclude)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = models
	params.RespectCanCollide = true
	local candidates: { SpawnScoring.Candidate } = {}
	for _, point in points do
		table.insert(candidates, { position = point.cframe.Position, team = point.team })
	end
	local canSee = function(spawnPosition: Vector3, enemy: Vector3): boolean
		local from = spawnPosition + EYE_HEIGHT
		return Workspace:Raycast(from, enemy + TARGET_HEIGHT - from, params) == nil
	end
	local index = SpawnScoring.choose(candidates, team, enemies, pruneDeaths(now()), canSee)
	local point = points[index or 1]
	local frame = if team then point.cframe else facingOpen(point.cframe, params)
	return frame + SPAWN_LIFT
end

local function teamName(player: Player): string?
	local team = player.Team
	return if team then team.Name else nil
end

function SpawnService.spawnPlayer(player: Player)
	if spawning[player] then
		return -- the character is still loading: a second click must not spawn twice
	end
	generation[player] = (generation[player] or 0) + 1
	local mine = generation[player]
	if MapService.isLoading() then
		return -- no floor yet; the match sends everyone to the lobby once the map is in
	end
	spawning[player] = true
	local ok, message = pcall(function()
		local description = if describer then describer(player) else nil
		if description then
			player:LoadCharacterWithHumanoidDescriptionAsync(description)
		else
			player:LoadCharacterAsync()
		end
	end)
	spawning[player] = nil
	if not ok then
		warn(`[SpawnService] LoadCharacter failed for {player.Name}: {message}`)
		return
	end
	local character = player.Character
	if generation[player] ~= mine then -- sent to the lobby for a new match meanwhile
		if character then
			player.Character = nil
			character:Destroy()
		end
		return
	end
	if character and character.Parent then
		character:PivotTo(SpawnService.choose(teamName(player), character))
		MovementService.placed(player, character)
		DamageService.protect(character, SpawnService.PROTECTION_SECONDS)
	end
	player:SetAttribute(RESPAWN_AT_ATTRIBUTE, nil)
	player:SetAttribute(AWAITING_ATTRIBUTE, nil) -- the client closes the lobby now
end

-- To the lobby: the player may deploy again `delay` seconds from now.
local function holdInLobby(player: Player, delay: number)
	generation[player] = (generation[player] or 0) + 1
	player:SetAttribute(RESPAWN_AT_ATTRIBUTE, now() + delay)
	player:SetAttribute(AWAITING_ATTRIBUTE, true)
end

local function inLobby(player: Player): boolean
	return player:GetAttribute(IN_MENU_ATTRIBUTE) == true or player:GetAttribute(AWAITING_ATTRIBUTE) == true
end

-- A new match: everyone picks their guns and deploys afresh.
function SpawnService.allToLobby()
	for _, player in Players:GetPlayers() do
		if player:GetAttribute(IN_MENU_ATTRIBUTE) ~= true then
			holdInLobby(player, 0)
			local character = player.Character
			if character then
				player.Character = nil
				character:Destroy()
			end
		end
	end
end

-- Fresh spawns for everyone in the field, as the match goes live. Players in
-- the lobby stay there, free to deploy at once.
function SpawnService.spawnAll()
	for _, player in Players:GetPlayers() do
		if inLobby(player) then
			if player:GetAttribute(RESPAWN_AT_ATTRIBUTE) then
				player:SetAttribute(RESPAWN_AT_ATTRIBUTE, now())
			end
		else
			task.spawn(SpawnService.spawnPlayer, player)
		end
	end
end

-- Whether players between lives may deploy (not while results or the vote show).
function SpawnService.setDeployOpen(open: boolean)
	deployOpen = open
end

-- The lobby's Deploy button. Ignored in the field, so it cannot be used to
-- respawn; sent before the respawn delay is over, it waits for it.
local function onDeploy(player: Player)
	if not inLobby(player) or spawning[player] then
		return
	end
	if player:GetAttribute(IN_MENU_ATTRIBUTE) == true then
		holdInLobby(player, 0)
		player:SetAttribute(IN_MENU_ATTRIBUTE, nil)
		AnalyticsReporter.step(player, "Deployed")
	elseif not deployOpen then
		return
	end
	generation[player] += 1 -- one Deploy at a time: a second click replaces the first
	local mine = generation[player]
	local readyAt = player:GetAttribute(RESPAWN_AT_ATTRIBUTE)
	local wait = if typeof(readyAt) == "number" then math.max(0, readyAt - now()) else 0
	task.delay(wait, function()
		if generation[player] == mine and player.Parent == Players and inLobby(player) then
			SpawnService.spawnPlayer(player)
		end
	end)
end

function SpawnService.setRespawnDelay(seconds: number)
	respawnDelay = seconds
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- clients draw team markers
			humanoid.Died:Connect(function()
				if player.Character == character then
					holdInLobby(player, respawnDelay)
				end
			end)
		end
	end)
	-- Held on the home screen until the client sends Deploy.
	player:SetAttribute(IN_MENU_ATTRIBUTE, true)
end

function SpawnService.start()
	Players.CharacterAutoLoads = false
	Remotes.event("Deploy").OnServerEvent:Connect(onDeploy)
	DamageService.onKill(function(event)
		table.insert(recentDeaths, { position = event.position, at = event.at })
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		generation[player] = nil
		spawning[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return SpawnService
