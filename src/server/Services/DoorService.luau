--!strict
-- Doors that open: a prompt for players, by themselves for bots, always away
-- from whoever opens them. An open door is out of the way of people and
-- bullets; left alone it shuts again. Shot or beaten enough it is gone for the
-- match (BreakService).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local MapDoors = require(script.Parent.Parent.Maps.MapDoors)
local TargetRegistry = require(script.Parent.TargetRegistry)

local DoorService = {}

type Door = { part: BasePart, prompt: ProximityPrompt, open: boolean, leftAt: number, movedAt: number }

local TICK_SECONDS = 0.12
local BOT_REACH = 6.5 -- studs at which a bot pushes it open
local PROMPT_REACH = 8
local PROMPT_SLACK = 4
local BUSY_REACH = 5.5 -- nobody may be this close when it shuts
local SHUT_AFTER = 5 -- seconds with nobody near
local SETTLE_SECONDS = 0.35 -- between two changes, so it cannot be flickered

local doors: { [BasePart]: Door } = {}

local function setOpen(door: Door, way: number)
	door.open = way ~= 0
	door.movedAt = os.clock()
	door.leftAt = os.clock()
	door.part.CanCollide = way == 0
	door.part:SetAttribute(MapDoors.OPEN, way)
	door.prompt.ActionText = if way == 0 then "Open" else "Close"
end

-- 1 or -1: the way the leaf turns to swing away from `from`.
local function away(door: Door, from: Vector3): number
	return if door.part.CFrame:PointToObjectSpace(from).Z > 0 then 1 else -1
end

local function onTriggered(door: Door, player: Player)
	local soldier = TargetRegistry.forPlayer(player)
	if not soldier or soldier.humanoid.Health <= 0 or os.clock() - door.movedAt < SETTLE_SECONDS then
		return
	end
	local from = soldier.root.Position
	if (from - door.part.Position).Magnitude > PROMPT_REACH + PROMPT_SLACK then
		return
	end
	setOpen(door, if door.open then 0 else away(door, from))
end

local function add(part: Instance)
	if not part:IsA("BasePart") or doors[part] then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Door"
	prompt.ActionText = "Open"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.DPadDown
	prompt.MaxActivationDistance = PROMPT_REACH
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by Client/UI/PromptHud
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	local door: Door = { part = part, prompt = prompt, open = false, leftAt = 0, movedAt = -math.huge }
	doors[part] = door
	prompt.Triggered:Connect(function(player)
		onTriggered(door, player)
	end)
	prompt.Parent = part
end

local function mind(door: Door, targets: { TargetRegistry.Target })
	local now = os.clock()
	local position = door.part.Position
	local near = false
	for _, target in targets do
		if target.humanoid.Health <= 0 then
			continue
		end
		local gap = (target.root.Position - position).Magnitude
		near = near or gap < BUSY_REACH
		if not door.open and not target.player and gap < BOT_REACH then
			setOpen(door, away(door, target.root.Position))
			return
		end
	end
	if near then
		door.leftAt = now
	elseif door.open and now - door.leftAt > SHUT_AFTER then
		setOpen(door, 0)
	end
end

local function tick()
	if not next(doors) then
		return
	end
	local targets = TargetRegistry.all()
	for part, door in doors do
		if part:GetAttribute(GlassCast.BROKEN) then
			door.prompt:Destroy()
			doors[part] = nil
		else
			mind(door, targets)
		end
	end
end

function DoorService.start()
	CollectionService:GetInstanceAddedSignal(MapDoors.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(MapDoors.TAG):Connect(function(part)
		doors[part :: any] = nil
	end)
	for _, part in CollectionService:GetTagged(MapDoors.TAG) do
		add(part)
	end
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			tick()
		end
	end)
end

return DoorService
