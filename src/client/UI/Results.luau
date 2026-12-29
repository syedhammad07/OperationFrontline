--!strict
-- Match results (GDD, One match: winner, top three and XP earned), shown when
-- the server sends MatchResults and hidden once the map vote starts. The level
-- bar fills with the XP earned, and each new level is announced over the panel
-- with the gun it unlocks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Passport = require(ReplicatedStorage.Shared.Progression.Passport)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Rewards = require(ReplicatedStorage.Shared.Progression.Rewards)
local AudioController = require(script.Parent.Parent.Audio.AudioController)
local LevelBar = require(script.Parent.LevelBar)
local StampMark = require(script.Parent.StampMark)
local UiKit = require(script.Parent.UiKit)
local WeaponPicker = require(script.Parent.WeaponPicker)

local Results = {}

local TITLES = { Win = "Victory", Loss = "Defeat", Draw = "Draw" }
local TITLE_COLOURS = { Win = UiKit.GOOD, Loss = UiKit.BAD, Draw = UiKit.TEXT }

local gui: ScreenGui
local content: Frame -- everything about one match; emptied before the next
local bar: LevelBar.Bar
local levelCard: Frame
local levelScale: UIScale
local levelTitle: TextLabel
local levelDetail: TextLabel
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local WIDTH, HEIGHT, CARD_HEIGHT = 640, 456, 78
local MARGIN, COLUMN_GAP, ROW = 20, 28, 24

-- Where the XP came from, in the order shown. The rest only show if earned.
local XP_PARTS = {
	{ key = "kills", text = "Kills", always = true },
	{ key = "assists", text = "Assists", always = false },
	{ key = "headshots", text = "Headshots", always = false },
	{ key = "objectives", text = "Objectives", always = false },
	{ key = "win", text = "Win", always = false },
	{ key = "time", text = "Time played", always = true },
}
local MAX_GUNS, MAX_ITEMS = 4, 3
local PATCH = Vector2.new(184, 94) -- the bit of passport page a win is stamped on
local STAMP_DELAY = 0.7
local KIND_NAMES: { [string]: string } = { KillEffect = "kill effect", Headgear = "(headgear)" }

local function numberOr(value: unknown): number
	return if typeof(value) == "number" then value else 0
end

-- The names in one line, the last ones only counted: the panel has room for a few.
local function listed(names: { string }, most: number): string
	if #names <= most then
		return UiKit.escape(table.concat(names, ", "))
	end
	return `{UiKit.escape(table.concat(names, ", ", 1, most))} and {#names - most} more`
end

-- What the match earned beyond XP (Career.Grants): Merits, crates, levels,
-- newly unlocked guns and cosmetics.
local function rewardLines(rewards: { [string]: any }): { string }
	local lines = {}
	local merits, crates = numberOr(rewards.merits), numberOr(rewards.crates)
	local summary = { `+{UiKit.thousands(merits)} Merits` }
	if crates > 0 then
		table.insert(summary, `+{crates} supply crate{if crates == 1 then "" else "s"}`)
	end
	table.insert(lines, `Earned: <b>{table.concat(summary, ", ")}</b>`)
	local goals = {}
	if rewards.firstWin == true then
		table.insert(goals, "First win of the day")
	end
	for _, text in if typeof(rewards.missions) == "table" then rewards.missions else {} do
		table.insert(goals, tostring(text))
	end
	if #goals > 0 then
		table.insert(lines, `Daily: <b>{UiKit.escape(table.concat(goals, ", "))}</b>`)
	end
	local names = {}
	for _, id in if typeof(rewards.guns) == "table" then rewards.guns else {} do
		local config = if typeof(id) == "string" then Registry.get(id) else nil
		if config then
			table.insert(names, config.displayName)
		end
	end
	if #names > 0 then
		table.insert(lines, `Unlocked: <b>{listed(names, MAX_GUNS)}</b>`)
	end
	local items = {}
	for _, key in if typeof(rewards.items) == "table" then rewards.items else {} do
		if key == Rewards.PASSPORT_KEY then
			table.insert(lines, "Passport full: <b>Grand Tour skin for every gun</b>")
			continue
		end
		local kind, id, weaponId = Catalog.parseKey(tostring(key))
		local item = if kind and id then Catalog.get(kind, id) else nil
		if item then
			local weapon = if weaponId then Registry.get(weaponId) else nil
			local on = if weapon then ` ({weapon.displayName})` else ""
			table.insert(items, `{item.displayName} {KIND_NAMES[item.kind] or string.lower(item.kind)}{on}`)
		end
	end
	if #items > 0 then
		table.insert(lines, `New: {listed(items, MAX_ITEMS)}`)
	end
	return lines
end

