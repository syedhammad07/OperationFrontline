--!strict
-- Match results (GDD, One match: winner, top three and XP earned), shown when
-- the server sends MatchResults and hidden once the map vote starts. The level
-- bar fills with the XP earned, and each new level is announced over the panel
-- with the gun it unlocks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local AudioController = require(script.Parent.Parent.Audio.AudioController)
local LevelBar = require(script.Parent.LevelBar)
local UiKit = require(script.Parent.UiKit)
local WeaponPicker = require(script.Parent.WeaponPicker)

local Results = {}

local TITLES = { Win = "VICTORY", Loss = "DEFEAT", Draw = "DRAW" }

local gui: ScreenGui
local body: TextLabel
local bar: LevelBar.Bar
local levelCard: Frame
local levelScale: UIScale
local levelTitle: TextLabel
local levelDetail: TextLabel
local POP = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local WIDTH, HEIGHT, CARD_HEIGHT = 560, 500, 78

local KIND_NAMES: { [string]: string } = { KillEffect = "kill effect" }

local function numberOr(value: unknown): number
	return if typeof(value) == "number" then value else 0
end

-- What the match earned beyond XP (Career.Grants): Merits, crates, levels,
-- newly unlocked guns and cosmetics.
local function rewardLines(rewards: { [string]: any }): { string }
	local lines = {}
	local merits, crates = numberOr(rewards.merits), numberOr(rewards.crates)
	local summary = { `+{merits} Merits` }
	if crates > 0 then
		table.insert(summary, `+{crates} supply crate{if crates == 1 then "" else "s"}`)
	end
	table.insert(lines, `<font color="#ffc83c">{table.concat(summary, " · ")}</font>`)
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
		table.insert(lines, `Unlocked: <b>{UiKit.escape(table.concat(names, ", "))}</b>`)
	end
	local items = {}
	for _, key in if typeof(rewards.items) == "table" then rewards.items else {} do
		local kind, id, weaponId = Catalog.parseKey(tostring(key))
		local item = if kind and id then Catalog.get(kind, id) else nil
		if item then
			local weapon = if weaponId then Registry.get(weaponId) else nil
			local on = if weapon then ` ({weapon.displayName})` else ""
			table.insert(items, `{item.displayName} {KIND_NAMES[item.kind] or string.lower(item.kind)}{on}`)
		end
	end
	if #items > 0 then
		table.insert(lines, `New: {UiKit.escape(table.concat(items, ", "))}`)
	end
	return lines
end

-- The panel over the results: the level just reached and the gun it unlocks.
local function announceLevel(level: number)
	levelTitle.Text = `LEVEL UP  ·  {level}`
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

local function show(results: unknown)
	if typeof(results) ~= "table" then
		return
	end
	local data = results :: { [string]: any }
	local lines = {}
	local outcome = TITLES[data.outcome] or "MATCH OVER"
	table.insert(lines, `<font size="40"><b>{outcome}</b></font>`)
	if typeof(data.map) == "string" then
		local mode = if typeof(data.modeName) == "string" then `{data.modeName}  ·  ` else ""
		table.insert(lines, `<font color="#a0a09b">{UiKit.escape(mode .. data.map)}</font>`)
	end
	if UiKit.freeForAll() and typeof(data.winnerName) == "string" then
		table.insert(lines, `Winner: <b>{UiKit.escape(data.winnerName)}</b>`)
	end
	table.insert(lines, "")
	if typeof(data.top) == "table" then
		table.insert(lines, "<b>Top players</b>")
		for index, row in data.top do
			if typeof(row) == "table" and typeof(row.name) == "string" then
				table.insert(
					lines,
					`{index}. {UiKit.escape(row.name)}   {numberOr(row.score)} pts   {numberOr(row.kills)}/{numberOr(
						row.deaths
					)}`
				)
			end
		end
	end
	if typeof(data.xp) == "table" then
		local xp = data.xp
		table.insert(lines, "")
		table.insert(lines, `<b>+{numberOr(xp.total)} XP</b>`)
		table.insert(
			lines,
			`<font color="#a0a09b">kills {numberOr(xp.kills)} · assists {numberOr(xp.assists)} · headshots {numberOr(
				xp.headshots
			)}{if numberOr(xp.objectives) > 0 then ` · objectives {xp.objectives}` else ""} · win {numberOr(
				xp.win
			)} · time {numberOr(xp.time)}</font>`
		)
	end
	if typeof(data.rewards) == "table" then
		for _, line in rewardLines(data.rewards) do
			table.insert(lines, line)
		end
	end
	body.Text = table.concat(lines, "\n")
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
	levelCard.BackgroundTransparency = 0.08
	levelCard.Visible = false
	levelScale = Instance.new("UIScale")
	levelScale.Parent = levelCard
	local edge = Instance.new("UIStroke")
	edge.Thickness = 2
	edge.Parent = levelCard
	UiKit.accented(edge, "Color")
	levelTitle = UiKit.text(levelCard, "Title", UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 8), 30)
	levelTitle.Font = UiKit.FONT_BOLD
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
	bar = LevelBar.new(panel, WIDTH - 180, UDim2.fromOffset(16, HEIGHT - LevelBar.HEIGHT - 12))
	bar.frame.BackgroundTransparency = 1
	body = UiKit.text(
		panel,
		"Body",
		UDim2.fromOffset(WIDTH - 32, HEIGHT - LevelBar.HEIGHT - 32),
		UDim2.fromOffset(16, 14),
		17
	)
	body.TextWrapped = true
	body.TextYAlignment = Enum.TextYAlignment.Top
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
