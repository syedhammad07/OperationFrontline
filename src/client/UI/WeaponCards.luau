--!strict
-- The gun list of the loadout screen: a button per category, then a card per
-- gun with its picture, name, class and whether it is equipped or locked.
-- Pictures are drawn as their cards come into view and thrown away when the
-- screen closes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GunModel = require(script.Parent.Parent.Weapons.GunModel)
local GunPreview = require(script.Parent.GunPreview)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local UiKit = require(script.Parent.UiKit)
local Unlocks = require(ReplicatedStorage.Shared.Progression.Unlocks)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)
local WeaponStats = require(ReplicatedStorage.Shared.Weapons.WeaponStats)

local WeaponCards = {}

export type State = "Equipped" | "Owned" | "Locked"
type Card = {
	config: WeaponConfig.Config,
	button: TextButton,
	outline: UIStroke,
	picture: ViewportFrame,
	status: TextLabel,
	queued: boolean, -- its picture is waiting to be drawn
}

local CARD_HEIGHT = 74
local PICTURE = Vector2.new(118, 62)
local CHIP_HEIGHT = 26
local CHIP_GAP = 4
local ALL = "All"
local DRAW_MARGIN = 160 -- pixels past the edge of the list that are drawn ready

local cards: { Card } = {}
local headings: { [string]: TextLabel } = {}
local chips: { [string]: TextButton } = {}
local category = ALL
local open = false
local list: ScrollingFrame

local function refreshCategory()
	for name, chip in chips do
		UiKit.setPrimary(chip, name == category)
		if name ~= category then
			chip.TextColor3 = UiKit.TEXT
			chip.AutoButtonColor = true
		end
	end
	local shown: { [string]: boolean } = {}
	for _, card in cards do
		card.button.Visible = category == ALL or card.config.class == category
		shown[card.config.slot] = shown[card.config.slot] or card.button.Visible
	end
	for slot, heading in headings do
		heading.Visible = shown[slot] == true
	end
end

local function chip(parent: Instance, id: string, text: string, order: number, onChosen: () -> ())
	local button = UiKit.button(parent, id, UDim2.fromOffset(0, CHIP_HEIGHT), UDim2.new(), function()
		category = id
		refreshCategory()
		onChosen()
	end)
	button.AutomaticSize = Enum.AutomaticSize.X
	button.Text = text
	button.TextSize = 13
	button.LayoutOrder = order
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 9), UDim.new(0, 9)
	padding.Parent = button
	chips[id] = button
end

local function buildCard(parent: Instance, config: WeaponConfig.Config, onPick: (string) -> ())
	local button = UiKit.button(parent, config.id, UDim2.new(1, -12, 0, CARD_HEIGHT), UDim2.new(), function()
		onPick(config.id)
	end)
	button.Text = ""
	button.BackgroundColor3 = UiKit.CARD
	button.LayoutOrder = (if config.slot == "Primary" then 0 else 1000)
		+ 1
		+ (Unlocks.levelFor(config.id) or 0)
	local picture =
		GunPreview.slot(button, "Picture", UDim2.fromOffset(PICTURE.X, PICTURE.Y), UDim2.fromOffset(6, 6))
	local left = PICTURE.X + 14
	local name = UiKit.text(
		button,
		"GunName",
		UDim2.new(1, -left - 6, 0, 26),
		UDim2.fromOffset(left, 5),
		20,
		Enum.TextXAlignment.Left
	)
	name.Font = UiKit.FONT_DISPLAY
	name.Text = UiKit.escape(config.displayName)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local class = UiKit.text(
		button,
		"Class",
		UDim2.new(1, -left - 6, 0, 16),
		UDim2.fromOffset(left, 31),
		12,
		Enum.TextXAlignment.Left
	)
	class.TextColor3 = UiKit.MUTED
	class.Text = WeaponStats.className(config.class)
	local status = UiKit.text(
		button,
		"Status",
		UDim2.new(1, -left - 6, 0, 18),
		UDim2.fromOffset(left, 49),
		13,
		Enum.TextXAlignment.Left
	)
	table.insert(cards, {
		config = config,
		button = button,
		outline = UiKit.outline(button),
		picture = picture,
		status = status,
		queued = false,
	})
end

