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
local UiKit = require(script.Parent.UiKit)

local SettingsPanel = {}

local PAGES = Settings.PAGES :: { [string]: { string } }

local ROW_HEIGHT = 34
local PREVIEW_WEAPON = "KR7"

type Row = { key: string, value: TextLabel }

local page = "Sound"
local rows: { Row } = {}
local list: ScrollingFrame
local tabs: { [string]: TextButton } = {}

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
	end
	for name, tab in tabs do
		tab.TextColor3 = if name == page then UiKit.ACCENT else UiKit.MUTED
	end
end

local function change(key: string, direction: number)
	SettingsClient.step(key, direction)
	refreshValues()
	preview(key)
end

local function buildRow(key: string, order: number)
	local frame = Instance.new("Frame")
	frame.Name = key
	frame.BackgroundTransparency = if order % 2 == 0 then 0.85 else 1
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
		"<"
	local value = UiKit.text(frame, "Value", UDim2.new(0.5, -76, 1, 0), UDim2.new(0.5, 34, 0, 0), 16)
	value.Font = UiKit.FONT_BOLD
	UiKit.button(frame, "More", UDim2.fromOffset(30, 26), UDim2.new(1, -38, 0, 4), function()
		change(key, 1)
	end).Text =
		">"
	table.insert(rows, { key = key, value = value })
end

local function showPage(name: string)
	page = name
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
		tab.Text = string.upper(name)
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
