--!strict
-- In-match overlay (GDD, One match): the timer and team score bar at the top,
-- the phase ("Warm-up", "Waiting for players"), the kill feed at the top
-- right, a respawn countdown, a spawn-protection note, and a banner when
-- progress is not being saved. Grey box; the designed HUD arrives in M6.
-- Announcements (GDD, Sound design): match start, one minute left, lead
-- taken or lost, victory or defeat, as a banner and a tone until a voice
-- actor records the lines.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local SoundBank = require(ReplicatedStorage.Shared.Audio.SoundBank)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)

local MatchHud = {}

local FEED_LIMIT = 5
local FEED_SECONDS = 6
local PHASE_TEXT: { [string]: string } = {
	Waiting = "WAITING FOR PLAYERS",
	WarmUp = "WARM-UP",
	Live = "",
	Results = "MATCH OVER",
	Vote = "VOTE FOR THE NEXT MAP",
}

type FeedEntry = { label: TextLabel, expiresAt: number }

local player = Players.LocalPlayer
local feed: { FeedEntry } = {}
local feedFrame: Frame
local topLabel: TextLabel
local phaseLabel: TextLabel
local centreLabel: TextLabel
local bannerLabel: TextLabel
local announceLabel: TextLabel
local ANNOUNCE_SECONDS = 2.5
local announced = { phase = "", oneMinute = false, lead = "Even", hideAt = 0 }

local function announce(kind: SoundBank.Announcement, detail: string?)
	announceLabel.Text = `<b>{AudioController.announce(kind)}</b>`
	if detail then
		-- M6 (Clearer): the start of a match says what wins it.
		announceLabel.Text ..= `\n<font size="18" color="#ebebe6">{UiKit.escape(detail)}</font>`
	end
	announceLabel.Visible = true
	announced.hideAt = os.clock() + (if detail then ANNOUNCE_SECONDS * 2 else ANNOUNCE_SECONDS)
end

-- "Ahead", "Behind" or "Even" for the local player's team.
local function standing(match: Folder): string
	local mine = UiKit.myTeam()
	if not mine then
		return "Even"
	end
	local myScore = match:GetAttribute(`Score_{mine}`) or 0
	local best = -math.huge
	for _, team in string.split(tostring(match:GetAttribute("Teams") or ""), ",") do
		if team ~= "" and team ~= mine then
			best = math.max(best, (match:GetAttribute(`Score_{team}`) or 0) :: number)
		end
	end
	if best == -math.huge or myScore == best then
		return "Even"
	end
	return if (myScore :: number) > best then "Ahead" else "Behind"
end

local function updateAnnouncements(match: Folder, phase: string, endsAt: unknown)
	if os.clock() >= announced.hideAt then
		announceLabel.Visible = false
	end
	if phase ~= announced.phase then
		if phase == "Live" then
			local mode = tostring(match:GetAttribute("Mode") or "Team Deathmatch")
			local limit = tostring(match:GetAttribute("ScoreLimit") or "?")
			announce("MatchStart", `{mode}: first team to {limit} kills wins`)
			announced.oneMinute, announced.lead = false, "Even"
		elseif phase == "Results" and UiKit.myTeam() then
			-- Team modes only; Free For All gets its result from the results screen.
			local final = standing(match)
			announce(if final == "Ahead" then "Victory" elseif final == "Behind" then "Defeat" else "Draw")
		end
		announced.phase = phase
	end
	if phase ~= "Live" then
		return
	end
	if not announced.oneMinute and typeof(endsAt) == "number" and endsAt - UiKit.now() <= 60 then
		announced.oneMinute = true
		announce("OneMinute")
	end
	local now = standing(match)
	if now ~= announced.lead then
		if now == "Ahead" then
			announce("LeadTaken")
		elseif announced.lead == "Ahead" then
			announce("LeadLost")
		end
		announced.lead = now
	end
end

local function coloured(name: string?, team: string?): string
	if not name then
		return ""
	end
	local colour = UiKit.teamColour(team)
	return `<font color="#{colour:ToHex()}">{UiKit.escape(name)}</font>`
end

local function onKillFeed(
	killerName: unknown,
	killerTeam: unknown,
	victimName: unknown,
	victimTeam: unknown,
	weaponId: unknown,
	headshot: unknown,
	_effect: unknown,
	_position: unknown,
	killerUserId: unknown
)
	if typeof(victimName) ~= "string" then
		return
	end
	local weapon = if typeof(weaponId) == "string" then Registry.get(weaponId) else nil
	local how = if weapon then weapon.displayName else "died"
	if headshot == true then
		how ..= " · HS" -- Gotham has no glyph for ✛ (shows a box; Studio, 2026-12-19)
	end
	local killerText = ""
	if typeof(killerName) == "string" then
		killerText = coloured(killerName, if typeof(killerTeam) == "string" then killerTeam else nil)
		-- The killer's equipped title (M6), small and muted after the name.
		local killer = if typeof(killerUserId) == "number"
			then Players:GetPlayerByUserId(killerUserId)
			else nil
		local title = if killer then killer:GetAttribute("Title") else nil
		local item = if typeof(title) == "string" then Catalog.get("Title", title) else nil
		if item and item.text then
			killerText ..= ` <font size="12" color="#a0a09b">{UiKit.escape(item.text)}</font>`
		end
		killerText ..= "  "
	end
	local label =
		UiKit.text(feedFrame, "Entry", UDim2.new(1, 0, 0, 22), UDim2.new(), 15, Enum.TextXAlignment.Right)
	label.Text = `{killerText}<font color="#a0a09b">[{UiKit.escape(how)}]</font>  {coloured(
		victimName,
		if typeof(victimTeam) == "string" then victimTeam else nil
	)}`
	label.LayoutOrder = math.floor(os.clock() * 1000)
	table.insert(feed, { label = label, expiresAt = os.clock() + FEED_SECONDS })
	while #feed > FEED_LIMIT do
		local oldest = table.remove(feed, 1)
		if oldest then
			oldest.label:Destroy()
		end
	end
