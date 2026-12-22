--!strict
-- The Soldier page of the home screen (docs/M7_LOOK_DESIGN.md): build the
-- soldier you play as: man or woman, face, skin tone, hair, facial hair and
-- expression, all free. Arrows step through each list; the server saves the
-- look and builds a 3D preview (ReplicatedStorage.SoldierPreviews/<UserId>),
-- shown here turning slowly with its expression playing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Soldier = require(ReplicatedStorage.Shared.Cosmetics.Soldier)

local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local UiKit = require(script.Parent.UiKit)

local SoldierPanel = {}

type Row = { slot: Soldier.Slot, label: string }
type RowView = { name: TextLabel, image: ImageLabel, swatch: Frame, left: TextButton, right: TextButton }

local ROWS: { Row } = {
	{ slot = "body", label = "SOLDIER" },
	{ slot = "face", label = "FACE" },
	{ slot = "skin", label = "SKIN" },
	{ slot = "hair", label = "HAIR" },
	{ slot = "facialHair", label = "FACIAL HAIR" },
	{ slot = "expression", label = "EXPRESSION" },
}
local ROW_HEIGHT = 58
local SEND_DELAY = 0.35 -- seconds after the last click before the look is sent
local SWAY_SPEED = 0.6 -- radians per second
local SWAY = math.rad(50) -- how far the soldier turns either way from facing you
local PREVIEW_FOLDER = "SoldierPreviews"
local HEAD_WAIT = 10 -- seconds to wait for a preview's head to replicate
local LATE_CHILD_DELAY = 0.2 -- seconds to gather late children before re-showing
local CAMERA_DISTANCE = 11 -- studs from the soldier: head to boots fits the frame
local CAMERA_DROP = 1.4 -- the camera aims this far below the head (mid-body)

local player = Players.LocalPlayer
local draft: Soldier.Look = Soldier.DEFAULT
local pendingSince: number? = nil
local remote: RemoteEvent
local statusLabel: TextLabel
local world: WorldModel
local shown: Model? = nil
local turn = 0
local clock = 0
local rowViews: { [string]: RowView } = {}

local function choicesFor(slot: Soldier.Slot): { Soldier.Option }
	if slot == "face" then
		return Soldier.facesFor(draft.body)
	end
	return Soldier.options(slot)
end

local function beardBuiltIn(): boolean
	local face = Soldier.option("face", draft.face)
	return face ~= nil and face.beard == true
end

local function redrawRows()
	for _, row in ROWS do
		local view = rowViews[row.slot]
		local option = Soldier.option(row.slot, (draft :: any)[row.slot])
		local locked = row.slot == "facialHair" and beardBuiltIn()
		view.name.Text = if locked
			then "Built into the face"
			elseif option then UiKit.escape(option.name)
			else "?"
		view.left.Visible = not locked
		view.right.Visible = not locked
		local assetId = if option and not locked then option.assetId else nil
		view.image.Visible = assetId ~= nil
		view.image.Image = if assetId then `rbxthumb://type=Asset&id={assetId}&w=150&h=150` else ""
		local rgb = if option then option.rgb else nil
		view.swatch.Visible = rgb ~= nil
		if rgb then
			view.swatch.BackgroundColor3 = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		end
	end
end

local function changed(look: Soldier.Look)
	draft = look
	pendingSince = UiKit.now()
	statusLabel.Text = "Saving..."
	redrawRows()
end

local function step(slot: Soldier.Slot, direction: number)
	local list = choicesFor(slot)
	local index = 1
	for i, option in list do
		if option.key == (draft :: any)[slot] then
			index = i
			break
		end
	end
	local nextKey = list[(index - 1 + direction) % #list + 1].key
	local raw: { [string]: string } = table.clone(draft :: any)
	raw[slot] = nextKey
	if slot == "body" then
		-- A new body starts from its own face and hair.
		local defaults: { [string]: string } = (
			if nextKey == "Woman" then Soldier.WOMAN_DEFAULT else Soldier.DEFAULT
		) :: any
		raw.face = defaults.face
		raw.hair = defaults.hair
		raw.facialHair = "None"
	end
	changed(Soldier.sanitize(raw))
end

local function showModel(source: Model)
	if shown then
		shown:Destroy()
	end
	local model = source:Clone()
	model.Parent = world
	shown = model
	-- Play the expression: the mood animation sits under the disabled Animate script.
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animate = model:FindFirstChild("Animate")
	local moodFolder = animate and animate:FindFirstChild("mood")
	local mood = moodFolder and moodFolder:FindFirstChildOfClass("Animation")
	if humanoid and mood then
		local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = humanoid
		pcall(function()
			local track = (animator :: Animator):LoadAnimation(mood :: Animation)
			track.Looped = true
			track:Play()
		end)
	end
end

local function watchPreviews()
	local folder = ReplicatedStorage:WaitForChild(PREVIEW_FOLDER, math.huge) :: Folder
	local name = tostring(player.UserId)
	-- A model's children can reach the client after the model itself (the head
	-- and hair often do), so show it once the head is in and again, shortly
	-- after, whenever a late child lands.
	local function consider(child: Instance)
		if child.Name ~= name or not child:IsA("Model") then
			return
		end
		local source = child :: Model
		local refreshQueued = false
		source.ChildAdded:Connect(function()
			if refreshQueued then
				return
			end
			refreshQueued = true
			task.delay(LATE_CHILD_DELAY, function()
				refreshQueued = false
				if source.Parent == folder then
					showModel(source)
				end
			end)
		end)
		task.spawn(function()
			source:WaitForChild("Head", HEAD_WAIT)
			if source.Parent == folder then
				showModel(source)
			end
		end)
	end
	folder.ChildAdded:Connect(consider)
	local existing = folder:FindFirstChild(name)
	if existing then
		consider(existing)
	end
