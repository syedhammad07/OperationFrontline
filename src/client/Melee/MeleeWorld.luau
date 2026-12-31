--!strict
-- Knives, sticks and bottles in soldiers' hands as everyone sees them (and the
-- player's own in third person), the blows, and what flies through the air. The
-- item rides in the right hand; the gun is slung on the back meanwhile
-- (WorldGuns).
-- The server says what happened (MeleeFx); this shows and sounds it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local Chunks = require(script.Parent.Parent.Effects.Chunks)
local Effects = require(script.Parent.Parent.Weapons.Effects)
local HitCast = require(ReplicatedStorage.Shared.Combat.HitCast)
local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local MeleeModels = require(ReplicatedStorage.Shared.Combat.MeleeModels)
local MeleeMotion = require(ReplicatedStorage.Shared.Combat.MeleeMotion)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local WorldGuns = require(script.Parent.Parent.Weapons.WorldGuns)

local MeleeWorld = {}

local SCALE = 1.3
local REST = Vector3.new(0.95, -0.25, -1.25) -- the fist, from the upper torso
local TRAVEL = Vector3.new(1.3, 1.5, 1.15) -- how much wider the body moves than the view
local IN_HAND = CFrame.new(0, -0.18, 0) * CFrame.Angles(math.rad(-80), 0, 0) -- standing out of the fist
local SPIN = 11 -- radians a second, end over end
local SPLINTERS = { count = 12, size = 0.18, speed = 11 }
local BOTTLE_GREEN = Color3.fromRGB(54, 96, 62)

type Bearer = {
	character: Model,
	id: string,
	model: Model,
	move: string?,
	startedAt: number,
	swings: number,
	leaving: boolean, -- thrown or broken: only the end of the move is left
}
type Thrown = {
	parts: { MeleeModels.Built },
	model: Model,
	at: Vector3,
	velocity: Vector3,
	age: number,
	owner: Model?,
}

local bearers: { [Model]: Bearer } = {}
local thrown: { Thrown } = {}

local function dismiss(bearer: Bearer)
	bearers[bearer.character] = nil
	bearer.model:Destroy()
	WorldGuns.carry(bearer.character, nil)
end

local function equip(character: Model, id: string): Bearer?
	local hand = character:FindFirstChild("RightHand")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "MeleeItem"
	for _, built in MeleeModels.build(id, SCALE) do
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = hand, built.part
		weld.C0 = IN_HAND * built.rest
		weld.Parent = built.part
		built.part.CastShadow = true
		built.part.Parent = model
	end
	model.Parent = character
	local bearer: Bearer = {
		character = character,
		id = id,
		model = model,
		move = nil,
		startedAt = 0,
		swings = 0,
		leaving = false,
	}
	bearers[character] = bearer
	return bearer
end

local function sync(character: Model)
	local id = character:GetAttribute(Melee.ATTRIBUTES.ITEM)
	local out = character:GetAttribute(Melee.ATTRIBUTES.OUT) == true
	local bearer = bearers[character]
	if bearer and not id and bearer.move then
		-- The item went mid-swing: the arm still finishes, empty-handed.
		bearer.leaving = true
		bearer.model:ClearAllChildren()
		return
	end
	if bearer and (not out or bearer.id ~= id or bearer.leaving or not bearer.model.Parent) then
		dismiss(bearer)
		bearer = nil
	end
	if not bearer and out and typeof(id) == "string" and Melee.get(id) then
		equip(character, id)
	end
end

local function watch(character: Model)
	for _, name in { Melee.ATTRIBUTES.ITEM, Melee.ATTRIBUTES.OUT } do
		character:GetAttributeChangedSignal(name):Connect(function()
			sync(character)
		end)
	end
	sync(character)
end

-- In first person the player's own body is hidden, but new parts are not.
local function hideOwn(bearer: Bearer)
	local head = bearer.character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		for _, part in bearer.model:GetChildren() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = head.LocalTransparencyModifier
			end
		end
	end
end

local function animate()
	local t = os.clock()
	for character, bearer in bearers do
		if not character:IsDescendantOf(Workspace) then
			dismiss(bearer)
			continue
		end
		local hand = REST
		local item = Melee.get(bearer.id)
		if bearer.move and item then
			local progress = (t - bearer.startedAt) / item.cooldown
			local pose = MeleeMotion.pose(bearer.move, progress)
			hand += Vector3.new(pose.x, pose.y, pose.z) * TRAVEL
			if progress >= 1 then
				bearer.move = nil
				if bearer.leaving then
					dismiss(bearer)
					continue
				end
			end
		end
		WorldGuns.carry(character, hand)
		if character == Players.LocalPlayer.Character then
			hideOwn(bearer)
		end
	end
