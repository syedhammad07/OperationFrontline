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
local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local LeadCalls = require(ReplicatedStorage.Shared.Match.LeadCalls)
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
local ANNOUNCE_STROKE = 0.6
local FEED_TOP = 16 -- pixels from the top edge
local FEED_TOP_TOUCH = 44 -- below the score, which reaches further across a phone
local BACKING = Color3.fromRGB(12, 14, 18) -- behind text that sits on the world
local BACKING_TRANSPARENCY = 0.45
local announced = {
	phase = "",
	oneMinute = false,
	lead = "Even" :: LeadCalls.Standing, -- as last announced
	leadAt = 0,
	hideAt = 0,
}

-- A dark plate just as wide as the text, so it reads against a bright wall.
local function backed(label: TextLabel)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.BackgroundColor3 = BACKING
	label.BackgroundTransparency = BACKING_TRANSPARENCY
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = label
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	padding.Parent = label
end

local function announce(kind: SoundBank.Announcement, detail: string?)
	announceLabel.Text = `<b>{AudioController.announce(kind)}</b>`
	if detail then
		-- M6 (Clearer): the start of a match says what wins it.
		announceLabel.Text ..= `\n<font size="18" color="#ebebe6">{UiKit.escape(detail)}</font>`
	end
	announceLabel.Visible = true
	announced.hideAt = os.clock() + (if detail then ANNOUNCE_SECONDS * 2 else ANNOUNCE_SECONDS)
end

-- Free For All: the local player's kills and the best of everyone else's.
local function killRace(match: Folder): (number, number)
	local mine, best = 0, 0
	local roster = match:FindFirstChild("Roster")
	for _, item in if roster then roster:GetChildren() else {} do
		local kills = item:GetAttribute("Kills")
		local count = if typeof(kills) == "number" then kills else 0
		if item.Name == `p{player.UserId}` then
			mine = count
		else
			best = math.max(best, count)
		end
	end
	return mine, best
end

local function compare(mine: number, best: number): (LeadCalls.Standing, number)
	if mine == best then
		return "Even", mine
	end
	return if mine > best then "Ahead" else "Behind", math.max(mine, best)
end

-- How the local player or their team stands, and the leader's kills.
local function standing(match: Folder): (LeadCalls.Standing, number)
	if UiKit.freeForAll() then
		return compare(killRace(match))
	end
	local mine = UiKit.myTeam()
	if not mine then
		return "Even", 0
	end
	local myScore = match:GetAttribute(`Score_{mine}`) or 0
	local best = -math.huge
	for _, team in string.split(tostring(match:GetAttribute("Teams") or ""), ",") do
		if team ~= "" and team ~= mine then
			best = math.max(best, (match:GetAttribute(`Score_{team}`) or 0) :: number)
		end
	end
	if best == -math.huge then
		return "Even", 0
	end
	return compare(myScore :: number, best)
end

local function updateAnnouncements(match: Folder, phase: string, endsAt: unknown)
	if os.clock() >= announced.hideAt then
		announceLabel.Visible = false
	end
	if phase ~= announced.phase then
		if phase == "Live" then
			local mode = tostring(match:GetAttribute("Mode") or "Team Deathmatch")
			announce("MatchStart", `{mode}: {tostring(match:GetAttribute("Goal") or "")}`)
			announced.oneMinute, announced.lead, announced.leadAt = false, "Even", 0
		elseif phase == "Results" and (UiKit.myTeam() or UiKit.freeForAll()) then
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
	local now, top = standing(match)
	local call = LeadCalls.next(announced.lead, now, top, os.clock() - announced.leadAt)
	if call then
		announce(call)
		announced.lead, announced.leadAt = now, os.clock()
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
	local how = if weapon then weapon.displayName else Melee.nameOf(weaponId) or "died"
	if headshot == true then
		how ..= ", headshot" -- Gotham has no glyph for ✛ (shows a box; Studio, 2026-12-19)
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
		UiKit.text(feedFrame, "Entry", UDim2.fromOffset(0, 22), UDim2.new(), 15, Enum.TextXAlignment.Right)
	backed(label)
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
	if UiKit.freeForAll() then
		local mine, best = killRace(match)
		return `<font color="#{UiKit.ALLY:ToHex()}">YOU {mine}</font>  –  <font color="#{UiKit.ENEMY:ToHex()}">BEST {best}</font>`
	end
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
	-- A phone has no room for the score limit beside the kill feed.
	local touch = UiKit.touch()
	local target = if touch then "" else `    <font color="#a0a09b">first to {limit or "?"}</font>`
	topLabel.Text = `{scoreLine(match)}    <b>{timeLeft}</b>{target}`
	-- Menus are see-through: keep the match text out from behind them.
	local covered = UiKit.menuOpen()
	topLabel.Visible = not covered
	phaseLabel.Visible = not covered and phaseLabel.Text ~= ""
	feedFrame.Visible = not covered
	announceLabel.TextTransparency = if covered then 1 else 0
	announceLabel.TextStrokeTransparency = if covered then 1 else ANNOUNCE_STROKE
	feedFrame.Position = UDim2.new(1, -436, 0, if touch then FEED_TOP_TOUCH else FEED_TOP)
	phaseLabel.Text = PHASE_TEXT[phase] or ""
	local respawnAt = player:GetAttribute("RespawnAt")
	local character = player.Character
	centreLabel.Visible = not covered
	if phase == "Live" and typeof(respawnAt) == "number" and respawnAt > UiKit.now() then
		centreLabel.Text = `Deploy in {math.ceil(respawnAt - UiKit.now())}`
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
	topLabel = UiKit.text(gui, "Top", UDim2.fromOffset(0, 30), UDim2.new(0.5, 0, 0, 12), 22)
	topLabel.AnchorPoint = Vector2.new(0.5, 0)
	backed(topLabel)
	phaseLabel = UiKit.text(gui, "Phase", UDim2.fromOffset(520, 24), UDim2.new(0.5, -260, 0, 44), 16)
	UiKit.accented(phaseLabel, "TextColor3")
	centreLabel = UiKit.text(gui, "Centre", UDim2.fromOffset(520, 28), UDim2.new(0.5, -260, 1, -72), 20)
	bannerLabel = UiKit.text(gui, "SaveBanner", UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 1, -30), 15)
	bannerLabel.BackgroundTransparency = 0.2
	bannerLabel.BackgroundColor3 = Color3.fromRGB(120, 40, 30)
	bannerLabel.Visible = false
	announceLabel = UiKit.text(gui, "Announce", UDim2.fromOffset(640, 70), UDim2.new(0.5, -320, 0.14, 0), 26)
	UiKit.accented(announceLabel, "TextColor3")
	announceLabel.Visible = false
	feedFrame = Instance.new("Frame")
	feedFrame.Name = "KillFeed"
	feedFrame.BackgroundTransparency = 1
	feedFrame.Size = UDim2.fromOffset(420, FEED_LIMIT * 24)
	feedFrame.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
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