end

local function placeCamera(camera: Camera)
	local model = shown
	local head = model and model:FindFirstChild("Head")
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not model or not head or not head:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return
	end
	model:PivotTo(CFrame.new(root.Position) * CFrame.Angles(0, turn, 0))
	local target = head.Position - Vector3.new(0, CAMERA_DROP, 0)
	camera.CFrame = CFrame.lookAt(target + Vector3.new(0, 0.6, CAMERA_DISTANCE), target)
end

local function buildRow(parent: Frame, row: Row, index: number)
	local y = (index - 1) * ROW_HEIGHT
	local label = UiKit.text(parent, `{row.slot}Label`, UDim2.fromOffset(130, 40), UDim2.fromOffset(0, y), 15)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = UiKit.MUTED
	label.Text = `<b>{row.label}</b>`
	local left = UiKit.button(
		parent,
		`{row.slot}Prev`,
		UDim2.fromOffset(40, 40),
		UDim2.fromOffset(130, y),
		function()
			step(row.slot, -1)
		end
	)
	left.Text = "◀"
	local image = Instance.new("ImageLabel")
	image.Name = `{row.slot}Image`
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromOffset(44, 44)
	image.Position = UDim2.fromOffset(178, y - 2)
	image.Parent = parent
	local swatch = Instance.new("Frame")
	swatch.Name = `{row.slot}Swatch`
	swatch.Size = UDim2.fromOffset(30, 30)
	swatch.Position = UDim2.fromOffset(185, y + 5)
	swatch.BorderSizePixel = 0
	swatch.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = swatch
	local name = UiKit.text(parent, `{row.slot}Name`, UDim2.fromOffset(170, 40), UDim2.fromOffset(228, y), 16)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local right = UiKit.button(
		parent,
		`{row.slot}Next`,
		UDim2.fromOffset(40, 40),
		UDim2.fromOffset(402, y),
		function()
			step(row.slot, 1)
		end
	)
	right.Text = "▶"
	rowViews[row.slot] = { name = name, image = image, swatch = swatch, left = left, right = right }
end

local function buildPreview(parent: Frame): Camera
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Preview"
	viewport.Size = UDim2.fromOffset(260, 400)
	viewport.BackgroundColor3 = Color3.fromRGB(28, 32, 36)
	viewport.BackgroundTransparency = 0.2
	viewport.Ambient = Color3.fromRGB(150, 150, 150)
	viewport.LightColor = Color3.fromRGB(255, 244, 230)
	viewport.LightDirection = Vector3.new(-0.4, -0.6, -1)
	viewport.Parent = parent
	world = Instance.new("WorldModel")
	world.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 32
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	return camera
end

local function syncFromProfile()
	if not pendingSince then
		draft = ProfileClient.get().equipped.soldier
		redrawRows()
	end
end

function SoldierPanel.build(parent: Frame)
	remote = Remotes.event("EquipSoldier")
	local camera = buildPreview(parent)
	local rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.Position = UDim2.fromOffset(284, 0)
	rows.Size = UDim2.new(1, -284, 1, 0)
	rows.Parent = parent
	for index, row in ROWS do
		buildRow(rows, row, index)
	end
	local random = UiKit.button(
		rows,
		"Randomise",
		UDim2.fromOffset(160, 40),
		UDim2.fromOffset(130, #ROWS * ROW_HEIGHT + 6),
		function()
			changed(Soldier.random(Random.new()))
		end
	)
	random.Text = "RANDOMISE"
	statusLabel = UiKit.text(
		rows,
		"Status",
		UDim2.new(1, 0, 0, 40),
		UDim2.fromOffset(0, #ROWS * ROW_HEIGHT + 52),
		14,
		Enum.TextXAlignment.Left
	)
	statusLabel.TextWrapped = true
	statusLabel.TextColor3 = UiKit.MUTED
	statusLabel.Text = "Every option is free. Your soldier is what everyone sees in a match."
	remote.OnClientEvent:Connect(function(ok: unknown, message: unknown)
		if pendingSince then
			return -- a newer change is on its way
		end
		statusLabel.Text = if ok == true
			then "Saved. You're wearing this soldier."
			else `Not saved: {UiKit.escape(if typeof(message) == "string" then message else "try again")}`
	end)
	ProfileClient.onChanged(syncFromProfile)
	parent:GetPropertyChangedSignal("Visible"):Connect(function()
		if parent.Visible then
			syncFromProfile()
			remote:FireServer(draft) -- an unchanged look still rebuilds the preview
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if pendingSince and UiKit.now() - pendingSince >= SEND_DELAY then
			pendingSince = nil
			remote:FireServer(draft)
		end
		if parent.Visible then
			clock += dt
			turn = math.pi + math.sin(clock * SWAY_SPEED) * SWAY
			placeCamera(camera)
		end
	end)
	syncFromProfile()
	task.spawn(watchPreviews)
end

return SoldierPanel
