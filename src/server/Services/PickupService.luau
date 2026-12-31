--!strict
-- Knives, sticks and bottles lying about the map, each with a prompt to pick
-- it up. The server hands each to one player only: it is taken off the ground
-- before anything else happens, so two people pressing at once cannot both get
-- it. Taken items come back to their place after a while; dropped and thrown
-- ones lie where they fell until someone takes them or they are cleared away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local MeleeModels = require(ReplicatedStorage.Shared.Combat.MeleeModels)

local MapService = require(script.Parent.Parent.Maps.MapService)
local MeleeService = require(script.Parent.MeleeService)
local TargetRegistry = require(script.Parent.TargetRegistry)

local PickupService = {}

PickupService.FOLDER = "Pickups"
local PER_MAP = 12
local GAP = 20 -- studs between two of them at least
local SCALE = 1.35 -- a little larger than in the hand, to be seen on the ground
local REACH = 7 -- studs from which it can be picked up
local REACH_SLACK = 4
local PROMPT_HEIGHT = 1.8 -- over the item: Roblox offers only what is on screen, and feet are not
local RETURN_SECONDS = 35
local DROPPED_SECONDS = 40
local MAX_DROPPED = 12
local MIX = { "CombatKnife", "WoodenStick", "GlassBottle", "WoodenStick", "GlassBottle" }
local LOOK_UP, LOOK_DOWN = 3, 16
-- For what fell: from where it is, or a throw at the ceiling lands upstairs,
-- and as far down as the street under a rooftop.
local FALL_UP, FALL_DOWN = 0.2, 120

local EYES = Vector3.new(0, 1.5, 0) -- from the root, as MeleeService has it
local HEADROOM = 0.3 -- kept between the prompt and a table top or low ceiling

type Pickup = { model: Model, id: string, uses: number?, home: CFrame? }

local folder: Folder? = nil
local dropped: { Pickup } = {}
local generation = 0 -- counts maps, so nothing returns to one that has gone

-- Solid things only: no soldiers, no other pickups.
local function mapOnly(): RaycastParams
	local params = RaycastParams.new()
	local ignore = TargetRegistry.models()
	table.insert(ignore, folder :: any)
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	return params
end

local function floorBelow(position: Vector3, up: number, down: number): RaycastResult?
	return Workspace:Raycast(position + Vector3.new(0, up, 0), Vector3.new(0, -down, 0), mapOnly())
end

local place: (string, number?, CFrame, boolean) -> Pickup?

-- Nobody takes a thing out of the next room: the prompt's own point has to be
-- in sight of the eyes, whatever the client says.
local function inSight(eyes: Vector3, model: Model): boolean
	local point = model:FindFirstChild("PromptPoint", true)
	if not point or not point:IsA("Attachment") then
		return false
	end
	return Workspace:Raycast(eyes, point.WorldPosition - eyes, mapOnly()) == nil
end

local function onTriggered(pickup: Pickup, player: Player)
	local model = pickup.model
	local soldier = TargetRegistry.forPlayer(player)
	if not model.Parent or not soldier or soldier.humanoid.Health <= 0 then
		return -- somebody else was first, or the player has just died
	end
	local gap = (soldier.root.Position - model:GetPivot().Position).Magnitude
	if gap > REACH + REACH_SLACK or not inSight(soldier.root.Position + EYES, model) then
		return
	end
	model.Parent = nil -- claimed; nothing above this line yields
	if not MeleeService.give(player, pickup.id, pickup.uses) then
		model.Parent = folder
		return
	end
	model:Destroy()
	local home, mine = pickup.home, generation
	if home then
		task.delay(RETURN_SECONDS, function()
			if generation == mine then
				place(pickup.id, nil, home, true)
			end
		end)
	end
end

-- Over the item, but never up inside the table it lies under.
local function promptHeight(from: Vector3): number
	local above = Workspace:Raycast(from, Vector3.new(0, PROMPT_HEIGHT + HEADROOM, 0), mapOnly())
	return if above then math.max(above.Distance - HEADROOM, 0) else PROMPT_HEIGHT
end

local function promptOn(part: BasePart, item: Melee.Item): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = item.displayName
	prompt.ActionText = "Pick up"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.DPadDown -- X reloads
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = REACH
	prompt.RequiresLineOfSight = true
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by Client/UI/PromptHud
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	local point = Instance.new("Attachment")
	point.Name = "PromptPoint"
	point.Position = Vector3.new(0, promptHeight(part.Position), 0)
	point.Parent = part
	prompt.Parent = point
	return prompt
