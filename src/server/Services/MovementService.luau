--!strict
-- Watches how players move: puts back anyone who covers more ground than the
-- game allows (Shared/Movement/MovementGuard), and remembers when each player
-- last did something, so standing idle earns no rewards. SpawnService calls
-- placed() after every spawn: until then nothing is checked, because the server
-- itself moves the character.
-- In Studio, ServerStorage counts refusals in GuardTrips, and the attribute
-- OF_GuardLogOnly = true counts without putting anyone back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local MovementGuard = require(ReplicatedStorage.Shared.Movement.MovementGuard)

local MovementService = {}

local ACTIVE_DISTANCE = 3 -- studs walked that count as playing
local WARN_SECONDS = 5
-- A client can report where its character used to be for a moment after the
-- server moves it; that is put right too, but it is not the player's doing.
local SETTLE_SECONDS = 1

type Watch = {
	character: Model,
	root: BasePart,
	guard: MovementGuard.State,
	anchor: Vector3, -- where the player was when last seen active
	activeAt: number,
	warnedAt: number,
	placedAt: number,
}

local watches: { [Player]: Watch } = {}

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function refuse(player: Player, watch: Watch, wanted: Vector3, t: number)
	if t - watch.placedAt < SETTLE_SECONDS then
		watch.character:PivotTo(watch.root.CFrame.Rotation + watch.guard.position)
		return
	end
	if RunService:IsStudio() then
		ServerStorage:SetAttribute(
			"GuardTrips",
			((ServerStorage:GetAttribute("GuardTrips") :: number?) or 0) + 1
		)
	end
	if t - watch.warnedAt >= WARN_SECONDS then
		watch.warnedAt = t
		local distance = (wanted - watch.guard.position).Magnitude
		warn(`[MovementService] {player.Name} moved {math.round(distance)} studs too fast; put back`)
	end
	if RunService:IsStudio() and ServerStorage:GetAttribute("OF_GuardLogOnly") == true then
		watch.guard = MovementGuard.new(wanted, t)
		return
	end
	watch.root.AssemblyLinearVelocity = Vector3.zero
	watch.character:PivotTo(watch.root.CFrame.Rotation + watch.guard.position)
end

local function check(player: Player, watch: Watch, t: number)
	local position = watch.root.Position
	local guard, allowed = MovementGuard.step(watch.guard, position, t)
	watch.guard = guard
	if not allowed then
		refuse(player, watch, position, t)
		return
	end
	if (position - watch.anchor).Magnitude >= ACTIVE_DISTANCE then
		watch.anchor = position
		watch.activeAt = t
	end
end

-- The server has just put this player's character somewhere.
function MovementService.placed(player: Player, character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local t = now()
	local previous = watches[player]
	watches[player] = {
		character = character,
		root = root,
		guard = MovementGuard.new(root.Position, t),
		anchor = root.Position,
		activeAt = if previous then previous.activeAt else t,
		warnedAt = if previous then previous.warnedAt else -math.huge,
		placedAt = t,
	}
end

-- Something other than walking that shows the player is there (firing).
function MovementService.acted(player: Player)
	local watch = watches[player]
	if watch then
		watch.activeAt = now()
	end
end

-- Seconds since the player last moved or fired; huge if they never spawned.
function MovementService.idleSeconds(player: Player): number
	local watch = watches[player]
	return if watch then now() - watch.activeAt else math.huge
end

function MovementService.start()
	Players.PlayerRemoving:Connect(function(player)
		watches[player] = nil
	end)
	RunService.Heartbeat:Connect(function()
		local t = now()
		for player, watch in watches do
			if player.Character == watch.character and watch.root:IsDescendantOf(Workspace) then
				check(player, watch, t)
			end
		end
	end)
end

return MovementService
