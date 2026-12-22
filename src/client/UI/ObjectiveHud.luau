--!strict
-- Under the score: who holds zones A, B and C, or where the two flags are,
-- and a line that says what just happened to them and what to do about it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local ObjectiveView = require(script.Parent.Parent.Effects.ObjectiveView)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local UiKit = require(script.Parent.UiKit)

local ObjectiveHud = {}

local ZONES = { "A", "B", "C" }
local CHIP = 32
local GAP = 8
local TOP = 48 -- pixels: below the score
local FLAG_CHIP_WIDTH = 170
local NEWS_SECONDS = 3
local PLACE_TEXT: { [string]: string } = { Home = "AT HOME", Carried = "TAKEN", Dropped = "DROPPED" }

type Chip = { frame: Frame, fill: Frame, label: TextLabel, stroke: UIStroke }

local player = Players.LocalPlayer
local zoneChips: { [string]: Chip } = {}
local flagChips: { Chip } = {} -- ours, theirs
local newsLabel: TextLabel
local newsUntil = 0

local function chip(parent: Instance, name: string, width: number, x: number): Chip
	local frame = UiKit.panel(
		parent,
		name,
		UDim2.fromOffset(width, CHIP),
		UDim2.new(0.5, x, 0, TOP),
		Vector2.new(0.5, 0)
	)
	frame.ClipsDescendants = true
	frame.Visible = false
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.BackgroundTransparency = 0.25
	fill.BorderSizePixel = 0
	fill.Parent = frame
	local label = UiKit.text(frame, "Label", UDim2.fromScale(1, 1), UDim2.new(), 18)
	label.Font = UiKit.FONT_BOLD
	label.ZIndex = 2
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = frame
	return { frame = frame, fill = fill, label = label, stroke = stroke }
end

local function showZones(folder: Instance?, visible: boolean)
	for letter, item in zoneChips do
		local zone = if folder then folder:FindFirstChild(`Zone_{letter}`) else nil
		item.frame.Visible = visible and zone ~= nil
		if zone then
			local progress = zone:GetAttribute("Progress")
			item.fill.Size = UDim2.fromScale(1, if typeof(progress) == "number" then progress else 0)
			item.fill.BackgroundColor3 = ObjectiveView.colour(zone:GetAttribute("Side"))
			item.stroke.Color = ObjectiveView.colour(zone:GetAttribute("Owner"))
			item.label.Text = if zone:GetAttribute("Contested") then `{letter}!` else letter
		end
	end
end

local function showFlags(folder: Instance?, visible: boolean)
	local mine = UiKit.myTeam()
	for _, item in flagChips do
		item.frame.Visible = false
	end
	for _, model in if folder then folder:GetChildren() else {} do
		local team = model:GetAttribute("FlagTeam")
		if team then
			local ours = team == mine
			local item = flagChips[if ours then 1 else 2]
			local carried = model:GetAttribute("Carrier") == `p{player.UserId}`
			local place = PLACE_TEXT[tostring(model:GetAttribute("Place"))] or ""
			item.frame.Visible = visible
			item.stroke.Color = ObjectiveView.colour(team)
			item.fill.BackgroundColor3 = ObjectiveView.colour(team)
			item.fill.Size = UDim2.new(1, 0, 0, 4)
			item.label.TextSize = 13
			item.label.Text =
				`{if ours then "OUR FLAG" else "ENEMY FLAG"}  <b>{if carried then "WITH YOU" else place}</b>`
		end
	end
end

-- What to say, and whether it is good news for this player.
local function newsFor(kind: string, team: string, zone: string): (string?, boolean)
	local ours = team == UiKit.myTeam()
	if kind == "ZoneCaptured" then
		return if ours then `WE TOOK {zone}` else `THE ENEMY TOOK {zone}`, ours
	elseif kind == "ZoneLost" then
		return if ours then nil else `WE LOST {zone}`, ours
	elseif kind == "FlagTaken" then
		return if ours then "WE HAVE THEIR FLAG" else "THE ENEMY HAS OUR FLAG", ours
	elseif kind == "FlagDropped" then
		return if ours then "OUR FLAG WAS DROPPED: TOUCH IT TO RETURN IT" else "THEIR FLAG WAS DROPPED", ours
	elseif kind == "FlagReturned" then
		return if ours then "OUR FLAG IS BACK" else "THEIR FLAG IS BACK", ours
	elseif kind == "FlagCaptured" then
		return if ours then "WE CAPTURED THEIR FLAG" else "THE ENEMY CAPTURED OUR FLAG", ours
	end
	return nil, false
end

local function onNews(kind: unknown, team: unknown, zone: unknown)
	local text, good = newsFor(tostring(kind), tostring(team), tostring(zone))
	if not text then
		return
	end
	newsLabel.Text = `<b>{text}</b>`
	newsLabel.TextColor3 = if good then UiKit.ALLY else UiKit.ENEMY
	newsUntil = os.clock() + NEWS_SECONDS
	AudioController.announce(if good then "LeadTaken" else "LeadLost") -- just its rising or falling tone
end

local function carrying(folder: Instance?): boolean
	for _, model in if folder then folder:GetChildren() else {} do
		if model:GetAttribute("Carrier") == `p{player.UserId}` then
			return true
		end
	end
	return false
end

local function update()
	local folder = Workspace:FindFirstChild("Objectives")
	local visible = not UiKit.menuOpen()
	showZones(folder, visible)
	showFlags(folder, visible)
	if os.clock() >= newsUntil then
		newsLabel.TextColor3 = UiKit.ACCENT
		newsLabel.Text = if carrying(folder) then "<b>TAKE THE FLAG TO YOUR OWN</b>" else ""
	end
	newsLabel.Visible = visible and folder ~= nil and newsLabel.Text ~= ""
end

function ObjectiveHud.start()
	local gui = UiKit.screen("ObjectiveHud", 5)
	for index, letter in ZONES do
		zoneChips[letter] = chip(gui, letter, CHIP, (index - 2) * (CHIP + GAP))
	end
	flagChips[1] = chip(gui, "OurFlag", FLAG_CHIP_WIDTH, -(FLAG_CHIP_WIDTH + GAP) / 2)
	flagChips[2] = chip(gui, "EnemyFlag", FLAG_CHIP_WIDTH, (FLAG_CHIP_WIDTH + GAP) / 2)
	newsLabel =
		UiKit.text(gui, "News", UDim2.fromOffset(600, 24), UDim2.new(0.5, -300, 0, TOP + CHIP + 6), 17)
	newsLabel.TextStrokeTransparency = 0.4
	Remotes.event("Objective").OnClientEvent:Connect(onNews)
	RunService.RenderStepped:Connect(update)
end

return ObjectiveHud
