--!strict
-- Small name markers over team-mates (AUDIT_2026-12-22, B-28: Roblox's own
-- name tags covered the crosshair, and showed enemies' names too). Drawn
-- through walls so players know where their team is, small, and almost
-- invisible near the crosshair so they never hide what is being aimed at.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent.Parent.UI.UiKit)

local TeamTags = {}

local MAX_DISTANCE = 220
local SCAN_SECONDS = 0.3
local NEAR_CENTRE = 0.12 -- of the screen's height: faded inside this
local HIDDEN, SHOWN = 0.9, 0.15

type Tag = { gui: BillboardGui, name: TextLabel, mark: TextLabel, head: BasePart }

local player = Players.LocalPlayer
local tags: { [Model]: Tag } = {}
local holder: Folder

local function teamOf(model: Model): (string?, string)
	local owner = Players:GetPlayerFromCharacter(model)
	if owner then
		return if owner.Team then owner.Team.Name else nil, owner.DisplayName
	end
	local team = model:GetAttribute("Team")
	return if typeof(team) == "string" then team else nil, model.Name
end

local function build(model: Model, head: BasePart, name: string): Tag
	local gui = Instance.new("BillboardGui")
	gui.Name = `Tag_{model.Name}`
	gui.Adornee = head
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(120, 26)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	gui.MaxDistance = MAX_DISTANCE
	gui.ResetOnSpawn = false
	local label = UiKit.text(gui, "Name", UDim2.new(1, 0, 0, 14), UDim2.new(), 12)
	label.Text = UiKit.escape(name)
	label.TextColor3 = UiKit.ALLY
	local mark = UiKit.text(gui, "Mark", UDim2.new(1, 0, 0, 10), UDim2.fromOffset(0, 14), 10)
	mark.Text = "▼"
	mark.TextColor3 = UiKit.ALLY
	gui.Parent = holder
	return { gui = gui, name = label, mark = mark, head = head }
end

local function remove(model: Model)
	local tag = tags[model]
	if tag then
		tags[model] = nil
		tag.gui:Destroy()
	end
end

local function scan()
	local mine = UiKit.myTeam()
	local wanted: { [Model]: boolean } = {}
	local function consider(model: Instance?)
		if not mine or not model or not model:IsA("Model") or model == player.Character then
			return
		end
		local team, name = teamOf(model)
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local head = model:FindFirstChild("Head")
		if team ~= mine or not humanoid or humanoid.Health <= 0 or not head or not head:IsA("BasePart") then
			return
		end
		wanted[model] = true
		if not tags[model] then
			tags[model] = build(model, head, name)
		end
	end
	for _, other in Players:GetPlayers() do
		consider(other.Character)
	end
	local bots = Workspace:FindFirstChild("Bots")
	for _, model in if bots then bots:GetChildren() else {} do
		consider(model)
	end
	for model in tags do
		if not wanted[model] then
			remove(model)
		end
	end
end

local function fade()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local centre = camera.ViewportSize / 2
	for _, tag in tags do
		local point = camera:WorldToViewportPoint(tag.head.Position)
		local away = (Vector2.new(point.X, point.Y) - centre).Magnitude / camera.ViewportSize.Y
		local transparency = if away < NEAR_CENTRE then HIDDEN else SHOWN
		tag.name.TextTransparency = transparency
		tag.name.TextStrokeTransparency = if transparency == HIDDEN then 1 else 0.7
		tag.mark.TextTransparency = transparency
	end
end

function TeamTags.start()
	holder = Instance.new("Folder")
	holder.Name = "OF_TeamTags"
	holder.Parent = player:WaitForChild("PlayerGui")
	RunService.RenderStepped:Connect(fade)
	task.spawn(function()
		while true do
			scan()
			task.wait(SCAN_SECONDS)
		end
	end)
end

return TeamTags
