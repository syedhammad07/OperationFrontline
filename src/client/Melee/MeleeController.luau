--!strict
-- The player's own knife, stick or bottle. The server owns what they carry
-- (attributes on the character); this turns keys into swings, throws and
-- drops, keeps the gun quiet while something else is in hand, and shows it at
-- once. F (or the gamepad's left D-pad) swaps between it and the gun, the aim
-- button throws it (a setting turns that off), G (right D-pad) drops it, and
-- choosing a gun puts it away.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local AudioController = require(Client.Audio.AudioController)
local CameraController = require(Client.Camera.CameraController)
local Hud = require(Client.UI.Hud)
local InputController = require(Client.Input.InputController)
local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local MeleeMotion = require(ReplicatedStorage.Shared.Combat.MeleeMotion)
local Reach = require(Client.Effects.Reach)
local MeleeView = require(script.Parent.MeleeView)
local MeleeWorld = require(script.Parent.MeleeWorld)
local MovementController = require(Client.Movement.MovementController)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local SettingsClient = require(Client.Settings.SettingsClient)
local ThirdPerson = require(Client.Camera.ThirdPerson)

local MeleeController = {}

local player = Players.LocalPlayer
local out = false -- in hand, as this client has it
local drawnAt = -math.huge
local swungAt = -math.huge
local move: string? = nil
local swings = 0
local aimBefore = false
local shown: Melee.Item? = nil -- kept until the arm has gone down again
local raised = 0
local remote: RemoteEvent? = nil

local function send(action: string, direction: Vector3?)
	if remote then
		remote:FireServer(action, direction)
	end
end

local function carried(): (Melee.Item?, number?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	local uses = character:GetAttribute(Melee.ATTRIBUTES.USES)
	return Melee.get(character:GetAttribute(Melee.ATTRIBUTES.ITEM)),
		if typeof(uses) == "number" then uses else nil
end

local function setOut(value: boolean)
	if out == value then
		return
	end
	out = value
	if value then
		drawnAt = os.clock()
		move = nil
	end
end

local function busy(item: Melee.Item): boolean
	local t = os.clock()
	return t < swungAt + item.cooldown or t < drawnAt + Melee.DRAW_SECONDS
end

-- Whether the aim button throws what is in hand.
function MeleeController.canThrow(): boolean
	return out and SettingsClient.get().throwItems
end

local function attack(item: Melee.Item, action: string)
	local camera, character = Workspace.CurrentCamera, player.Character
	if busy(item) or not camera or not character then
		return
	end
	swungAt = os.clock()
	swings += 1
	move = if action == "Throw" then "Throw" else MeleeMotion.moveFor(item.id, swings)
	send(action, ThirdPerson.aim(camera).LookVector)
	MeleeWorld.swing(character, item.id, action)
	AudioController.prop(`Swing{item.sound}`)
end

-- Takes from this frame's input what is meant for the item in hand, and
-- returns the rest for the gun.
function MeleeController.update(frame: InputController.Frame): InputController.Frame
	local item = carried()
	if not item then
		setOut(false)
		aimBefore = frame.aimHeld
		return frame
	end
	if frame.meleePressed then
		setOut(not out)
		send(if out then "Draw" else "Stow")
	end
	if out and frame.slotRequest then
		-- The wheel goes back to the gun it left; a number picks that gun.
		setOut(false)
		send("Stow")
		local rest = table.clone(frame)
		rest.slotRequest = if frame.slotRequest == "Toggle" then nil else frame.slotRequest
		return rest
	end
	if frame.dropPressed then
		send("Drop")
		AudioController.prop(`Drop{item.made}`)
	end
	local aimPressed = frame.aimHeld and not aimBefore
	aimBefore = frame.aimHeld
	if not out then
		return frame
	end
	-- Also for a gun aimed by touch before the pickup, or the first tap would
	-- only lower it.
	InputController.releaseAim()
	if aimPressed and MeleeController.canThrow() then
		attack(item, "Throw")
	elseif frame.firePressed or frame.fireHeld then
		attack(item, "Swing")
	end
	local rest = table.clone(frame)
	rest.fireHeld, rest.firePressed, rest.aimHeld = false, false, false
	rest.reloadPressed, rest.fireModePressed, rest.slotRequest = false, false, nil
	return rest
end

-- Whether the gun is out of the player's hands.
function MeleeController.isOut(): boolean
	return out
end

-- Prompts to pick things up belong to a soldier on the field, not to a menu.
function MeleeController.setPrompts(enabled: boolean)
	if ProximityPromptService.Enabled ~= enabled then
		ProximityPromptService.Enabled = enabled
	end
end

local function hints(): string
	local preferred = UserInputService.PreferredInput
	local throws = MeleeController.canThrow()
	if preferred == Enum.PreferredInput.Touch then
		return if throws then "Tap THROW to throw it" else "Tap ITEM for your gun"
	elseif preferred == Enum.PreferredInput.Gamepad then
		return if throws then "LT throw, D-pad left for your gun" else "D-pad left for your gun"
	end
	return if throws then "Right mouse throw, F gun, G drop" else "F gun, G drop"
end

-- What the ammunition corner says while the item is in hand; nil for the gun.
function MeleeController.hud(): Hud.Held?
	local item, uses = carried()
	if not item or not out then
		return nil
	end
	return { name = item.displayName, uses = uses, hint = hints() }
end

local function render(dt: number)
	local item = carried()
	if item and out then
		shown = item
	end
	local wanted = if item and out then 1 else 0
	local step = dt / Melee.DRAW_SECONDS
	raised = math.clamp(raised + (if wanted > raised then step else -step), 0, 1)
	local current = shown
	if not current or (raised <= 0 and wanted == 0) then
		shown = nil
		MeleeView.hide()
		return
	end
	local progress = (os.clock() - swungAt) / current.cooldown
	local throwing = move == "Throw" and progress < 1
	local phase, amount, dip = CameraController.bob()
	local stance = MovementController.stance()
	MeleeView.update(dt, {
		id = current.id,
		raised = math.min(raised, Reach.raised()),
		pose = MeleeMotion.pose(move or "", if move then progress else 1),
		thrown = item == nil or (throwing and progress * current.cooldown >= current.windup),
		bobPhase = phase,
		bobAmount = amount,
		dip = dip,
		sprinting = stance == "Sprint" or stance == "TacticalSprint",
		hidden = ThirdPerson.active(),
	})
end

-- The server has the last word on what is in hand (a pickup draws it).
local function watch(character: Model)
	out, move, raised, shown = false, nil, 0, nil
	character:GetAttributeChangedSignal(Melee.ATTRIBUTES.ITEM):Connect(function()
		setOut(character:GetAttribute(Melee.ATTRIBUTES.OUT) == true)
	end)
	character:GetAttributeChangedSignal(Melee.ATTRIBUTES.OUT):Connect(function()
		if character:GetAttribute(Melee.ATTRIBUTES.OUT) == true and drawnAt < os.clock() - 1 then
			setOut(true)
		end
	end)
end

function MeleeController.start()
	remote = Remotes.event("Melee")
	MeleeWorld.start()
	if player.Character then
		watch(player.Character)
	end
	player.CharacterAdded:Connect(watch)
	RunService:BindToRenderStep("OF_MeleeView", Enum.RenderPriority.Camera.Value + 2, render)
end

return MeleeController