end

-- A faint glint now and then: a knife on dark steel is easily walked past.
local function glint(part: BasePart)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 240, 205))
	sparks.LightEmission = 1
	sparks.Rate = 2.5
	sparks.Lifetime = NumberRange.new(0.6, 1)
	sparks.Speed = NumberRange.new(0.4, 0.9)
	sparks.SpreadAngle = Vector2.new(35, 35)
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Parent = part
end

-- Lays an item on the floor under `at`, flat, turned the way `at` is.
function place(id: string, uses: number?, at: CFrame, isHome: boolean): Pickup?
	local item, parent = Melee.get(id), folder
	local floor = if isHome
		then floorBelow(at.Position, LOOK_UP, LOOK_DOWN)
		else floorBelow(at.Position, FALL_UP, FALL_DOWN)
	if not item or not parent or not floor then
		return nil
	end
	local _, yaw = at:ToEulerAnglesYXZ()
	local lying = CFrame.new(floor.Position + Vector3.new(0, 0.14 * SCALE, 0))
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(math.rad(-90), 0, 0)
	local model = Instance.new("Model")
	model.Name = id
	for _, built in MeleeModels.build(id, SCALE) do
		built.part.Anchored = true
		built.part.CFrame = lying * built.rest
		built.part.Parent = model
	end
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Anchored = true
	base.Size = Vector3.new(1, 0.2, 1)
	base.Transparency = 1
	base.CanCollide, base.CanQuery, base.CanTouch = false, false, false
	base.CFrame = CFrame.new(floor.Position + Vector3.new(0, 0.5, 0))
	base.Parent = model
	model.PrimaryPart = base
	glint(base)
	local pickup: Pickup = { model = model, id = id, uses = uses, home = if isHome then at else nil }
	promptOn(base, item).Triggered:Connect(function(player)
		onTriggered(pickup, player)
	end)
	model.Parent = parent
	return pickup
end

-- Spread over the map: rooms first, then the open ground.
local function spots(): { Vector3 }
	local rand = Random.new()
	local function shuffled(list: { Vector3 }): { Vector3 }
		local copy = table.clone(list)
		rand:Shuffle(copy)
		return copy
	end
	local open: { Vector3 } = {}
	for _, spawn in MapService.openSpawns() do
		table.insert(open, spawn.cframe.Position)
	end
	local chosen: { Vector3 } = {}
	local function take(list: { Vector3 }, most: number)
		for _, position in list do
			if #chosen >= most then
				return
			end
			local clear = true
			for _, other in chosen do
				clear = clear and (other - position).Magnitude >= GAP
			end
			if clear then
				table.insert(chosen, position)
			end
		end
	end
	take(shuffled(MapService.rooms()), PER_MAP // 2)
	take(shuffled(open), PER_MAP)
	return chosen
end

local function refill()
	generation += 1
	table.clear(dropped)
	if folder then
		folder:ClearAllChildren()
	end
	for index, position in spots() do
		local at = CFrame.new(position) * CFrame.Angles(0, index * 2.4, 0)
		place(MIX[(index - 1) % #MIX + 1], nil, at, true)
	end
end

local function onDropped(item: Melee.Item, uses: number?, places: { CFrame })
	if uses and uses <= 0 then
		return
	end
	local found: Pickup? = nil
	for _, at in places do
		found = found or place(item.id, uses, at, false)
	end
	local pickup = found
	if not pickup then
		return -- over a drop: gone
	end
	table.insert(dropped, pickup)
	if #dropped > MAX_DROPPED then
		local oldest = table.remove(dropped, 1) :: Pickup
		oldest.model:Destroy()
	end
	task.delay(DROPPED_SECONDS, function()
		local index = table.find(dropped, pickup)
		if index then
			table.remove(dropped, index)
			pickup.model:Destroy()
		end
	end)
end

function PickupService.start()
	local made = Instance.new("Folder")
	made.Name = PickupService.FOLDER
	made.Parent = Workspace
	folder = made
	MeleeService.onDropped(onDropped)
	MapService.onLoaded(refill)
	if MapService.current() then
		refill()
	end
end

return PickupService
