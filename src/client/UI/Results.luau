--!strict
-- Match results (GDD, One match: winner, top three and XP earned), shown when
-- the server sends MatchResults and hidden once the map vote starts. Level
-- progress comes from the Level / LevelXp / LevelXpNeeded attributes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)

local Results = {}

local TITLES = { Win = "VICTORY", Loss = "DEFEAT", Draw = "DRAW" }

local gui: ScreenGui
local body: TextLabel

local function numberOr(value: unknown): number
	return if typeof(value) == "number" then value else 0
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
	gui = UiKit.screen("Results", 30)
	gui.Enabled = false
	local panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(560, 380), UDim2.fromScale(0.5, 0.45))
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