-- The panel over the results: the level just reached and the gun it unlocks.
local function announceLevel(level: number)
	levelTitle.Text = `Level {level}`
	local guns = LevelBar.gunNames(level)
	levelDetail.Text = if guns then `New gun: <b>{UiKit.escape(guns)}</b>` else "Merits and skins earned"
	levelCard.Visible = true
	levelScale.Scale = 1.18
	TweenService:Create(levelScale, POP, { Scale = 1 }):Play()
	AudioController.levelUp()
end

-- Fills the level bar with this match's XP. Without saved progress to show
-- (it was still loading), the bar stays away.
local function showLevel(data: { [string]: any })
	levelCard.Visible = false
	local total = data.totalXp
	bar.frame.Visible = typeof(total) == "number"
	if typeof(total) == "number" then
		local xp = data.xp
		local earned = if typeof(xp) == "table" then numberOr((xp :: any).total) else 0
		task.spawn(LevelBar.fill, bar, math.max(0, total - earned), total, announceLevel)
	end
end

local function line(name: string, x: number, y: number, width: number, size: number): TextLabel
	return UiKit.text(
		content,
		name,
		UDim2.fromOffset(width, ROW),
		UDim2.fromOffset(x, y),
		size,
		Enum.TextXAlignment.Left
	)
end

local function heading(text: string, x: number, y: number, width: number)
	local label = line("Heading", x, y, width, 19)
	label.Font = UiKit.FONT_DISPLAY
	label.Text = text
end

-- A row of a table: words on the left, a number on the right.
local function tableRow(x: number, y: number, width: number, left: string, right: string, striped: boolean)
	local row = Instance.new("Frame")
	row.Name = "Row"
	row.BorderSizePixel = 0
	row.BackgroundColor3 = Color3.new(1, 1, 1)
	row.BackgroundTransparency = if striped then 0.95 else 1
	row.Position = UDim2.fromOffset(x, y)
	row.Size = UDim2.fromOffset(width, ROW)
	row.Parent = content
	for _, side in
		{
			{ text = left, align = Enum.TextXAlignment.Left },
			{ text = right, align = Enum.TextXAlignment.Right },
		}
	do
		local label = UiKit.text(row, "Text", UDim2.new(1, -12, 1, 0), UDim2.fromOffset(6, 0), 15, side.align)
		label.Text = side.text
	end
end

local function drawTop(top: { any }, x: number, y: number, width: number)
	heading("Top players", x, y, width)
	for index, row in top do
		if typeof(row) == "table" and typeof(row.name) == "string" then
			tableRow(
				x,
				y + 2 + ROW * index,
				width,
				`{index}. {UiKit.escape(row.name)}`,
				`{numberOr(row.kills)} / {numberOr(row.deaths)}   <b>{numberOr(row.score)}</b>`,
				index % 2 == 1
			)
		end
	end
end

local function drawXp(xp: { [string]: any }, x: number, y: number, width: number)
	heading("XP earned", x, y, width)
	local index = 0
	for _, part in XP_PARTS do
		local value = numberOr(xp[part.key])
		if value > 0 or part.always then
			index += 1
			tableRow(x, y + 2 + ROW * index, width, part.text, tostring(value), index % 2 == 1)
		end
	end
	tableRow(x, y + 4 + ROW * (index + 1), width, "<b>Total</b>", `<b>+{numberOr(xp.total)}</b>`, false)
end

-- "Domination on Iron Loop" and, with teams, the final score.
local function describe(data: { [string]: any }): string
	local text = if typeof(data.map) == "string" then UiKit.escape(data.map) else ""
	if typeof(data.modeName) == "string" then
		text = `{UiKit.escape(data.modeName)} on {text}`
	end
	if UiKit.freeForAll() then
		if typeof(data.winnerName) == "string" then
			text ..= `. Winner: <b>{UiKit.escape(data.winnerName)}</b>`
		end
		return text
	end
	local mine = UiKit.myTeam()
	local ours: number?, theirs: number? = nil, nil
	for team, score in if typeof(data.scores) == "table" then data.scores else {} do
		if team == mine then
			ours = numberOr(score)
		else
			theirs = numberOr(score)
		end
	end
	return if ours and theirs then `{text}. Final score <b>{ours} to {theirs}</b>` else text
end

-- A win on a city map: its new passport stamp comes down beside the title.
-- Returns whether there is one, since it takes room from the line below.
local function drawStamp(rewards: unknown): boolean
	local stamp = if typeof(rewards) == "table" then (rewards :: any).stamp else nil
	local city = if typeof(stamp) == "table" then Passport.get(tostring(stamp.map)) else nil
	if not city then
		return false
	end
	local patch = Instance.new("Frame")
	patch.Name = "PassportStamp"
	patch.BorderSizePixel = 0
	patch.BackgroundColor3 = StampMark.PAPER
	patch.Position = UDim2.fromOffset(WIDTH - MARGIN - PATCH.X, 8)
	patch.Size = UDim2.fromOffset(PATCH.X, PATCH.Y)
	patch.Parent = content
	StampMark.press(StampMark.draw(patch, city, UDim2.fromScale(0.43, 0.48), -4, 0), STAMP_DELAY)
	StampMark.count(patch, numberOr(stamp.count))
	return true
