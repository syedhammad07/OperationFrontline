--!strict
-- Zones and flags as this player sees them: their own team's in blue, the
-- enemy's in orange, nobody's in white, each with a marker that shows through
-- walls. The things themselves are made by the server (ObjectiveModels).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent.Parent.UI.UiKit)

local ObjectiveView = {}

local REFRESH_SECONDS = 0.1
local NOBODY = Color3.fromRGB(230, 230, 225)
local NEAR_CENTRE = 0.09 -- of the screen's height: faded inside this, to aim past
local FAINT, CLEAR = 0.75, 0.12
local MARKER_PIXELS = 34
local OWN_HEAD_STUDS = 2 -- camera this close to one's own head: first person

type Marker = {
	gui: BillboardGui,
	plate: Frame,
	fill: Frame,
	label: TextLabel,
	distance: TextLabel,
	at: BasePart,
}

local player = Players.LocalPlayer
local markers: { [Instance]: Marker } = {}
local holder: Folder

function ObjectiveView.colour(team: unknown): Color3
	return if typeof(team) == "string" then UiKit.teamColour(team) else NOBODY
end

local function buildMarker(item: Instance, at: BasePart, height: number): Marker
	local gui = Instance.new("BillboardGui")
	gui.Name = item.Name
	gui.Adornee = at
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(110, MARKER_PIXELS + 18)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.ResetOnSpawn = false
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.AnchorPoint = Vector2.new(0.5, 0)
	plate.Position = UDim2.fromScale(0.5, 0)
	plate.Size = UDim2.fromOffset(MARKER_PIXELS, MARKER_PIXELS)
	plate.BackgroundColor3 = UiKit.PANEL
	plate.BorderSizePixel = 0
	plate.ClipsDescendants = true
	plate.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.BorderSizePixel = 0
	fill.Parent = plate
	local label = UiKit.text(plate, "Label", UDim2.fromScale(1, 1), UDim2.new(), 20)
	label.Font = UiKit.FONT_BOLD
	label.ZIndex = 2
	local distance =
		UiKit.text(gui, "Distance", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, MARKER_PIXELS + 1), 12)
	gui.Parent = holder
	return { gui = gui, plate = plate, fill = fill, label = label, distance = distance, at = at }
end

local function markerFor(item: Instance, at: BasePart, height: number): Marker
	local marker = markers[item]
	if not marker then
		marker = buildMarker(item, at, height)
		markers[item] = marker
	end
	return marker
end

local function showZone(item: BasePart)
	local owner, side = item:GetAttribute("Owner"), item:GetAttribute("Side")
	local progress = item:GetAttribute("Progress")
	local colour = ObjectiveView.colour(owner)
	for _, piece in item:GetChildren() do
		if piece:IsA("BasePart") then
			piece.Color = colour
		end
	end
	local marker = markerFor(item, item, 7)
	marker.label.Text = tostring(item:GetAttribute("Zone"))
	marker.fill.BackgroundColor3 = ObjectiveView.colour(side)
	marker.fill.Size = UDim2.fromScale(1, if typeof(progress) == "number" then progress else 0)
end

local function showFlag(model: Model)
	local pole, cloth = model:FindFirstChild("Pole"), model:FindFirstChild("Cloth")
	if not pole or not pole:IsA("BasePart") or not cloth or not cloth:IsA("BasePart") then
		return
	end
	local team, place = model:GetAttribute("FlagTeam"), model:GetAttribute("Place")
	local colour = ObjectiveView.colour(team)
	cloth.Color = colour
	local mine = model:GetAttribute("Carrier") == `p{player.UserId}`
	local camera, character = Workspace.CurrentCamera, player.Character
	local head = if character then character:FindFirstChild("Head") else nil
	local hide = mine
		and camera ~= nil
		and head ~= nil
		and head:IsA("BasePart")
		and (camera.CFrame.Position - head.Position).Magnitude < OWN_HEAD_STUDS
	pole.LocalTransparencyModifier = if hide then 1 else 0
	cloth.LocalTransparencyModifier = if hide then 1 else 0
	local marker = markerFor(model, pole, 6.5)
	marker.gui.Enabled = not mine
	marker.label.Text = "⚑"
	marker.fill.BackgroundColor3 = colour
	marker.fill.Size = UDim2.fromScale(1, if place == "Home" then 1 else 0.35)
end

local function showStand(base: BasePart)
	local rim = base:FindFirstChild("Rim")
	if rim and rim:IsA("BasePart") then
		rim.Color = ObjectiveView.colour(base:GetAttribute("StandTeam"))
	end
end

local function refresh()
	local folder = Workspace:FindFirstChild("Objectives")
	for item, marker in markers do
		if not folder or not item:IsDescendantOf(folder) then
			marker.gui:Destroy()
			markers[item] = nil
		end
	end
	for _, item in if folder then folder:GetChildren() else {} do
		if item:GetAttribute("Zone") and item:IsA("BasePart") then
			showZone(item)
		elseif item:GetAttribute("FlagTeam") and item:IsA("Model") then
			showFlag(item)
		elseif item:GetAttribute("StandTeam") and item:IsA("BasePart") then
			showStand(item)
		end
	end
end

-- Distances, and out of the way of the crosshair.
local function follow()
	local camera = Workspace.CurrentCamera
	if not camera or not next(markers) then
		return
	end
	local covered = UiKit.menuOpen()
	local centre = camera.ViewportSize / 2
	for _, marker in markers do
		local place = marker.at.Position
		local point = camera:WorldToViewportPoint(place + marker.gui.StudsOffsetWorldSpace)
		local away = (Vector2.new(point.X, point.Y) - centre).Magnitude / camera.ViewportSize.Y
		local transparency = if covered then 1 elseif away < NEAR_CENTRE then FAINT else CLEAR
		marker.plate.BackgroundTransparency = math.max(transparency, 0.35)
		marker.fill.BackgroundTransparency = transparency
		marker.label.TextTransparency = transparency
		marker.distance.TextTransparency = transparency
		marker.label.TextStrokeTransparency = if transparency == CLEAR then 0.4 else 1
		marker.distance.TextStrokeTransparency = if transparency == CLEAR then 0.4 else 1
		marker.distance.Text = `{math.round((place - camera.CFrame.Position).Magnitude)}`
	end
end

function ObjectiveView.start()
	holder = Instance.new("Folder")
	holder.Name = "OF_Objectives"
	holder.Parent = player:WaitForChild("PlayerGui")
	RunService.RenderStepped:Connect(follow)
	task.spawn(function()
		while true do
			refresh()
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return ObjectiveView
