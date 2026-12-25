--!strict
-- The numbers column of the loadout screen: one bar per stat, longer is
-- better, against something to compare with. What the choice gains is green,
-- what it gives up is red, and an arrow says the same without colour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiKit = require(script.Parent.UiKit)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)
local WeaponStats = require(ReplicatedStorage.Shared.Weapons.WeaponStats)

local StatPanel = {}

type RowView = { value: TextLabel, fill: Frame, change: Frame }

local ROW_HEIGHT = 36
local BAR_COLOUR = Color3.fromRGB(196, 200, 204)

local caption: TextLabel
local views: { [string]: RowView } = {}

local function bar(parent: Instance, name: string, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(0, 1)
	frame.Parent = parent
	return frame
end

local function buildRow(list: Instance, row: WeaponStats.Row, order: number)
	local holder = Instance.new("Frame")
	holder.Name = row.id
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, -10, 0, ROW_HEIGHT)
	holder.LayoutOrder = order
	holder.Parent = list
	local label =
		UiKit.text(holder, "Label", UDim2.new(1, 0, 0, 20), UDim2.new(), 14, Enum.TextXAlignment.Left)
	label.Text = row.label
	local value =
		UiKit.text(holder, "Value", UDim2.new(1, 0, 0, 20), UDim2.new(), 14, Enum.TextXAlignment.Right)
	value.Font = UiKit.FONT_BOLD
	local track = bar(holder, "Track", UiKit.CARD)
	track.Size = UDim2.new(1, 0, 0, 6)
	track.Position = UDim2.fromOffset(0, 23)
	views[row.id] = {
		value = value,
		fill = bar(track, "Fill", BAR_COLOUR),
		change = bar(track, "Change", UiKit.GOOD),
	}
end

local function hex(color: Color3): string
	return `#{color:ToHex()}`
end

-- Shows `config`, compared with `against` when there is something to compare.
function StatPanel.show(config: WeaponConfig.Config, against: WeaponConfig.Config?, note: string)
	caption.Text = note
	local others: { [string]: WeaponStats.Row } = {}
	if against then
		for _, row in WeaponStats.rows(against) do
			others[row.id] = row
		end
	end
	for _, row in WeaponStats.rows(config) do
		local view = views[row.id]
		local other = others[row.id]
		local verdict = if other then WeaponStats.compare(row.id, row.value, other.value) else 0
		local before = if other then other.score else row.score
		local low, high = math.min(before, row.score), math.max(before, row.score)
		view.fill.Size = UDim2.fromScale(low, 1)
		view.change.Position = UDim2.fromScale(low, 0)
		view.change.Size = UDim2.fromScale(high - low, 1)
		view.change.BackgroundColor3 = if verdict >= 0 then UiKit.GOOD else UiKit.BAD
		view.value.Text = if verdict == 0
			then row.text
			else `<font color="{hex(if verdict > 0 then UiKit.GOOD else UiKit.BAD)}">{if verdict > 0
				then "▲"
				else "▼"} {row.text}</font>`
	end
end

-- Fills `parent` (its whole size); rows that don't fit scroll.
function StatPanel.build(parent: Frame, example: WeaponConfig.Config)
	caption = UiKit.text(parent, "Caption", UDim2.new(1, 0, 0, 34), UDim2.new(), 13, Enum.TextXAlignment.Left)
	caption.TextWrapped = true
	caption.TextYAlignment = Enum.TextYAlignment.Top
	caption.TextColor3 = UiKit.MUTED
	local list = Instance.new("ScrollingFrame")
	list.Name = "Rows"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, 38)
	list.Size = UDim2.new(1, 0, 1, -38)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 4
	list.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	for order, row in WeaponStats.rows(example) do
		buildRow(list, row, order)
	end
end

return StatPanel
