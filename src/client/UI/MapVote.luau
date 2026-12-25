--!strict
-- The map vote between matches (GDD, One match: map vote from three choices).
-- The server sends the choices; clicking one sends its number. Live counts
-- come from the Vote1..Vote3 attributes on the match folder.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)
local WeaponPicker = require(script.Parent.WeaponPicker)

local MapVote = {}

local MAX_CHOICES = 3
local CARD = Vector2.new(236, 148)
local GAP = 12

type Choice = { button: TextButton, outline: UIStroke, votes: TextLabel, fill: Frame }

local gui: ScreenGui
local panel: Frame
local timerLabel: TextLabel
local choices: { [number]: Choice } = {}
local endsAt = 0
local myChoice: number? = nil

local function refresh(match: Folder?)
	timerLabel.Text = `Next match in {math.max(0, math.ceil(endsAt - UiKit.now()))}`
	local counts, total = {}, 0
	for index in choices do
		local count = if match then match:GetAttribute(`Vote{index}`) else nil
		counts[index] = if typeof(count) == "number" then count else 0
		total += counts[index]
	end
	for index, choice in choices do
		local count = counts[index]
		choice.outline.Enabled = myChoice == index
		choice.votes.Text = if count == 1 then "1 vote" else `{count} votes`
		choice.fill.Size = UDim2.fromScale(if total > 0 then count / total else 0, 1)
	end
end

local function buildChoice(index: number, name: string, mode: string, onClick: () -> ()): Choice
	local button = UiKit.button(
		panel,
		`Choice{index}`,
		UDim2.fromOffset(CARD.X, CARD.Y),
		UDim2.fromOffset(GAP + (index - 1) * (CARD.X + GAP), 52),
		onClick
	)
	button.Text = ""
	button.BackgroundColor3 = UiKit.CARD
	local function text(label: string, y: number, height: number, size: number): TextLabel
		return UiKit.text(
			button,
			label,
			UDim2.new(1, -28, 0, height),
			UDim2.fromOffset(14, y),
			size,
			Enum.TextXAlignment.Left
		)
	end
	local title = text("Map", 12, 34, 28)
	title.Font = UiKit.FONT_DISPLAY
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Text = UiKit.escape(name)
	local detail = text("Mode", 48, 40, 15)
	detail.TextColor3 = UiKit.MUTED
	detail.TextWrapped = true
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.Text = UiKit.escape(mode)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Color3.fromRGB(58, 62, 68)
	track.Position = UDim2.new(0, 14, 1, -16)
	track.Size = UDim2.new(1, -28, 0, 5)
	track.Parent = button
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	UiKit.accented(fill, "BackgroundColor3")
	return {
		button = button,
		outline = UiKit.outline(button),
		votes = text("Votes", CARD.Y - 42, 20, 15),
		fill = fill,
	}
end

local function open(offered: unknown, closesAt: unknown)
	if typeof(offered) ~= "table" then
		return
	end
	for _, choice in choices do
		choice.button:Destroy()
	end
	table.clear(choices)
	WeaponPicker.setOpen(false) -- one menu at a time (B-13)
	myChoice = nil
	endsAt = if typeof(closesAt) == "number" then closesAt else UiKit.now()
	local remote = Remotes.event("MapVote")
	for index, choice in offered :: { any } do
		if index > MAX_CHOICES or typeof(choice) ~= "table" or typeof(choice.name) ~= "string" then
			continue
		end
		local mode = if typeof(choice.mode) == "string" then choice.mode else ""
		choices[index] = buildChoice(index, choice.name, mode, function()
			myChoice = index
			remote:FireServer(index)
		end)
	end
	gui.Enabled = true
end

function MapVote.start()
	gui = UiKit.menuScreen("MapVote", 31)
	gui.Enabled = false
	local width = GAP + MAX_CHOICES * (CARD.X + GAP)
	panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(width, 52 + CARD.Y + GAP), UDim2.fromScale(0.5, 0.45))
	panel.BackgroundTransparency = UiKit.SOLID
	UiKit.fit(panel, width + 40, 300)
	local title = UiKit.text(
		panel,
		"Title",
		UDim2.new(1, -2 * GAP, 0, 32),
		UDim2.fromOffset(GAP, 10),
		24,
		Enum.TextXAlignment.Left
	)
	title.Font = UiKit.FONT_DISPLAY
	title.Text = "Vote for the next match"
	timerLabel = UiKit.text(
		panel,
		"Timer",
		UDim2.new(1, -2 * GAP, 0, 32),
		UDim2.fromOffset(GAP, 10),
		15,
		Enum.TextXAlignment.Right
	)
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
