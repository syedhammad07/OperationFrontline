--!strict
-- Enemy outlines (docs/M6_DESIGN.md, Clearer): a red outline on enemy
-- players and bots so they stand out from team-mates and the map. Drawn only
-- where the enemy is in view (DepthMode Occluded), so it never shows anyone
-- through walls. A client can show at most 31 Highlights, so only the nearest
-- MAX_OUTLINED enemies get one. Can be switched off in Settings.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)

local Outlines = {}

local MAX_OUTLINED = 30
local SCAN_SECONDS = 0.25
local MAX_DISTANCE = 400 -- studs; farther enemies are specks anyway
local ENEMY_COLOR = Color3.fromRGB(255, 70, 60)

local player = Players.LocalPlayer
local pool: { Highlight } = {}
local paused = false

function Outlines.isEnemy(model: Model): boolean
	local myTeam = player.Team
	if not myTeam then
		return true -- free-for-all: everyone else is an enemy
	end
	local owner = Players:GetPlayerFromCharacter(model)
	if owner then
		return owner.Team ~= myTeam
	end
	return model:GetAttribute("Team") ~= myTeam.Name
end

local function candidates(): { Model }
	local list: { Model } = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			table.insert(list, other.Character)
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, model in bots:GetChildren() do
			if model:IsA("Model") then
				table.insert(list, model)
			end
		end
	end
	return list
end

local function highlight(index: number, parent: Instance): Highlight
	local existing = pool[index]
	if existing then
		return existing
	end
	local created = Instance.new("Highlight")
	created.Name = `Outline{index}`
	created.FillTransparency = 1
	created.OutlineColor = ENEMY_COLOR
	created.OutlineTransparency = 0.1
	created.DepthMode = Enum.HighlightDepthMode.Occluded
	created.Enabled = false
	created.Parent = parent
	pool[index] = created
	return created
end

-- Off while the killcam plays: it hides the live soldiers.
function Outlines.setPaused(value: boolean)
	paused = value
	if value then
		for _, outline in pool do
			outline.Enabled = false
		end
	end
end

local function scan(parent: Instance)
	local enabled = SettingsClient.get().outlines and not paused
	local camera = Workspace.CurrentCamera
	type Candidate = { model: Model, distance: number }
	local chosen: { Candidate } = {}
	if enabled and camera then
		local eye = camera.CFrame.Position
		for _, model in candidates() do
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
			if
				humanoid
				and humanoid.Health > 0
				and root
				and root:IsA("BasePart")
				and Outlines.isEnemy(model)
			then
				local distance = (root.Position - eye).Magnitude
				if distance <= MAX_DISTANCE then
					table.insert(chosen, { model = model, distance = distance })
				end
			end
		end
		table.sort(chosen, function(a: Candidate, b: Candidate): boolean
			return a.distance < b.distance
		end)
	end
	for index = 1, MAX_OUTLINED do
		local entry = chosen[index]
		if entry then
			local outline = highlight(index, parent)
			outline.Adornee = entry.model
			outline.Enabled = true
		elseif pool[index] then
			pool[index].Enabled = false
			pool[index].Adornee = nil
		end
	end
end

function Outlines.start()
	local folder = Instance.new("Folder")
	folder.Name = "OF_Outlines"
	folder.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		while true do
			scan(folder)
			task.wait(SCAN_SECONDS)
		end
	end)
end

return Outlines