-- Marks the gun being looked at, the equipped ones and the locked ones.
function WeaponCards.refresh(viewing: string?, stateOf: (string) -> State)
	for _, card in cards do
		local state = stateOf(card.config.id)
		card.outline.Enabled = card.config.id == viewing
		card.picture.ImageTransparency = if state == "Locked" then 0.55 else 0
		card.status.Text = if state == "Equipped"
			then "✓ Equipped"
			elseif state == "Owned" then "Unlocked"
			else `🔒 Level {Unlocks.levelFor(card.config.id) or 0}`
		card.status.TextColor3 = if state == "Equipped"
			then UiKit.ACCENT
			elseif state == "Owned" then UiKit.TEXT
			else UiKit.MUTED
	end
	refreshCategory()
end

-- Whether a card can be seen, or is just out of sight above or below.
local function near(card: Card): boolean
	if not open or not card.button.Visible then
		return false
	end
	local top = card.button.AbsolutePosition.Y - list.AbsolutePosition.Y
	return top > -DRAW_MARGIN and top < list.AbsoluteWindowSize.Y + DRAW_MARGIN
end

-- Draws the pictures in view, a few at a time: sixty at once would hitch.
local function drawNear()
	for _, card in cards do
		if card.queued or card.picture:FindFirstChild("Gun") or not near(card) then
			continue
		end
		card.queued = true
		GunPreview.queue(function()
			card.queued = false
			if near(card) then
				GunPreview.still(
					card.picture,
					GunModel.display(card.config.id, {}, false),
					PICTURE.X / PICTURE.Y
				)
			end
		end)
	end
end

-- Opens the list on the class of the gun being looked at.
function WeaponCards.draw(viewing: string)
	local config = Registry.get(viewing)
	open = true
	category = if config then config.class else ALL
	refreshCategory()
	task.defer(drawNear)
end

function WeaponCards.clear()
	open = false
	for _, card in cards do
		GunPreview.empty(card.picture)
	end
end

-- Fills `parent`: the categories wrap at the top, the cards scroll below.
function WeaponCards.build(parent: Frame, onPick: (string) -> ())
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.VerticalFlex = Enum.UIFlexAlignment.None
	layout.Parent = parent
	local row = Instance.new("Frame")
	row.Name = "Categories"
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.LayoutOrder = 1
	row.Parent = parent
	local wrap = Instance.new("UIListLayout")
	wrap.FillDirection = Enum.FillDirection.Horizontal
	wrap.Wraps = true
	wrap.Padding = UDim.new(0, CHIP_GAP)
	wrap.SortOrder = Enum.SortOrder.LayoutOrder
	wrap.Parent = row

	list = Instance.new("ScrollingFrame")
	list.Name = "Guns"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 0)
	list.LayoutOrder = 2
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 5
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = parent
	local grow = Instance.new("UIFlexItem")
	grow.FlexMode = Enum.UIFlexMode.Fill
	grow.Parent = list
	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, 6)
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Parent = list
	local edge = Instance.new("UIPadding") -- room for the outline
	edge.PaddingLeft, edge.PaddingTop, edge.PaddingBottom = UDim.new(0, 2), UDim.new(0, 2), UDim.new(0, 2)
	edge.Parent = list

	local function toTop()
		list.CanvasPosition = Vector2.zero
		task.defer(drawNear)
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(drawNear)
	list:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(drawNear)
	local present: { [string]: boolean } = {}
	for _, config in Registry.all() do
		present[config.class] = true
		buildCard(list, config, onPick)
	end
	chip(row, ALL, ALL, 0, toTop)
	for order, class in WeaponStats.CLASSES do
		if present[class] then
			chip(row, class, WeaponStats.SHORT_CLASS_NAMES[class], order, toTop)
		end
	end
	for order, slot in { "Primary", "Secondary" } do
		local heading =
			UiKit.text(list, slot, UDim2.new(1, -12, 0, 24), UDim2.new(), 16, Enum.TextXAlignment.Left)
		heading.Font = UiKit.FONT_DISPLAY
		heading.Text = if slot == "Primary" then "Primary guns" else "Sidearms"
		heading.LayoutOrder = (order - 1) * 1000
		headings[slot] = heading
	end
	refreshCategory()
end

return WeaponCards
