--!strict
-- The Passport page of the home screen: one paper sheet with a square for each
-- city. A win on that city's map stamps its square; more wins there leave more
-- stamps, up to a few drawn and all of them counted.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passport = require(ReplicatedStorage.Shared.Progression.Passport)

local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local StampMark = require(script.Parent.StampMark)
local UiKit = require(script.Parent.UiKit)

local PassportPanel = {}

local COLUMNS, ROWS = 4, 3
local WIDTH, SHEET_Y, SHEET_HEIGHT = 728, 60, 388
local CELL = Vector2.new(WIDTH / COLUMNS, SHEET_HEIGHT / ROWS)
-- Where the newest stamp and the ones under it sit, from the centre.
local PLACES = {
	{ x = 0, y = -4, turn = -5, fade = 0 },
	{ x = 12, y = 8, turn = 7, fade = 0.55 },
	{ x = -12, y = 5, turn = -13, fade = 0.65 },
	{ x = 6, y = -8, turn = 9, fade = 0.75 },
}

local tally: TextLabel
local goal: TextLabel
local cells: { [string]: Frame } = {}

local function drawCell(city: Passport.City, count: number)
	local cell = cells[city.id]
	cell:ClearAllChildren()
	if count == 0 then
		local name = StampMark.print(
			cell,
			"City",
			city.city,
			UDim2.new(1, -12, 0, 28),
			UDim2.new(0, 6, 0.5, -26),
			22,
			StampMark.PENCIL
		)
		name.Font = UiKit.FONT_DISPLAY
		StampMark.print(
			cell,
			"Map",
			city.map,
			UDim2.new(1, -12, 0, 18),
			UDim2.new(0, 6, 0.5, 2),
			14,
			StampMark.PENCIL
		)
		return
	end
	for index = math.min(count, #PLACES), 1, -1 do -- the newest last, on top
		local place = PLACES[index]
		StampMark.draw(cell, city, UDim2.new(0.5, place.x, 0.5, place.y), place.turn, place.fade)
	end
	StampMark.count(cell, count)
end

local function refresh()
	local stamps = ProfileClient.get().stamps
	local cities, total = Passport.cities(stamps), Passport.total(stamps)
	tally.Text = `<b>{cities}</b> of {#Passport.CITIES} cities, <b>{UiKit.thousands(total)}</b> {if total
			== 1
		then "stamp"
		else "stamps"}`
	goal.Text = if cities < #Passport.CITIES
		then "Win on a city's map to stamp it. Stamp all of them for the Grand Tour skin on every gun."
		else "Every city stamped. The Grand Tour skin is yours, on every gun. Wins still add stamps."
	for _, city in Passport.CITIES do
		drawCell(city, stamps[city.id] or 0)
	end
end

local function rule(sheet: Frame, position: UDim2, size: UDim2)
	local line = Instance.new("Frame")
	line.Name = "Rule"
	line.BorderSizePixel = 0
	line.BackgroundColor3 = StampMark.PENCIL
	line.BackgroundTransparency = 0.65
	line.Position = position
	line.Size = size
	line.Parent = sheet
end

local function buildSheet(parent: Frame)
	local sheet = Instance.new("Frame")
	sheet.Name = "Sheet"
	sheet.BorderSizePixel = 0
	sheet.BackgroundColor3 = StampMark.PAPER
	sheet.Position = UDim2.fromOffset(0, SHEET_Y)
	sheet.Size = UDim2.fromOffset(WIDTH, SHEET_HEIGHT)
	sheet.Parent = parent
	for column = 1, COLUMNS - 1 do
		rule(sheet, UDim2.fromOffset(column * CELL.X, 0), UDim2.new(0, 1, 1, 0))
	end
	for row = 1, ROWS - 1 do
		rule(sheet, UDim2.fromOffset(0, row * CELL.Y), UDim2.new(1, 0, 0, 1))
	end
	for index, city in Passport.CITIES do
		local cell = Instance.new("Frame")
		cell.Name = city.id
		cell.BackgroundTransparency = 1
		cell.Position = UDim2.fromOffset(((index - 1) % COLUMNS) * CELL.X, ((index - 1) // COLUMNS) * CELL.Y)
		cell.Size = UDim2.fromOffset(CELL.X, CELL.Y)
		cell.Parent = sheet
		cells[city.id] = cell
	end
end

-- Builds the page inside `parent` (fills it, 728 x 448).
function PassportPanel.build(parent: Frame)
	local title =
		UiKit.text(parent, "Title", UDim2.fromOffset(300, 28), UDim2.new(), 24, Enum.TextXAlignment.Left)
	title.Font = UiKit.FONT_DISPLAY
	title.Text = "City passport"
	tally = UiKit.text(
		parent,
		"Tally",
		UDim2.fromOffset(400, 28),
		UDim2.fromOffset(WIDTH - 400, 0),
		16,
		Enum.TextXAlignment.Right
	)
	goal = UiKit.text(
		parent,
		"Goal",
		UDim2.fromOffset(WIDTH, 20),
		UDim2.fromOffset(0, 31),
		14,
		Enum.TextXAlignment.Left
	)
	goal.TextColor3 = UiKit.MUTED
	buildSheet(parent)
	ProfileClient.onChanged(function()
		if parent.Visible then
			refresh()
		end
	end)
	parent:GetPropertyChangedSignal("Visible"):Connect(function()
		if parent.Visible then
			refresh()
		end
	end)
end

return PassportPanel
