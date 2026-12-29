--!strict
-- The Stats page of the home screen, in the lobby and in a match (M): your career
-- record and your last finished match on the left, everyone in this server on the
-- right, compared by career kill/death ratio. Career numbers cover finished
-- matches and matches left early; the match being played is added when it ends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CareerStats = require(ReplicatedStorage.Shared.Progression.CareerStats)
local ModeList = require(ReplicatedStorage.Shared.Match.ModeList)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)

local Feedback = require(script.Parent.Feedback)
local LevelSkipShop = require(script.Parent.LevelSkipShop)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local UiKit = require(script.Parent.UiKit)

local StatsPanel = {}

local LEFT_WIDTH, RIGHT_X, RIGHT_WIDTH = 340, 364, 364
local ROW = 26
local REFRESH_SECONDS = 1
local RESULT_TEXT: { [string]: string } = { Win = "Won", Loss = "Lost", Draw = "Drew" }
local RESULT_COLOURS: { [string]: Color3 } = { Win = UiKit.GOOD, Loss = UiKit.BAD, Draw = UiKit.TEXT }
-- Right-hand columns: heading, player attribute (nil: worked out) and width.
local COLUMNS = {
	{ text = "Level", attribute = "Level" :: string?, width = 48 },
	{ text = "Kills", attribute = "CareerKills" :: string?, width = 54 },
	{ text = "Deaths", attribute = "CareerDeaths" :: string?, width = 54 },
	{ text = "K/D", attribute = nil :: string?, width = 54 },
}

local ratio: TextLabel
local summary: TextLabel
local figures: { [string]: TextLabel } = {}
local lastResult: TextLabel
local lastDetail: TextLabel
local list: ScrollingFrame
local alone: TextLabel

