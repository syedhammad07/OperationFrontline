--!strict
-- Spawning (GDD, Shared match system > Spawning). Characters do not load
-- automatically: this service loads them after the mode's respawn delay at
-- the spawn point SpawnScoring picks (far from enemies, out of their sight,
-- away from recent deaths), then gives 1.5 s of spawn protection that ends
-- early when the player fires. Bots use the same spawn choice. A joining
-- player starts on the home screen (attribute InMenu) and spawns when the
-- client sends Deploy (M6).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local SpawnScoring = require(ReplicatedStorage.Shared.Match.SpawnScoring)

local DamageService = require(script.Parent.DamageService)
local MapService = require(script.Parent.Parent.Maps.MapService)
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
local RESPAWN_AT_ATTRIBUTE = "RespawnAt" -- server time; the client counts down to it
local IN_MENU_ATTRIBUTE = "InMenu" -- on the home screen, not yet deployed

type Death = { position: Vector3, at: number }

local recentDeaths: { Death } = {}
local respawnDelay = 5
local generation: { [Player]: number } = {}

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

-- The spawn CFrame for a member of `team`.
function SpawnService.choose(team: string?, exclude: Model?): CFrame
	local points = MapService.spawns()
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
	return point.cframe + SPAWN_LIFT
end

local function teamName(player: Player): string?
	local team = player.Team
	return if team then team.Name else nil
end

function SpawnService.spawnPlayer(player: Player)
	generation[player] = (generation[player] or 0) + 1
	player:SetAttribute(RESPAWN_AT_ATTRIBUTE, nil)
	local ok, message = pcall(function()
		local description = if describer then describer(player) else nil
		if description then
			player:LoadCharacterWithHumanoidDescriptionAsync(description)
		else
			player:LoadCharacterAsync()
		end
	end)
	if not ok then
		warn(`[SpawnService] LoadCharacter failed for {player.Name}: {message}`)
		return
	end
	local character = player.Character
	if character and character.Parent then
		character:PivotTo(SpawnService.choose(teamName(player), character))
		DamageService.protect(character, SpawnService.PROTECTION_SECONDS)
	end
end

function SpawnService.scheduleRespawn(player: Player, delay: number)
	generation[player] = (generation[player] or 0) + 1
	local mine = generation[player]
	player:SetAttribute(RESPAWN_AT_ATTRIBUTE, now() + delay)
	task.delay(delay, function()
		if generation[player] == mine and player.Parent == Players then
			SpawnService.spawnPlayer(player)
		end
	end)
end

-- Everyone back to a fresh spawn (match start and warm-up start), except
-- players still on the home screen.
function SpawnService.spawnAll()
	for _, player in Players:GetPlayers() do
		if player:GetAttribute(IN_MENU_ATTRIBUTE) ~= true then
			task.spawn(SpawnService.spawnPlayer, player)
		end
	end
end

-- The home screen's Play button (docs/M6_DESIGN.md, Home screen): leave the
-- menu and spawn now. Ignored once deployed, so it cannot be used to respawn.
local function onDeploy(player: Player)
	if player:GetAttribute(IN_MENU_ATTRIBUTE) ~= true then
		return
	end
	player:SetAttribute(IN_MENU_ATTRIBUTE, nil)
	task.spawn(SpawnService.spawnPlayer, player)
end

function SpawnService.setRespawnDelay(seconds: number)
	respawnDelay = seconds
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				if player.Character == character then
					SpawnService.scheduleRespawn(player, respawnDelay)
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
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return SpawnService
