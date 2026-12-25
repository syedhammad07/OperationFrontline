--!strict
-- The Settings page of the home screen (docs/M6_DESIGN.md, Settings): three
-- tabs (Sound, Display, Crosshair), one row per setting with its current
-- value between "<" and ">" arrows. A change applies at once and is saved a
-- moment later (SettingsClient). Changing a sound choice plays it, so the
-- player hears what they picked.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Settings = require(ReplicatedStorage.Shared.Settings.Settings)

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local SettingsClient = require(script.Parent.Parent.Settings.SettingsClient)
local CrosshairView = require(script.Parent.CrosshairView)
local UiKit = require(script.Parent.UiKit)

local SettingsPanel = {}

local PAGES = Settings.PAGES :: { [string]: { string } }

local ROW_HEIGHT = 34
local PREVIEW_WEAPON = "KR7"

type Row = { key: string, value: TextLabel, fill: Frame? }

local page = "Sound"
local rows: { Row } = {}
local list: ScrollingFrame
local tabs: { [string]: TextButton } = {}
local sample: Frame
local samples: { CrosshairView.View } = {}
local SAMPLE_HEIGHT = 84
local SAMPLE_SHADES = { Color3.fromRGB(214, 204, 186), Color3.fromRGB(44, 48, 54) }

local function preview(key: string)
	if key == "hitSound" or key == "interface" then
		AudioController.hit("Body")
	elseif key == "killSound" then
		AudioController.hit("Kill")
	elseif key == "gunPack" or key == "weapons" then
		local weapon = Registry.get(PREVIEW_WEAPON)
		if weapon then
			AudioController.shot(weapon :: any)
		end
	elseif key == "master" or key == "effects" or key == "muted" then
		AudioController.ui("Select")
	end
end

local function refreshValues()
	local current = SettingsClient.get()
	for _, row in rows do
		row.value.Text = UiKit.escape(Settings.display(current, row.key))
		if row.fill then
			row.fill.Size = UDim2.fromScale(math.clamp((current :: any)[row.key], 0, 1), 1)
		end
	end
	for _, view in samples do
		CrosshairView.draw(view, current, {
			gap = current.crosshairGap,
			color = CrosshairView.color(current),
			visible = page == "Crosshair",
		})
	end
	for name, tab in tabs do
		UiKit.setTab(tab, name == page)
	end
end

local function change(key: string, direction: number)
	SettingsClient.step(key, direction)
	refreshValues()
	preview(key)
end

-- Volumes and the like, which run from nothing to full.
local function isShare(key: string): boolean
	local field = Settings.SPEC[key] :: any
	return field ~= nil and field.kind == "number" and field.min == 0 and field.max == 1
end

-- A thin bar under the value, filled as far as the setting is turned up.
local function buildBar(row: Frame): Frame
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Color3.fromRGB(58, 62, 68)
	track.Position = UDim2.new(0.5, 44, 1, -7)
	track.Size = UDim2.new(0.5, -96, 0, 3)
	track.Parent = row
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	UiKit.accented(fill, "BackgroundColor3")
	return fill
end

local function buildRow(key: string, order: number)
	local frame = Instance.new("Frame")
	frame.Name = key
	frame.BackgroundTransparency = if order % 2 == 0 then 0.95 else 1
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BorderSizePixel = 0
	frame.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
	frame.LayoutOrder = order
	frame.Parent = list
	local label = UiKit.text(
		frame,
		"Label",
		UDim2.new(0.5, -12, 1, 0),
		UDim2.fromOffset(12, 0),
		16,
		Enum.TextXAlignment.Left
	)
	label.Text = UiKit.escape(Settings.LABELS[key] or key)
	UiKit.button(frame, "Less", UDim2.fromOffset(30, 26), UDim2.new(0.5, 0, 0, 4), function()
		change(key, -1)
	end).Text =
		"◀"
	local value = UiKit.text(frame, "Value", UDim2.new(0.5, -76, 1, 0), UDim2.new(0.5, 34, 0, 0), 16)
	value.Font = UiKit.FONT_BOLD
	UiKit.button(frame, "More", UDim2.fromOffset(30, 26), UDim2.new(1, -38, 0, 4), function()
		change(key, 1)
	end).Text =
		"▶"
	table.insert(rows, { key = key, value = value, fill = if isShare(key) then buildBar(frame) else nil })
end

local function showPage(name: string)
	page = name
	local top = if name == "Crosshair" then 40 + SAMPLE_HEIGHT + 6 else 40
	sample.Visible = name == "Crosshair"
	list.Position = UDim2.fromOffset(0, top)
	list.Size = UDim2.new(1, 0, 1, -top)
	for _, row in rows do
		local frame = row.value.Parent
		if frame then
			frame:Destroy()
		end
	end
	table.clear(rows)
	for order, key in PAGES[name] or {} do
		buildRow(key, order)
	end
	list.CanvasPosition = Vector2.zero
	refreshValues()
end

-- The crosshair as it will look, on a pale wall and in a dark room.
local function buildSample(parent: Frame)
	sample = Instance.new("Frame")
	sample.Name = "Sample"
	sample.BackgroundTransparency = 1
	sample.Position = UDim2.fromOffset(0, 40)
	sample.Size = UDim2.new(1, -8, 0, SAMPLE_HEIGHT)
	sample.Parent = parent
	for index, shade in SAMPLE_SHADES do
		local half = Instance.new("Frame")
		half.Name = `Shade{index}`
		half.BorderSizePixel = 0
		half.BackgroundColor3 = shade
		half.Position = UDim2.fromScale((index - 1) / #SAMPLE_SHADES, 0)
		half.Size = UDim2.fromScale(1 / #SAMPLE_SHADES, 1)
		half.ClipsDescendants = true
		half.Parent = sample
		table.insert(samples, CrosshairView.new(half))
	end
end

-- Builds the page inside `parent` (fills it).
function SettingsPanel.build(parent: Frame)
	local x = 0
	for _, name in Settings.PAGE_ORDER do
		local tab = UiKit.button(
			parent,
			`Tab{name}`,
			UDim2.fromOffset(120, 30),
			UDim2.fromOffset(x, 0),
			function()
				showPage(name)
			end
		)
		tab.Text = name
		tabs[name] = tab
		x += 128
	end
	list = Instance.new("ScrollingFrame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, 40)
	list.Size = UDim2.new(1, 0, 1, -40)
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = list
	buildSample(parent)
	showPage(page)
	SettingsClient.onChanged(function()
		refreshValues()
	end)
	UiKit.onTheme(refreshValues)
end

-- For Studio tests: switches tab and changes one setting as a click would.
function SettingsPanel.devStep(key: string, direction: number)
	change(key, direction)
end

function SettingsPanel.showPage(name: string)
	if PAGES[name] then
		showPage(name)
	end
end

return SettingsPanel
