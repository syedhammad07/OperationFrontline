--!strict
-- Scoreboard, shown while Tab is held (GDD, One match: score, kills, deaths,
-- assists and ping; objective score arrives with Domination). One column per
-- team, sorted by score; your own row is highlighted and bots are labelled.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local UiKit = require(script.Parent.UiKit)

local Scoreboard = {}

local ROW_HEIGHT = 22
local COLUMNS = { "Score", "Kills", "Deaths", "Assists", "Ping" }
local HEADERS = { "Score", "K", "D", "A", "Ping" }

type Row = { id: string, name: string, team: string?, isBot: boolean, values: { number } }

local gui: ScreenGui
local board: Frame
local match: Folder? = nil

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
			name = tostring(item:GetAttribute("Name") or item.Name),
			team = if typeof(team) == "string" then team else nil,
			isBot = item:GetAttribute("IsBot") == true,
			values = values,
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
		18,
		Enum.TextXAlignment.Left
	)
	header.Text = `<b>{UiKit.escape(title)}</b>`
	header.TextColor3 = colour
	local columnWidth = 52
	local nameWidth = width - columnWidth * #HEADERS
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
	local myId = `p{Players.LocalPlayer.UserId}`
	for rowIndex, row in rows do
		local y = 8 + ROW_HEIGHT * (rowIndex + 1)
		if row.id == myId then
			local highlight = Instance.new("Frame")
			highlight.BackgroundColor3 = UiKit.ACCENT
			highlight.BackgroundTransparency = 0.8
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
		nameLabel.Text = UiKit.escape(row.name)
			.. (if row.isBot then ` <font color="#a0a09b">BOT</font>` else "")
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
		drawColumn(board, "Players", UiKit.TEXT, rows, 16, 720)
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
		drawColumn(board, `{team}  {score}`, UiKit.teamColour(team), list, 16 + (index - 1) * 376, 360)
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
	board = UiKit.panel(gui, "Board", UDim2.fromOffset(768, 360), UDim2.fromScale(0.5, 0.45))
	UiKit.fit(board, 800, 400)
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
