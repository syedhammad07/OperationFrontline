--!strict
-- What the player can do right here: "E  Pick up Combat knife", "E  Open
-- Door", under the crosshair. Roblox's own prompt floats over the object, and
-- an object at the player's feet is half off the screen behind the gun. On a
-- touch screen it is a button to tap.

local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent.UiKit)

local PromptHud = {}

local HEIGHT, TOUCH_HEIGHT = 34, 46
local MARGIN = 14
local DOWN = 0.62 -- of the screen: between the crosshair and the tips
local ACROSS, TOUCH_ACROSS = 0.5, 0.42 -- on a small phone SWAP is just right of the middle
local GAMEPAD_NAMES: { [Enum.KeyCode]: string } = { [Enum.KeyCode.DPadDown] = "D-PAD DOWN" }

local button: TextButton
local shown: ProximityPrompt?
local wording: RBXScriptConnection?

local function key(prompt: ProximityPrompt): string?
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return nil
	elseif preferred == Enum.PreferredInput.Gamepad then
		return GAMEPAD_NAMES[prompt.GamepadKeyCode] or prompt.GamepadKeyCode.Name
	end
	return prompt.KeyboardKeyCode.Name
end

local function draw()
	local prompt = shown
	button.Visible = prompt ~= nil
	if not prompt then
		return
	end
	local press = key(prompt)
	local what = `{UiKit.escape(prompt.ActionText)} {UiKit.escape(prompt.ObjectText:lower())}`
	button.Text = if press
		then `<font color="#{UiKit.ACCENT:ToHex()}"><b>{press}</b></font>  {what}`
		else what
	button.Active = press == nil -- a mouse click there is still a shot
	button.Interactable = press == nil
	button.Size = UDim2.fromOffset(0, if press then HEIGHT else TOUCH_HEIGHT)
	button.Position = UDim2.fromScale(if press then ACROSS else TOUCH_ACROSS, DOWN)
end

local function show(prompt: ProximityPrompt)
	shown = prompt
	if wording then
		wording:Disconnect()
	end
	wording = prompt:GetPropertyChangedSignal("ActionText"):Connect(draw)
	draw()
end

local function hide(prompt: ProximityPrompt)
	if shown ~= prompt then
		return
	end
	shown = nil
	if wording then
		wording:Disconnect()
		wording = nil
	end
	draw()
end

local function build()
	local gui = UiKit.screen("Prompt", 7) -- over the touch buttons
	button = Instance.new("TextButton")
	button.Name = "Prompt"
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.AutomaticSize = Enum.AutomaticSize.X
	button.AutoButtonColor = false
	button.BackgroundColor3 = UiKit.PANEL
	button.BackgroundTransparency = 0.25
	button.BorderSizePixel = 0
	button.Font = UiKit.FONT
	button.RichText = true
	button.TextSize = 18
	button.TextColor3 = UiKit.TEXT
	button.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = button
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, MARGIN), UDim.new(0, MARGIN)
	padding.Parent = button
	button.Parent = gui
end

function PromptHud.start()
	build()
	button.Activated:Connect(function()
		local prompt = shown
		if prompt then
			prompt:InputHoldBegin()
			prompt:InputHoldEnd()
		end
	end)
	ProximityPromptService.PromptShown:Connect(show)
	ProximityPromptService.PromptHidden:Connect(hide)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(draw)
	UiKit.onTheme(draw)
end

return PromptHud
