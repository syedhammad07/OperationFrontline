--!strict
-- Scoreboard, shown while Tab is held (GDD, One match: score, kills, deaths,
-- assists and ping), with each player's career kill/death ratio after them (none
-- for bots). One column per team, sorted by score; your own row is highlighted and bots are labelled.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local CareerStats = require(ReplicatedStorage.Shared.Progression.CareerStats)

local UiKit = require(script.Parent.UiKit)

local Scoreboard = {}

local ROW_HEIGHT = 25
local BOT_LABEL = "^%[BOT%] " -- how the roster marks a bot; shown after the name here
local COLUMNS = { "Score", "Kills", "Deaths", "Assists", "Ping" }
local HEADERS = { "Score", "K", "D", "A", "Ping" }
local CAREER_WIDTH = 76

type Row = { id: string, name: string, team: string?, isBot: boolean, values: { number }, career: string }

local gui: ScreenGui
local board: Frame
local match: Folder? = nil

-- The career ratio of the person on this row, from their player's attributes.
local function careerOf(item: Instance): string
	local userId = item:GetAttribute("UserId")
	local player = if typeof(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local kills = player and player:GetAttribute("CareerKills")
	local deaths = player and player:GetAttribute("CareerDeaths")
	if typeof(kills) ~= "number" or typeof(deaths) ~= "number" then
		return CareerStats.NONE
	end
	return CareerStats.ratioText(kills, deaths)
end

local function readRows(roster: Instance): { Row }
	local rows: { Row } = {}
	for _, item in roster:GetChildren() do
		local values = {}
		for index, column in COLUMNS do
			local value = item:GetAttribute(column)
			values[index] = if typeof(value) == "number" then value else 0
		end
		local team = item:GetAttribute("Team")
		table.insert(rows, {
			id = item.Name,
			name = (string.gsub(tostring(item:GetAttribute("Name") or item.Name), BOT_LABEL, "")),
			team = if typeof(team) == "string" then team else nil,
			isBot = item:GetAttribute("IsBot") == true,
			values = values,
			career = careerOf(item),
		})
	end
	table.sort(rows, function(a: Row, b: Row)
		return a.values[1] > b.values[1]
	end)
	return rows
end

local function drawColumn(
	parent: Frame,
	title: string,
	colour: Color3,
	rows: { Row },
	x: number,
	width: number
)
	local header = UiKit.text(
		parent,
		"Title",
		UDim2.fromOffset(width, ROW_HEIGHT),
		UDim2.fromOffset(x, 8),
		22,
		Enum.TextXAlignment.Left
	)
	header.Font = UiKit.FONT_DISPLAY
	header.Text = UiKit.escape(title)
	header.TextColor3 = colour
	local columnWidth = 46
	local nameWidth = width - columnWidth * #HEADERS - CAREER_WIDTH
	for index, name in HEADERS do
		local label = UiKit.text(
			parent,
			"Header",
			UDim2.fromOffset(columnWidth, ROW_HEIGHT),
			UDim2.fromOffset(x + nameWidth + (index - 1) * columnWidth, 8 + ROW_HEIGHT),
			13
		)
		label.Text = name
		label.TextColor3 = UiKit.MUTED
	end
	local careerX = x + width - CAREER_WIDTH
	local careerHeader = UiKit.text(
		parent,
		"Header",
		UDim2.fromOffset(CAREER_WIDTH, ROW_HEIGHT),
		UDim2.fromOffset(careerX, 8 + ROW_HEIGHT),
		13
	)
	careerHeader.Text = "Career K/D"
	careerHeader.TextColor3 = UiKit.MUTED
	local myId = `p{Players.LocalPlayer.UserId}`
	for rowIndex, row in rows do
		local y = 8 + ROW_HEIGHT * (rowIndex + 1)
		if row.id == myId or rowIndex % 2 == 1 then
			local highlight = Instance.new("Frame")
			highlight.BackgroundColor3 = if row.id == myId then UiKit.ACCENT else Color3.new(1, 1, 1)
			highlight.BackgroundTransparency = if row.id == myId then 0.75 else 0.95
			highlight.BorderSizePixel = 0
			highlight.Size = UDim2.fromOffset(width, ROW_HEIGHT)
			highlight.Position = UDim2.fromOffset(x, y)
			highlight.Parent = parent
		end
		local nameLabel = UiKit.text(
			parent,
			"Name",
			UDim2.fromOffset(nameWidth, ROW_HEIGHT),
			UDim2.fromOffset(x + 4, y),
			15,
			Enum.TextXAlignment.Left
		)
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		nameLabel.Text = UiKit.escape(row.name)
			.. (if row.isBot then ` <font color="#a0a09b" size="12">bot</font>` else "")
		for index, value in row.values do
			local cell = UiKit.text(
				parent,
				"Cell",
				UDim2.fromOffset(columnWidth, ROW_HEIGHT),
				UDim2.fromOffset(x + nameWidth + (index - 1) * columnWidth, y),
				15
			)
			cell.Text = if row.isBot and COLUMNS[index] == "Ping" then "—" else tostring(value)
		end
		local career = UiKit.text(
			parent,
			"Career",
			UDim2.fromOffset(CAREER_WIDTH, ROW_HEIGHT),
			UDim2.fromOffset(careerX, y),
			15
		)
		career.Text = row.career
		career.TextColor3 = UiKit.MUTED
	end
end

local function redraw()
	for _, child in board:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy() -- not the corner or the scale
		end
	end
	local folder = match
	local roster = folder and folder:FindFirstChild("Roster")
	if not folder or not roster then
		return
	end
	local rows = readRows(roster)
	local teams = string.split(tostring(folder:GetAttribute("Teams") or ""), ",")
	if #teams == 0 or teams[1] == "" then
		drawColumn(board, "Players", UiKit.TEXT, rows, 16, 872)
		return
	end
	local mine = UiKit.myTeam()
	table.sort(teams, function(a, b)
		return a == mine and b ~= mine
	end)
	for index, team in teams do
		local list = {}
		for _, row in rows do
			if row.team == team then
				table.insert(list, row)
			end
		end
		local score = folder:GetAttribute(`Score_{team}`) or 0
		drawColumn(board, `{team}  {score}`, UiKit.teamColour(team), list, 16 + (index - 1) * 452, 436)
	end
end

function Scoreboard.setVisible(visible: boolean)
	gui.Enabled = visible
	if visible then
		redraw()
	end
end

function Scoreboard.start()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
	gui = UiKit.screen("Scoreboard", 20)
	gui.Enabled = false
	board = UiKit.panel(gui, "Board", UDim2.fromOffset(920, 380), UDim2.fromScale(0.5, 0.45))
	board.BackgroundTransparency = UiKit.SOLID
	UiKit.fit(board, 952, 420)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Tab then
			Scoreboard.setVisible(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Tab then
			Scoreboard.setVisible(false)
		end
	end)
	task.spawn(function()
		match = UiKit.matchFolder()
		while match do
			task.wait(0.5)
			if gui.Enabled then
				redraw()
			end
		end
	end)
end

return Scoreboard
