--!strict
-- The map vote between matches (GDD, One match: map vote from three choices).
-- The server sends the choices; clicking one sends its number. Live counts
-- come from the Vote1..Vote3 attributes on the match folder.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)

local MapVote = {}

local MAX_CHOICES = 3

local gui: ScreenGui
local panel: Frame
local timerLabel: TextLabel
local buttons: { TextButton } = {}
local names: { string } = {}
local endsAt = 0
local myChoice: number? = nil

local function refresh(match: Folder?)
	timerLabel.Text = `Next map in {math.max(0, math.ceil(endsAt - UiKit.now()))}`
	for index, button in buttons do
		local count = if match then match:GetAttribute(`Vote{index}`) else nil
		local mark = if myChoice == index then "✓ " else ""
		button.Text =
			`{mark}{UiKit.escape(names[index] or "")}   ({if typeof(count) == "number" then count else 0})`
	end
end

local function open(choices: unknown, closesAt: unknown)
	if typeof(choices) ~= "table" then
		return
	end
	for _, button in buttons do
		button:Destroy()
	end
	table.clear(buttons)
	table.clear(names)
	myChoice = nil
	endsAt = if typeof(closesAt) == "number" then closesAt else UiKit.now()
	local remote = Remotes.event("MapVote")
	for index, choice in choices :: { any } do
		if index > MAX_CHOICES or typeof(choice) ~= "table" or typeof(choice.name) ~= "string" then
			continue
		end
		names[index] = choice.name
		local button = UiKit.button(
			panel,
			`Choice{index}`,
			UDim2.new(1, -32, 0, 40),
			UDim2.fromOffset(16, 56 + (index - 1) * 48),
			function()
				myChoice = index
				remote:FireServer(index)
			end
		)
		buttons[index] = button
	end
	gui.Enabled = true
end

function MapVote.start()
	gui = UiKit.menuScreen("MapVote", 31)
	gui.Enabled = false
	panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(420, 220), UDim2.fromScale(0.5, 0.45))
	local title = UiKit.text(panel, "Title", UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 10), 22)
	title.Text = "<b>VOTE FOR THE NEXT MAP</b>"
	timerLabel = UiKit.text(panel, "Timer", UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 1, -28), 15)
	timerLabel.TextColor3 = UiKit.MUTED
	Remotes.event("MapVote").OnClientEvent:Connect(open)
	task.spawn(function()
		local match = UiKit.matchFolder()
		if not match then
			return
		end
		match:GetAttributeChangedSignal("Phase"):Connect(function()
			if match:GetAttribute("Phase") ~= "Vote" then
				gui.Enabled = false
			end
		end)
		RunService.RenderStepped:Connect(function()
			if gui.Enabled then
				refresh(match)
			end
		end)
	end)
end

return MapVote
