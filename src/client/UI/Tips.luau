--!strict
-- Short tips during a new player's first matches (up to level 2): what the
-- controls are, one at a time, worded for the keyboard, gamepad or touch
-- screen they are using. Shown once per visit, low on the screen, and only
-- while the player is alive and playing.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Lobby = require(script.Parent.Lobby)
local UiKit = require(script.Parent.UiKit)

local Tips = {}

local LAST_LEVEL = 2
local FIRST_DELAY = 2
local SHOW_SECONDS = 6
local GAP_SECONDS = 1.5

type Tip = { keyboard: string, gamepad: string, touch: string }

local TIPS: { Tip } = {
	{
		keyboard = "<b>WASD</b> move, hold <b>SHIFT</b> to sprint",
		gamepad = "<b>LEFT STICK</b> move, press it in to sprint",
		touch = "<b>LEFT THUMB</b> moves, tap <b>RUN</b> to sprint",
	},
	{
		keyboard = "Hold <b>RIGHT MOUSE</b> to aim, <b>LEFT MOUSE</b> to fire",
		gamepad = "Hold <b>LT</b> to aim, <b>RT</b> to fire",
		touch = "Tap <b>AIM</b>, hold <b>FIRE</b> and drag to follow a target",
	},
	{
		keyboard = "Enemies have a <b>red outline</b>. Aim for the head.",
		gamepad = "Enemies have a <b>red outline</b>. Aim for the head.",
		touch = "Enemies have a <b>red outline</b>. Aim for the head.",
	},
	{
		keyboard = "<b>R</b> reload, <b>1 / 2</b> switch weapon",
		gamepad = "<b>X</b> reload, <b>Y</b> switch weapon",
		touch = "<b>RELOAD</b> and <b>SWAP</b> are next to FIRE",
	},
	{
		keyboard = "<b>C</b> crouch, press it while sprinting to slide",
		gamepad = "<b>B</b> crouch, press it while sprinting to slide",
		touch = "Tap <b>CROUCH</b> while running to slide",
	},
	{
		keyboard = "<b>E</b> picks up a knife, stick or bottle, <b>F</b> swaps it with your gun",
		gamepad = "<b>D-PAD DOWN</b> picks up a knife, stick or bottle, <b>LEFT</b> swaps it with your gun",
		touch = "Stand by a knife, stick or bottle and tap <b>Pick up</b>, <b>ITEM</b> swaps it with your gun",
	},
	{
		keyboard = "<b>RIGHT MOUSE</b> throws what you picked up at an enemy",
		gamepad = "<b>LT</b> throws what you picked up at an enemy",
		touch = "Tap <b>THROW</b> to throw what you picked up at an enemy",
	},
	{
		keyboard = "<b>B</b> change guns, <b>TAB</b> scores, <b>M</b> menu",
		gamepad = "Hurt? Get behind something: health comes back after 5 seconds",
		touch = "<b>LOADOUT</b>, top left, changes your guns",
	},
}

local player = Players.LocalPlayer
local label: TextLabel

local function wording(tip: Tip): string
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		return tip.touch
	elseif preferred == Enum.PreferredInput.Gamepad then
		return tip.gamepad
	end
	return tip.keyboard
end

local function playing(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return Lobby.state() == "Playing" and not UiKit.menuOpen() and humanoid ~= nil and humanoid.Health > 0
end

-- On a touch screen the lower half is under the player's thumbs.
local function place()
	local touch = UiKit.touch()
	label.Size = UDim2.fromOffset(if touch then 420 else 560, 34)
	label.Position = UDim2.new(0.5, if touch then -210 else -280, if touch then 0.3 else 0.72, 0)
end

local function run()
	for _, tip in TIPS do
		local shown = 0
		while shown < SHOW_SECONDS do
			local visible = playing()
			place()
			label.Visible = visible
			label.Text = wording(tip)
			shown += if visible then 0.25 else 0
			task.wait(0.25)
		end
		label.Visible = false
		task.wait(GAP_SECONDS)
	end
end

function Tips.start()
	local gui = UiKit.screen("Tips", 4)
	label = UiKit.text(gui, "Tip", UDim2.fromOffset(560, 34), UDim2.new(0.5, -280, 0.72, 0), 18)
	label.BackgroundColor3 = Color3.fromRGB(10, 12, 14)
	label.BackgroundTransparency = 0.4
	label.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label
	task.spawn(function()
		while not playing() do
			task.wait(0.5)
		end
		task.wait(FIRST_DELAY)
		local level = player:GetAttribute("Level")
		if typeof(level) ~= "number" or level <= LAST_LEVEL then
			run()
		end
	end)
end

return Tips