local function numberAttribute(player: Player, name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function hours(seconds: number): string
	local minutes = math.floor(seconds / 60)
	return if minutes < 60 then `{minutes} min` else `{minutes // 60} h {minutes % 60} min`
end

-- What the last finished match says about you, in one or two lines.
function StatsPanel.describeMatch(entry: Profile.HistoryEntry): string
	local mode = ModeList.get(entry.mode)
	local parts = { `<b>{entry.kills}</b> kills, <b>{entry.deaths}</b> deaths` }
	if entry.assists then
		table.insert(parts, `<b>{entry.assists}</b> assists`)
	end
	local text = table.concat(parts, ", ")
	if entry.share then
		text ..= `\n<b>{entry.share}%</b> of your team's score`
	end
	return `{text}\n<font color="#a0a09b">{UiKit.escape(if mode then mode.displayName else entry.mode)}</font>`
end

local function refreshMine()
	local profile = ProfileClient.get()
	ratio.Text = CareerStats.ratioText(profile.kills, profile.deaths)
	local decided = profile.wins + profile.losses
	summary.Text =
		`<b>{UiKit.thousands(profile.kills)}</b> kills\n<b>{UiKit.thousands(profile.deaths)}</b> deaths`
	local values: { [string]: string } = {
		Matches = UiKit.thousands(profile.matches),
		Wins = if decided > 0
			then `{UiKit.thousands(profile.wins)} ({CareerStats.share(profile.wins, decided)}%)`
			else "0",
		Assists = UiKit.thousands(profile.assists),
		Headshots = UiKit.thousands(profile.headshots),
		Accuracy = if profile.shotsFired > 0
			then `{CareerStats.share(profile.shotsHit, profile.shotsFired)}%`
			else CareerStats.NONE,
		["Time played"] = hours(profile.secondsPlayed),
	}
	for name, label in figures do
		label.Text = `<b>{values[name]}</b>`
	end
	local last = profile.history[1]
	lastResult.Text = if last then RESULT_TEXT[last.result] or last.result else "No finished match yet"
	lastResult.TextColor3 = if last then RESULT_COLOURS[last.result] or UiKit.TEXT else UiKit.MUTED
	lastDetail.Text = if last
		then StatsPanel.describeMatch(last)
		else "Play one to the end and it shows here."
end

local function drawRow(player: Player, order: number)
	local mine = player == Players.LocalPlayer
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.LayoutOrder = order
	row.BorderSizePixel = 0
	row.BackgroundColor3 = if mine then UiKit.ACCENT else Color3.new(1, 1, 1)
	row.BackgroundTransparency = if mine then 0.78 elseif order % 2 == 1 then 0.95 else 1
	row.Size = UDim2.new(1, 0, 0, ROW)
	row.Parent = list
	local x = RIGHT_WIDTH
	local kills, deaths = numberAttribute(player, "CareerKills"), numberAttribute(player, "CareerDeaths")
	for index = #COLUMNS, 1, -1 do
		local column = COLUMNS[index]
		x -= column.width
		local cell =
			UiKit.text(row, column.text, UDim2.new(0, column.width, 1, 0), UDim2.fromOffset(x, 0), 15)
		if column.attribute then
			cell.Text = UiKit.thousands(numberAttribute(player, column.attribute))
		else
			cell.Text = `<b>{CareerStats.ratioText(kills, deaths)}</b>`
		end
	end
	local name = UiKit.text(
		row,
		"Name",
		UDim2.new(0, x - 8, 1, 0),
		UDim2.fromOffset(8, 0),
		15,
		Enum.TextXAlignment.Left
	)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Text = UiKit.escape(player.DisplayName)
end

local function refreshPlayers()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local players = Players:GetPlayers()
	local function ratioOf(player: Player): number
		return CareerStats.ratio(
			numberAttribute(player, "CareerKills"),
			numberAttribute(player, "CareerDeaths")
		)
	end
	table.sort(players, function(a: Player, b: Player): boolean
		local first, second = ratioOf(a), ratioOf(b)
		return if first == second then a.UserId < b.UserId else first > second
	end)
	for order, player in players do
		drawRow(player, order)
	end
	alone.Text = if #players == 1
		then "Only you here for now. Bots have no career record."
		else "Career numbers. Bots have none, so they aren't listed."
end

local function heading(parent: Instance, text: string, x: number, y: number, width: number): TextLabel
	local label = UiKit.text(
		parent,
		"Heading",
		UDim2.fromOffset(width, 24),
		UDim2.fromOffset(x, y),
		20,
		Enum.TextXAlignment.Left
	)
	label.Font = UiKit.FONT_DISPLAY
	label.Text = text
	return label
end

local function buildMine(parent: Frame)
	heading(parent, "Your career", 0, 0, LEFT_WIDTH)
	ratio = UiKit.text(
		parent,
		"Ratio",
		UDim2.fromOffset(150, 60),
		UDim2.fromOffset(0, 24),
		58,
		Enum.TextXAlignment.Left
	)
	ratio.Font = UiKit.FONT_DISPLAY
	UiKit.accented(ratio, "TextColor3")
	local caption = UiKit.text(
		parent,
		"RatioCaption",
		UDim2.fromOffset(LEFT_WIDTH, 16),
		UDim2.fromOffset(0, 84),
		13,
		Enum.TextXAlignment.Left
	)
	caption.Text = "Kills per death (K/D). A match counts once it ends or you leave."
	caption.TextColor3 = UiKit.MUTED
	summary = UiKit.text(
		parent,
		"Summary",
		UDim2.fromOffset(180, 44),
		UDim2.fromOffset(160, 36),
		17,
		Enum.TextXAlignment.Left
	)
	local names = { "Matches", "Wins", "Assists", "Headshots", "Accuracy", "Time played" }
	for index, name in names do
		local column, line = (index - 1) % 2, (index - 1) // 2
		local x, y = column * 174, 110 + line * 24
		local label = UiKit.text(
			parent,
			name,
			UDim2.fromOffset(90, 22),
			UDim2.fromOffset(x, y),
			14,
			Enum.TextXAlignment.Left
		)
		label.Text = name
		label.TextColor3 = UiKit.MUTED
		figures[name] = UiKit.text(
			parent,
			`{name}Value`,
			UDim2.fromOffset(76, 22),
			UDim2.fromOffset(x + 86, y),
			14,
			Enum.TextXAlignment.Left
		)
	end
end

local function buildLast(parent: Frame)
	local y = 198
	heading(parent, "Last match", 0, y, LEFT_WIDTH)
	lastResult = UiKit.text(
		parent,
		"LastResult",
		UDim2.fromOffset(110, 40),
		UDim2.fromOffset(0, y + 26),
		if UiKit.touch() then 28 else 30,
		Enum.TextXAlignment.Left
	)
	lastResult.Font = UiKit.FONT_DISPLAY
	lastResult.TextWrapped = false
	lastDetail = UiKit.text(
		parent,
		"LastDetail",
		UDim2.fromOffset(LEFT_WIDTH, 60),
		UDim2.fromOffset(0, y + 66),
		14,
		Enum.TextXAlignment.Left
	)
	lastDetail.TextYAlignment = Enum.TextYAlignment.Top
	lastDetail.TextWrapped = true
end

local function buildPlayers(parent: Frame)
	heading(parent, "Everyone in this server", RIGHT_X, 0, RIGHT_WIDTH)
	local x = RIGHT_X + RIGHT_WIDTH
	for index = #COLUMNS, 1, -1 do
		local column = COLUMNS[index]
		x -= column.width
		local label = UiKit.text(
			parent,
			`Column{column.text}`,
			UDim2.fromOffset(column.width, 20),
			UDim2.fromOffset(x, 28),
			13
		)
		label.Text = column.text
		label.TextColor3 = UiKit.MUTED
	end
	list = Instance.new("ScrollingFrame")
	list.Name = "Players"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(RIGHT_X, 50)
	list.Size = UDim2.fromOffset(RIGHT_WIDTH, 12 * ROW + 4)
	list.ScrollBarThickness = 0
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	alone = UiKit.text(
		parent,
		"Note",
		UDim2.fromOffset(RIGHT_WIDTH, 20),
		UDim2.fromOffset(RIGHT_X, 372),
		13,
		Enum.TextXAlignment.Left
	)
	alone.TextColor3 = UiKit.MUTED
end

local function buildFeedback(parent: Frame)
	local button: TextButton
	button = UiKit.button(
		parent,
		"Feedback",
		UDim2.fromOffset(RIGHT_WIDTH, 36),
		UDim2.fromOffset(RIGHT_X, 408),
		function()
			if not Feedback.ask() then
				button.Text = "Roblox couldn't open feedback just now"
			end
		end
	)
	button.Text = "Tell us what to fix or add"
end

-- Builds the page inside `parent` (fills it, 728 x 448).
function StatsPanel.build(parent: Frame)
	buildMine(parent)
	buildLast(parent)
	LevelSkipShop.build(parent, LEFT_WIDTH, UDim2.fromOffset(0, 336))
	buildPlayers(parent)
	buildFeedback(parent)
	local function redraw()
		refreshMine()
		refreshPlayers()
		LevelSkipShop.refresh()
	end
	ProfileClient.onChanged(function()
		if parent.Visible then
			redraw()
		end
	end)
	parent:GetPropertyChangedSignal("Visible"):Connect(function()
		if not parent.Visible then
			return
		end
		redraw()
		task.spawn(function() -- people join, leave and finish loading
			while parent.Visible do
				task.wait(REFRESH_SECONDS)
				refreshPlayers()
			end
		end)
	end)
end

return StatsPanel
