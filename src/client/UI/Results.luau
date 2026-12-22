--!strict
-- Match results (GDD, One match: winner, top three and XP earned), shown when
-- the server sends MatchResults and hidden once the map vote starts. Level
-- progress comes from the Level / LevelXp / LevelXpNeeded attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)

local Results = {}

local TITLES = { Win = "VICTORY", Loss = "DEFEAT", Draw = "DRAW" }

local gui: ScreenGui
local body: TextLabel

local function numberOr(value: unknown): number
	return if typeof(value) == "number" then value else 0
end

-- What the match earned beyond XP (Career.Grants): Merits, crates, levels,
-- newly unlocked guns and cosmetics.
local function rewardLines(rewards: { [string]: any }): { string }
	local lines = {}
	local merits, crates, levels =
		numberOr(rewards.merits), numberOr(rewards.crates), numberOr(rewards.levelsGained)
	local summary = { `+{merits} Merits` }
	if crates > 0 then
		table.insert(summary, `+{crates} supply crate{if crates == 1 then "" else "s"}`)
	end
	if levels > 0 then
		table.insert(summary, `<b>LEVEL UP</b> ×{levels}`)
	end
	table.insert(lines, `<font color="#ffc83c">{table.concat(summary, " · ")}</font>`)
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
			table.insert(items, `{item.displayName} {string.lower(item.kind)}{on}`)
		end
	end
	if #items > 0 then
		table.insert(lines, `New: {UiKit.escape(table.concat(items, ", "))}`)
	end
	return lines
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
		table.insert(lines, `<font color="#a0a09b">{UiKit.escape(data.map)}</font>`)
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
			)} · win {numberOr(xp.win)} · time {numberOr(xp.time)}</font>`
		)
	end
	if typeof(data.rewards) == "table" then
		for _, line in rewardLines(data.rewards) do
			table.insert(lines, line)
		end
	end
	local player = Players.LocalPlayer
	local level = player:GetAttribute("Level")
	if typeof(level) == "number" then
		table.insert(
			lines,
			`Level {level}   {numberOr(player:GetAttribute("LevelXp"))} / {numberOr(
				player:GetAttribute("LevelXpNeeded")
			)} XP`
		)
	end
	body.Text = table.concat(lines, "\n")
	gui.Enabled = true
end

function Results.start()
	gui = UiKit.menuScreen("Results", 30)
	gui.Enabled = false
	local panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(560, 440), UDim2.fromScale(0.5, 0.45))
	body = UiKit.text(panel, "Body", UDim2.new(1, -32, 1, -32), UDim2.fromOffset(16, 16), 18)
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
