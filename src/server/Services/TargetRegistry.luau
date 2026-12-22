--!strict
-- Every model that can be shot (player characters, bots and test dummies),
-- with about a second of recorded root positions for lag compensation (GDD,
-- Server-validated hits, check 3). Records once per server frame, stamped with
-- the same clock clients use for shot times (Workspace:GetServerTimeNow).
-- Each target has a stable id ("p<UserId>" for players, "bot:<name>" for
-- bots), a display name and a team, so damage and kills can be credited.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PositionHistory = require(ReplicatedStorage.Shared.Combat.PositionHistory)

local TargetRegistry = {}

export type Target = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	history: PositionHistory.History,
	player: Player?,
	id: string,
	displayName: string,
}

type Listener = (target: Target) -> ()

local HISTORY_SECONDS = 1.2 -- the GDD's ~1 s of rewind, plus margin for the newest hit
local TEAM_ATTRIBUTE = "Team" -- set on bot and dummy models; players use Player.Team
local CHARACTER_WAIT_SECONDS = 10
local targets: { [Model]: Target } = {}
local listeners: { Listener } = {}

function TargetRegistry.playerId(player: Player): string
	return `p{player.UserId}`
end

-- The target's team name, read live (players can change team between matches).
function TargetRegistry.teamOf(target: Target): string?
	local player = target.player
	if player then
		local team = player.Team
		return if team then team.Name else nil
	end
	local team = target.model:GetAttribute(TEAM_ATTRIBUTE)
	return if typeof(team) == "string" then team else nil
end

-- Called for every target registered from now on.
function TargetRegistry.onRegistered(listener: Listener)
	table.insert(listeners, listener)
end

function TargetRegistry.all(): { Target }
	local list = {}
	for _, target in targets do
		table.insert(list, target)
	end
	return list
end

-- Every registered model, for rays that should see only the map.
function TargetRegistry.models(): { Instance }
	local list: { Instance } = {}
	for model in targets do
		table.insert(list, model)
	end
	return list
end

function TargetRegistry.register(model: Model, player: Player?, id: string?): Target?
	local existing = targets[model]
	if existing then
		return existing -- once per model, so listeners never hook the same life twice
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		warn(`[TargetRegistry] {model:GetFullName()} has no Humanoid or HumanoidRootPart; not registered`)
		return nil
	end
	local target: Target = {
		model = model,
		humanoid = humanoid,
		root = root,
		history = PositionHistory.new(HISTORY_SECONDS),
		player = player,
		id = if player then TargetRegistry.playerId(player) else id or `npc:{model.Name}`,
		displayName = if player then player.DisplayName else model.Name,
	}
	targets[model] = target
	for _, listener in listeners do
		task.spawn(listener, target)
	end
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(Workspace) then
			targets[model] = nil
		end
	end)
	return target
end

function TargetRegistry.unregister(model: Model)
	targets[model] = nil
end

function TargetRegistry.byId(id: string): Target?
	for _, target in targets do
		if target.id == id then
			return target
		end
	end
	return nil
end

-- The registered target a part belongs to, if any.
function TargetRegistry.forPart(part: Instance): Target?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local target = targets[model]
		if target then
			return target
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function TargetRegistry.forPlayer(player: Player): Target?
	local character = player.Character
	return if character then targets[character] else nil
end

local function recordAll()
	local now = Workspace:GetServerTimeNow()
	for _, target in targets do
		PositionHistory.record(target.history, now, target.root.Position)
	end
end

-- CharacterAdded fires before Roblox parents the character to Workspace, so
-- wait for that (Studio play test, 2026-12-19: Parent was still nil after the
-- Humanoid and root were found, and players were never registered).
local function inWorkspaceSoon(character: Model): boolean
	local deadline = os.clock() + CHARACTER_WAIT_SECONDS
	while not character:IsDescendantOf(Workspace) do
		if os.clock() > deadline then
			return false
		end
		task.wait()
	end
	return true
end

local function watchPlayer(player: Player)
	local function onCharacter(character: Model)
		character:WaitForChild("Humanoid", CHARACTER_WAIT_SECONDS)
		character:WaitForChild("HumanoidRootPart", CHARACTER_WAIT_SECONDS)
		if not inWorkspaceSoon(character) then
			if player.Character == character then
				warn(`[TargetRegistry] {player.Name}'s character never reached Workspace; not registered`)
			end
			return
		end
		if player.Character == character then
			TargetRegistry.register(character, player)
		end
	end
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
end

function TargetRegistry.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	RunService.Heartbeat:Connect(recordAll)
end

return TargetRegistry
