--!strict
-- Turns keyboard, mouse and controller input into one snapshot per frame.
-- Presses are "edges": true for exactly one poll after the key goes down.
-- Crouch is a toggle (pressing sprint stands the player up). Jump is sunk here so
-- Roblox's default jump cannot bypass the movement code's jump cooldown.
-- On touch screens the default stick and jump button remain; UI/TouchControls
-- draws the other buttons and reports them through touch().

local ContextActionService = game:GetService("ContextActionService")

local InputController = {}

export type SlotRequest = "Primary" | "Secondary" | "Toggle"

export type Frame = {
	sprintHeld: boolean,
	sprintPressed: boolean,
	crouchActive: boolean,
	crouchPressed: boolean,
	jumpPressed: boolean,
	slotRequest: SlotRequest?,
	fireHeld: boolean,
	firePressed: boolean,
	aimHeld: boolean,
	reloadPressed: boolean,
	fireModePressed: boolean,
	meleePressed: boolean, -- swap between the gun and what was picked up
	dropPressed: boolean,
}

-- Above Roblox's default bindings, so our handlers see input first.
local PRIORITY = Enum.ContextActionPriority.High.Value
-- Trackpads and free-spinning wheels send many wheel events per gesture; only
-- the first in this window switches weapon (M1 review finding).
local WHEEL_COOLDOWN_SECONDS = 0.3

type Held = { held: boolean, pressed: boolean }

local sprint: Held = { held = false, pressed = false }
local fire: Held = { held = false, pressed = false }
local aim: Held = { held = false, pressed = false }
local crouchToggled = false
local crouchPressed = false
local jumpPressed = false
local reloadPressed = false
local fireModePressed = false
local meleePressed = false
local dropPressed = false
local slotRequest: SlotRequest? = nil
local lastWheelAt = -math.huge

local function isBegin(state: Enum.UserInputState): boolean
	return state == Enum.UserInputState.Begin
end

local function isEnd(state: Enum.UserInputState): boolean
	return state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel
end

local function trackHeld(button: Held, state: Enum.UserInputState)
	if isBegin(state) then
		button.held = true
		button.pressed = true
	elseif isEnd(state) then
		button.held = false
	end
end

local function onSprint(_: string, state: Enum.UserInputState, _: InputObject): Enum.ContextActionResult
	trackHeld(sprint, state)
	if isBegin(state) then
		crouchToggled = false
	end
	return Enum.ContextActionResult.Sink
end

local function onCrouch(_: string, state: Enum.UserInputState, _: InputObject): Enum.ContextActionResult
	if isBegin(state) then
		crouchToggled = not crouchToggled
		crouchPressed = true
	end
	return Enum.ContextActionResult.Sink
end

local function onJump(_: string, state: Enum.UserInputState, _: InputObject): Enum.ContextActionResult
	if isBegin(state) then
		jumpPressed = true
	end
	return Enum.ContextActionResult.Sink
end

local function onFire(_: string, state: Enum.UserInputState, _: InputObject): Enum.ContextActionResult
	trackHeld(fire, state)
	return Enum.ContextActionResult.Sink
end

local function onAim(_: string, state: Enum.UserInputState, _: InputObject): Enum.ContextActionResult
	trackHeld(aim, state)
	return Enum.ContextActionResult.Sink
end

local function onPress(
	actionName: string,
	state: Enum.UserInputState,
	_: InputObject
): Enum.ContextActionResult
	if isBegin(state) then
		if actionName == "OF_Reload" then
			reloadPressed = true
		elseif actionName == "OF_FireMode" then
			fireModePressed = true
		elseif actionName == "OF_Melee" then
			meleePressed = true
		elseif actionName == "OF_Drop" then
			dropPressed = true
		end
	end
	return Enum.ContextActionResult.Sink
end

local function onSlot(
	actionName: string,
	state: Enum.UserInputState,
	input: InputObject
): Enum.ContextActionResult
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		local now = os.clock()
		if now - lastWheelAt >= WHEEL_COOLDOWN_SECONDS then
			slotRequest = "Toggle"
		end
		lastWheelAt = now
	elseif isBegin(state) then
		if actionName == "OF_SlotPrimary" then
			slotRequest = "Primary"
		elseif actionName == "OF_SlotSecondary" then
			slotRequest = "Secondary"
		else
			slotRequest = "Toggle"
		end
	end
	return Enum.ContextActionResult.Sink
end

