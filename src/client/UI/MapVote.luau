--!strict
-- The group vote for the next map, between matches. Every map is on offer; the
-- one with the most votes is played next, and the vote closes early once
-- everyone has voted. The server sends the choices; clicking one sends its
-- number. Live counts come from the Vote1..Vote<n> attributes on the match folder.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Passport = require(ReplicatedStorage.Shared.Progression.Passport)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)

local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local UiKit = require(script.Parent.UiKit)
local WeaponPicker = require(script.Parent.WeaponPicker)

local MapVote = {}

local CARD = Vector2.new(178, 104)
local GAP = 10
local COLUMNS = 5
local CARDS_Y = 72
local LATE_SECONDS = 2 -- past the end, a vote that never closed is put away
local TRACK = Color3.fromRGB(58, 62, 68)

type Choice = { button: TextButton, outline: UIStroke, votes: TextLabel, fill: Frame }
type Offer = { id: string, name: string, time: string, mode: string }

local gui: ScreenGui
local panel: Frame
local timerLabel: TextLabel
local turnoutLabel: TextLabel
local choices: { [number]: Choice } = {}
local endsAt = 0
local myChoice: number? = nil

local function countsFrom(match: Folder): ({ [number]: number }, number, number)
	local counts, total, most = {}, 0, 0
	for index in choices do
		local value = match:GetAttribute(`Vote{index}`)
		local count = if typeof(value) == "number" then value else 0
		counts[index] = count
		total += count
		most = math.max(most, count)
	end
	return counts, total, most
end

local function refresh(match: Folder)
	local phaseEnds = match:GetAttribute("PhaseEndsAt")
	if match:GetAttribute("Phase") == "Vote" and typeof(phaseEnds) == "number" then
		endsAt = phaseEnds -- brought forward once everyone has voted
	elseif UiKit.now() > endsAt + LATE_SECONDS then
		gui.Enabled = false
		return
	end
	timerLabel.Text = `Next match in {math.max(0, math.ceil(endsAt - UiKit.now()))}`
	local counts, total, most = countsFrom(match)
	local players = math.max(total, #Players:GetPlayers())
	turnoutLabel.Text = if total >= players
		then "Everyone has voted. Most votes wins."
		else `{total} of {players} {if players == 1 then "player has" else "players have"} voted. Most votes wins.`
	for index, choice in choices do
		local count = counts[index]
		choice.outline.Enabled = myChoice == index
		choice.votes.Text = if count == 1 then "1 vote" else `{count} votes`
		choice.votes.TextColor3 = if count > 0 and count == most then UiKit.ACCENT else UiKit.TEXT
		choice.fill.Size = UDim2.fromScale(if total > 0 then count / total else 0, 1)
	end
end

-- "Cairo, evening"; the Kill House stands in no city and under a roof.
local function whereText(offer: Offer): string
	local city = Passport.get(offer.id)
	local place = if city then city.city else "Training hall"
	return if offer.time == "" then place else `{place}, {string.lower(offer.time)}`
end

local function stampText(offer: Offer): string
	if not Passport.get(offer.id) then
		return ""
	end
	local count = ProfileClient.get().stamps[offer.id] or 0
	return if count == 0 then "No stamp yet" elseif count == 1 then "1 stamp" else `{count} stamps`
end

local function voteBar(button: TextButton): Frame
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = TRACK
	track.Position = UDim2.new(0, 10, 1, -11)
	track.Size = UDim2.new(1, -20, 0, 4)
	track.Parent = button
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	UiKit.accented(fill, "BackgroundColor3")
	return fill
end

local function buildChoice(index: number, offer: Offer, onClick: () -> ()): Choice
	local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
	local button = UiKit.button(
		panel,
		`Choice{index}`,
		UDim2.fromOffset(CARD.X, CARD.Y),
		UDim2.fromOffset(GAP + column * (CARD.X + GAP), CARDS_Y + row * (CARD.Y + GAP)),
		onClick
	)
	button.Text = ""
	button.BackgroundColor3 = UiKit.CARD
	local function line(name: string, y: number, height: number, size: number, text: string): TextLabel
		local label = UiKit.text(
			button,
			name,
			UDim2.new(1, -20, 0, height),
			UDim2.fromOffset(10, y),
			size,
			Enum.TextXAlignment.Left
		)
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Text = UiKit.escape(text)
		return label
	end
	line("Map", 6, 26, 21, offer.name).Font = UiKit.FONT_DISPLAY
	line("Where", 32, 17, 14, whereText(offer))
	line("Mode", 49, 17, 14, offer.mode).TextColor3 = UiKit.MUTED
	local stamp = line("Stamp", 72, 17, 13, stampText(offer))
	stamp.TextXAlignment = Enum.TextXAlignment.Right
	stamp.TextColor3 = UiKit.MUTED
	return {
		button = button,
		outline = UiKit.outline(button),
		votes = line("Votes", 72, 17, 14, ""),
		fill = voteBar(button),
	}
end

local function readOffer(raw: unknown): Offer?
	if typeof(raw) ~= "table" then
		return nil
	end
	local data = raw :: { [string]: unknown }
	local id, name = data.id, data.name
	if typeof(id) ~= "string" or typeof(name) ~= "string" then
		return nil
	end
	return {
		id = id,
		name = name,
		time = if typeof(data.time) == "string" then data.time else "",
		mode = if typeof(data.mode) == "string" then data.mode else "",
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
	local shown = 0
	for index, raw in offered :: { unknown } do
		local offer = readOffer(raw)
		if index > Validate.MAX_VOTE_CHOICES or not offer then
			continue
		end
		shown = index
		choices[index] = buildChoice(index, offer, function()
			myChoice = index
			remote:FireServer(index)
		end)
	end
	local rows = math.ceil(shown / COLUMNS)
	panel.Size = UDim2.fromOffset(panel.Size.X.Offset, CARDS_Y + rows * (CARD.Y + GAP))
	gui.Enabled = true
end

local function headerText(name: string, y: number, height: number, size: number, align: Enum.TextXAlignment)
	return UiKit.text(
		panel,
		name,
		UDim2.new(1, -2 * GAP - 4, 0, height),
		UDim2.fromOffset(GAP + 2, y),
		size,
		align
	)
end

function MapVote.start()
	gui = UiKit.menuScreen("MapVote", 31)
	gui.Enabled = false
	local width = GAP + COLUMNS * (CARD.X + GAP)
	local height = CARDS_Y + math.ceil(Validate.MAX_VOTE_CHOICES / COLUMNS) * (CARD.Y + GAP)
	panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(width, height), UDim2.fromScale(0.5, 0.5))
	panel.BackgroundTransparency = UiKit.SOLID
	UiKit.fit(panel, width + 20, height + 20)
	local title = headerText("Title", 8, 32, 26, Enum.TextXAlignment.Left)
	title.Font = UiKit.FONT_DISPLAY
	title.Text = "Where to next?"
	turnoutLabel = headerText("Turnout", 42, 20, 15, Enum.TextXAlignment.Left)
	turnoutLabel.TextColor3 = UiKit.MUTED
	timerLabel = headerText("Timer", 8, 32, 17, Enum.TextXAlignment.Right)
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