end

local function show(results: unknown)
	if typeof(results) ~= "table" then
		return
	end
	local data = results :: { [string]: any }
	content:ClearAllChildren()
	local wide = WIDTH - 2 * MARGIN
	local title = UiKit.text(
		content,
		"Outcome",
		UDim2.fromOffset(wide, 56),
		UDim2.fromOffset(MARGIN, 8),
		50,
		Enum.TextXAlignment.Left
	)
	title.Font = UiKit.FONT_DISPLAY
	title.Text = TITLES[data.outcome] or "Match over"
	title.TextColor3 = TITLE_COLOURS[data.outcome] or UiKit.TEXT
	local about = line("About", MARGIN, 66, wide, 15)
	about.TextColor3 = UiKit.MUTED
	about.Text = describe(data)
	if drawStamp(data.rewards) then
		about.Size = UDim2.fromOffset(wide - PATCH.X - 12, 34)
		about.TextYAlignment = Enum.TextYAlignment.Top
		about.TextWrapped = true
	end

	local half = (wide - COLUMN_GAP) / 2
	if typeof(data.top) == "table" then
		drawTop(data.top, MARGIN, 104, half)
	end
	if typeof(data.xp) == "table" then
		drawXp(data.xp, MARGIN + half + COLUMN_GAP, 104, half)
	end
	if typeof(data.rewards) == "table" then
		local rewards = line("Rewards", MARGIN, 292, wide, 15)
		rewards.Size = UDim2.fromOffset(wide, HEIGHT - 292 - LevelBar.HEIGHT - 20)
		rewards.TextYAlignment = Enum.TextYAlignment.Top
		rewards.TextWrapped = true
		rewards.Text = table.concat(rewardLines(data.rewards), "\n")
	end
	WeaponPicker.setOpen(false) -- one menu at a time (B-13)
	gui.Enabled = true
	showLevel(data)
end

local function buildLevelCard(holder: Instance)
	levelCard = UiKit.panel(
		holder,
		"LevelUp",
		UDim2.fromOffset(WIDTH, CARD_HEIGHT),
		UDim2.new(0.5, 0, 0, CARD_HEIGHT / 2)
	)
	levelCard.BackgroundTransparency = 0
	levelCard.Visible = false
	levelScale = Instance.new("UIScale")
	levelScale.Parent = levelCard
	local edge = Instance.new("UIStroke")
	edge.Thickness = 2
	edge.Parent = levelCard
	UiKit.accented(edge, "Color")
	levelTitle = UiKit.text(levelCard, "Title", UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 8), 30)
	levelTitle.Font = UiKit.FONT_DISPLAY
	UiKit.accented(levelTitle, "TextColor3")
	levelDetail = UiKit.text(levelCard, "Detail", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 46), 17)
end

function Results.start()
	gui = UiKit.menuScreen("Results", 30)
	gui.Enabled = false
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.48)
	holder.Size = UDim2.fromOffset(WIDTH, HEIGHT + CARD_HEIGHT + 8)
	holder.Parent = gui
	UiKit.fit(holder, WIDTH + 40, HEIGHT + CARD_HEIGHT + 40)
	buildLevelCard(holder)
	local panel = UiKit.panel(
		holder,
		"Panel",
		UDim2.fromOffset(WIDTH, HEIGHT),
		UDim2.fromOffset(0, CARD_HEIGHT + 8),
		Vector2.zero
	)
	panel.BackgroundTransparency = UiKit.SOLID
	content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 1)
	content.Parent = panel
	bar = LevelBar.new(panel, WIDTH - 180, UDim2.fromOffset(MARGIN - 12, HEIGHT - LevelBar.HEIGHT - 12))
	bar.frame.BackgroundTransparency = 1
	-- A modal button so the mouse is free on the results screen.
	local close = UiKit.button(
		panel,
		"Close",
		UDim2.fromOffset(120, 32),
		UDim2.new(1, -136, 1, -44),
		function()
			gui.Enabled = false
		end
	)
	close.Text = "Close"
	Remotes.event("MatchResults").OnClientEvent:Connect(show)
	task.spawn(function()
		local match = UiKit.matchFolder()
		if match then
			match:GetAttributeChangedSignal("Phase"):Connect(function()
				local phase = match:GetAttribute("Phase")
				if phase ~= "Results" then
					gui.Enabled = false
				end
			end)
		end
	end)
end

return Results
