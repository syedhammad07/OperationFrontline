--!strict
-- The Soldier page of the home screen (docs/M7_LOOK_DESIGN.md): build the
-- soldier you play as: man or woman, face, skin tone, hair, facial hair and
-- expression, all free. Arrows step through each list; the server saves the
-- look and builds a 3D preview (ReplicatedStorage.SoldierPreviews/<UserId>),
-- shown here turning slowly with its expression playing. Two more tabs hold the
-- outfits and headgear (WardrobeGrid), tried on the same soldier.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Soldier = require(ReplicatedStorage.Shared.Cosmetics.Soldier)
local SoldierGear = require(ReplicatedStorage.Shared.Cosmetics.SoldierGear)
local SoldierKit = require(ReplicatedStorage.Shared.Cosmetics.SoldierKit)

local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local UiKit = require(script.Parent.UiKit)
local WardrobeGrid = require(script.Parent.WardrobeGrid)

local SoldierPanel = {}

-- Opens one of TABS; set when the page is built.
SoldierPanel.showTab = function(_name: string) end

type Row = { slot: Soldier.Slot, label: string }
type RowView = { name: TextLabel, image: ImageLabel, swatch: Frame, left: TextButton, right: TextButton }

local ROWS: { Row } = {
	{ slot = "body", label = "Soldier" },
	{ slot = "face", label = "Face" },
	{ slot = "skin", label = "Skin" },
	{ slot = "hair", label = "Hair" },
	{ slot = "facialHair", label = "Facial hair" },
	{ slot = "expression", label = "Expression" },
}
local ROW_HEIGHT = 52
local TABS = { "Face", "Outfit", "Headgear" }
local TAB_NAMES: { [string]: string } = { Face = "Face", Outfit = "Outfits", Headgear = "Headgear" }
local TAB_HEIGHT = 40
local STATUS_HEIGHT = 44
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

-- Dresses the soldier on show here and now, without asking the server: for
-- trying on clothes the player may not own.
local function wear(model: Model, worn: WardrobeGrid.Worn)
	local kit = SoldierKit.of(worn.outfit, worn.headgear)
	SoldierGear.fit(model, kit, true)
	local colors = model:FindFirstChildOfClass("BodyColors")
	if colors then
		colors.TorsoColor3, colors.LeftArmColor3, colors.RightArmColor3 = kit.shirt, kit.shirt, kit.shirt
		colors.LeftLegColor3, colors.RightLegColor3 = kit.pants, kit.pants
	end
	for _, accessory in model:GetChildren() do
		local handle = if accessory:IsA("Accessory") then accessory:FindFirstChild("Handle") else nil
		if handle and handle:IsA("BasePart") then
			local hair = (accessory :: Accessory).AccessoryType == Enum.AccessoryType.Hair
			local hidden = if hair then SoldierKit.hidesHair(kit) else SoldierKit.hidesBeard(kit)
			handle.Transparency = if hidden then 1 else 0
		end
	end
end

local function showModel(source: Model)
	if shown then
		shown:Destroy()
	end
	local model = source:Clone()
	model.Parent = world
	shown = model
	if WardrobeGrid.isTrying() then
		wear(model, WardrobeGrid.shown())
	end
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

local function buildTabs(parent: Frame, pages: { [string]: GuiObject })
	local buttons: { [string]: TextButton } = {}
	local function choose(wanted: string)
		for name, page in pages do
			page.Visible = name == wanted
			UiKit.setTab(buttons[name], name == wanted)
		end
	end
	for index, name in TABS do
		local button = UiKit.button(
			parent,
			`Tab{name}`,
			UDim2.fromOffset(120, 30),
			UDim2.fromOffset((index - 1) * 126, 0),
			function()
				choose(name)
			end
		)
		button.Text = TAB_NAMES[name]
		buttons[name] = button
	end
	SoldierPanel.showTab = choose
	choose(TABS[1])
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
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Position = UDim2.fromOffset(0, TAB_HEIGHT)
	face.Size = UDim2.new(1, 0, 1, -TAB_HEIGHT - STATUS_HEIGHT)
	face.Parent = rows
	for index, row in ROWS do
		buildRow(face, row, index)
	end
	buildTabs(rows, {
		Face = face,
		Outfit = WardrobeGrid.build(rows, "Outfit", TAB_HEIGHT, STATUS_HEIGHT),
		Headgear = WardrobeGrid.build(rows, "Headgear", TAB_HEIGHT, STATUS_HEIGHT),
	})
	local random = UiKit.button(
		face,
		"Randomise",
		UDim2.fromOffset(160, 36),
		UDim2.fromOffset(130, #ROWS * ROW_HEIGHT),
		function()
			changed(Soldier.random(Random.new()))
		end
	)
	random.Text = "Randomise"
	statusLabel = UiKit.text(
		rows,
		"Status",
		UDim2.new(1, 0, 0, STATUS_HEIGHT - 4),
		UDim2.new(0, 0, 1, -STATUS_HEIGHT + 4),
		14,
		Enum.TextXAlignment.Left
	)
	statusLabel.TextWrapped = true
	statusLabel.TextColor3 = UiKit.MUTED
	statusLabel.Text =
		"Every face, hair and expression is free. This soldier is what everyone sees in a match."
	WardrobeGrid.connect(function(worn)
		if shown then
			wear(shown, worn)
		end
	end, function(text)
		statusLabel.Text = text
	end)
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
			WardrobeGrid.stopTrying()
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