type Handler = (string, Enum.UserInputState, InputObject) -> Enum.ContextActionResult

local BINDINGS: { { name: string, handler: Handler, inputs: { Enum.KeyCode | Enum.UserInputType } } } = {
	{ name = "OF_Sprint", handler = onSprint, inputs = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 } },
	{
		name = "OF_Crouch",
		handler = onCrouch,
		inputs = { Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB },
	},
	{ name = "OF_Jump", handler = onJump, inputs = { Enum.KeyCode.Space, Enum.KeyCode.ButtonA } },
	{
		name = "OF_Fire",
		handler = onFire,
		inputs = { Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2 },
	},
	{ name = "OF_Aim", handler = onAim, inputs = { Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonL2 } },
	{ name = "OF_Reload", handler = onPress, inputs = { Enum.KeyCode.R, Enum.KeyCode.ButtonX } },
	{ name = "OF_FireMode", handler = onPress, inputs = { Enum.KeyCode.V, Enum.KeyCode.DPadUp } },
	{ name = "OF_Melee", handler = onPress, inputs = { Enum.KeyCode.F, Enum.KeyCode.DPadLeft } },
	{ name = "OF_Drop", handler = onPress, inputs = { Enum.KeyCode.G, Enum.KeyCode.DPadRight } },
	{ name = "OF_SlotPrimary", handler = onSlot, inputs = { Enum.KeyCode.One } },
	{ name = "OF_SlotSecondary", handler = onSlot, inputs = { Enum.KeyCode.Two } },
	{
		name = "OF_SlotToggle",
		handler = onSlot,
		inputs = { Enum.KeyCode.ButtonY, Enum.UserInputType.MouseWheel },
	},
}

-- Touch: aiming and running are switches, because a thumb cannot hold a button
-- and look round at the same time. Shooting, aiming or reloading stops a run.
local touchAim = false
local touchRun = false

export type TouchAction = "Fire" | "Aim" | "Reload" | "Crouch" | "Switch" | "Run" | "Item" | "Drop"

function InputController.touch(action: TouchAction, down: boolean)
	local state = if down then Enum.UserInputState.Begin else Enum.UserInputState.End
	if action == "Fire" then
		trackHeld(fire, state)
		touchRun = touchRun and not down
	elseif not down then
		return
	elseif action == "Aim" then
		touchAim = not touchAim
		touchRun = false
	elseif action == "Reload" then
		reloadPressed = true
		touchRun = false
	elseif action == "Crouch" then
		crouchToggled = not crouchToggled
		crouchPressed = true
	elseif action == "Switch" then
		slotRequest = "Toggle"
	elseif action == "Item" then
		meleePressed = true
	elseif action == "Drop" then
		dropPressed = true
	elseif action == "Run" then
		touchRun = not touchRun
		touchAim = false
		sprint.pressed = touchRun
		if touchRun then
			crouchToggled = false
		end
	end
end

-- One tap of AIM throws a bottle; it does not leave the gun aimed after.
function InputController.releaseAim()
	touchAim = false
end

function InputController.touchAiming(): boolean
	return touchAim
end

function InputController.touchRunning(): boolean
	return touchRun
end

-- Lets go of everything the touch buttons were holding.
function InputController.releaseTouch()
	if touchAim or touchRun or fire.held then
		fire.held = false
	end
	touchAim, touchRun = false, false
end

function InputController.start()
	for _, binding in BINDINGS do
		ContextActionService:BindActionAtPriority(
			binding.name,
			binding.handler,
			false,
			PRIORITY,
			table.unpack(binding.inputs)
		)
	end
end

-- Returns this frame's input and clears the one-frame presses.
function InputController.poll(): Frame
	local frame: Frame = {
		sprintHeld = sprint.held or touchRun,
		sprintPressed = sprint.pressed,
		crouchActive = crouchToggled,
		crouchPressed = crouchPressed,
		jumpPressed = jumpPressed,
		slotRequest = slotRequest,
		fireHeld = fire.held,
		firePressed = fire.pressed,
		aimHeld = aim.held or touchAim,
		reloadPressed = reloadPressed,
		fireModePressed = fireModePressed,
		meleePressed = meleePressed,
		dropPressed = dropPressed,
	}
	sprint.pressed = false
	fire.pressed = false
	aim.pressed = false
	crouchPressed = false
	jumpPressed = false
	reloadPressed = false
	fireModePressed = false
	meleePressed = false
	dropPressed = false
	slotRequest = nil
	return frame
end

return InputController