end

local function scoreLine(match: Folder): string
	local teams = string.split(tostring(match:GetAttribute("Teams") or ""), ",")
	local mine = UiKit.myTeam()
	local parts = {}
	-- Own team first, so "ours – theirs" reads the same for everyone.
	table.sort(teams, function(a, b)
		return a == mine and b ~= mine
	end)
	for _, team in teams do
		if team ~= "" then
			local score = match:GetAttribute(`Score_{team}`) or 0
			table.insert(parts, `<font color="#{UiKit.teamColour(team):ToHex()}">{score}</font>`)
		end
	end
	return table.concat(parts, "  –  ")
end

local function update(match: Folder)
	local phase = tostring(match:GetAttribute("Phase") or "Waiting")
	local endsAt = match:GetAttribute("PhaseEndsAt")
	local timeLeft = if typeof(endsAt) == "number" then UiKit.clock(endsAt - UiKit.now()) else "--:--"
	local limit = match:GetAttribute("ScoreLimit")
	topLabel.Text =
		`{scoreLine(match)}    <b>{timeLeft}</b>    <font color="#a0a09b">first to {limit or "?"}</font>`
	phaseLabel.Text = PHASE_TEXT[phase] or ""
	local respawnAt = player:GetAttribute("RespawnAt")
	local character = player.Character
	if typeof(respawnAt) == "number" then
		centreLabel.Text =
			`Respawning in {math.max(0, math.ceil(respawnAt - UiKit.now()))}  ·  B: choose weapons`
	elseif character and character:GetAttribute("SpawnProtected") then
		centreLabel.Text = "Spawn protection"
	else
		centreLabel.Text = ""
	end
	local saving = player:GetAttribute("SaveStatus")
	bannerLabel.Visible = saving == "Off"
	bannerLabel.Text = `Progress is not being saved: {UiKit.escape(
		tostring(player:GetAttribute("SaveMessage") or "unknown reason")
	)}`
	updateAnnouncements(match, phase, endsAt)
	local clock = os.clock()
	for index = #feed, 1, -1 do
		if feed[index].expiresAt <= clock then
			local expired = table.remove(feed, index)
			if expired then
				expired.label:Destroy()
			end
		end
	end
end

function MatchHud.start()
	local gui = UiKit.screen("MatchHud", 5)
	topLabel = UiKit.text(gui, "Top", UDim2.fromOffset(520, 30), UDim2.new(0.5, -260, 0, 12), 22)
	phaseLabel = UiKit.text(gui, "Phase", UDim2.fromOffset(520, 24), UDim2.new(0.5, -260, 0, 44), 16)
	UiKit.accented(phaseLabel, "TextColor3")
	-- Low on the screen, so the weapon picker (opened on death) does not cover the respawn countdown.
	centreLabel = UiKit.text(gui, "Centre", UDim2.fromOffset(520, 28), UDim2.new(0.5, -260, 1, -72), 20)
	bannerLabel = UiKit.text(gui, "SaveBanner", UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 1, -30), 15)
	bannerLabel.BackgroundTransparency = 0.2
	bannerLabel.BackgroundColor3 = Color3.fromRGB(120, 40, 30)
	bannerLabel.Visible = false
	announceLabel = UiKit.text(gui, "Announce", UDim2.fromOffset(640, 70), UDim2.new(0.5, -320, 0.3, 0), 30)
	UiKit.accented(announceLabel, "TextColor3")
	announceLabel.Visible = false
	feedFrame = Instance.new("Frame")
	feedFrame.Name = "KillFeed"
	feedFrame.BackgroundTransparency = 1
	feedFrame.Size = UDim2.fromOffset(420, FEED_LIMIT * 24)
	feedFrame.Position = UDim2.new(1, -436, 0, 16)
	feedFrame.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = feedFrame
	Remotes.event("KillFeed").OnClientEvent:Connect(onKillFeed)
	task.spawn(function()
		local match = UiKit.matchFolder()
		if not match then
			gui.Enabled = false -- test range: no match
			return
		end
		RunService.RenderStepped:Connect(function()
			update(match)
		end)
	end)
end

return MatchHud