end

local function fly(dt: number)
	for index = #thrown, 1, -1 do
		local flying = thrown[index]
		flying.age += dt
		local down = Vector3.new(0, -Melee.THROW_GRAVITY, 0)
		local step = flying.velocity * dt + down * (dt * dt / 2)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { flying.owner :: any, Effects.folder() }
		if HitCast.cast(Workspace, flying.at, step, params) or flying.age > Melee.THROW_SECONDS then
			flying.model:Destroy() -- the server says where it landed
			table.remove(thrown, index)
			continue
		end
		flying.at += step
		flying.velocity += down * dt
		local frame = CFrame.lookAlong(flying.at, flying.velocity.Unit)
			* CFrame.Angles(-SPIN * flying.age, 0, 0)
		for _, built in flying.parts do
			built.part.CFrame = frame * built.rest
		end
	end
end

-- The server says it has landed, perhaps on someone this client saw it miss.
local function catch(character: Model?)
	for index, flying in thrown do
		if flying.owner == character then
			flying.model:Destroy()
			table.remove(thrown, index)
			return
		end
	end
end

local function throw(character: Model?, id: string, from: Vector3, velocity: Vector3)
	local model = Instance.new("Model")
	model.Name = "ThrownItem"
	local parts = MeleeModels.build(id, SCALE)
	for _, built in parts do
		built.part.Anchored = true
		built.part.CFrame = CFrame.new(from) * built.rest
		built.part.Parent = model
	end
	model.Parent = Effects.folder()
	table.insert(
		thrown,
		{ parts = parts, model = model, at = from, velocity = velocity, age = 0, owner = character }
	)
end

local function splash(at: Vector3)
	local piece = Instance.new("Part")
	piece.Size = Vector3.new(0.6, 0.6, 0.6)
	piece.CFrame = CFrame.new(at)
	piece.Color = BOTTLE_GREEN
	piece.Material = Enum.Material.Glass
	Chunks.throw(piece, SPLINTERS)
	piece:Destroy()
end

-- A swing by `character`; the player's own starts at once, without the server.
function MeleeWorld.swing(character: Model, id: string, action: string)
	local bearer = bearers[character]
	if bearer then
		bearer.swings += 1
		bearer.move = if action == "Throw" then "Throw" else MeleeMotion.moveFor(id, bearer.swings)
		bearer.startedAt = os.clock()
	end
end

local function bodyOf(character: Model?): Vector3?
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function onFx(kind: unknown, rawCharacter: unknown, id: unknown, first: unknown, second: unknown)
	local item = Melee.get(id)
	if not item then
		return
	end
	local character = if typeof(rawCharacter) == "Instance" and rawCharacter:IsA("Model")
		then rawCharacter
		else nil
	local mine = character ~= nil and character == Players.LocalPlayer.Character
	if kind == "Swing" then
		if character and not mine and typeof(first) == "string" then
			MeleeWorld.swing(character, item.id, first)
			AudioController.prop(`Swing{item.sound}`, bodyOf(character))
		end
	elseif kind == "Grab" then
		AudioController.prop(`Grab{item.made}`, if mine then nil else bodyOf(character))
	elseif typeof(first) ~= "Vector3" then
		return
	elseif kind == "Throw" and typeof(second) == "Vector3" then
		throw(character, item.id, first, second)
	elseif kind == "Hit" then
		AudioController.prop(`Hit{item.sound}`, first)
		Effects.impact(first, Vector3.yAxis, true, Enum.Material.Fabric)
		if item.uses == 1 then
			splash(first)
		end
	elseif kind == "Wall" or kind == "Land" then
		if kind == "Land" then
			catch(character)
			if second == true then
				return -- it struck a soldier: "Hit" has shown and sounded that
			end
		end
		AudioController.prop(`Wall{item.sound}`, first)
		if item.uses == 1 then
			splash(first)
		end
	end
end

function MeleeWorld.start()
	local function onPlayer(player: Player)
		if player.Character then
			watch(player.Character)
		end
		player.CharacterAdded:Connect(watch)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Remotes.event("MeleeFx").OnClientEvent:Connect(onFx)
	RunService.PreAnimation:Connect(animate)
	RunService.PreRender:Connect(fly)
end

return MeleeWorld
