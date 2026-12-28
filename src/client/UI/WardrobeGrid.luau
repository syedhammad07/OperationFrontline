--!strict
-- The outfits and headgear on the Soldier page: every item as a tile in its own
-- colours. Clicking one tries it on the soldier beside the grid; an item the
-- player owns is equipped as well, one they do not says how to get it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local ItemSource = require(script.Parent.ItemSource)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)

local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)

local WardrobeGrid = {}

export type Worn = { outfit: string, headgear: string }
type Tile = {
	id: string,
	item: Catalog.Item?,
	button: TextButton,
	stroke: UIStroke,
	state: TextLabel,
}
type Page = { kind: Catalog.Kind, frame: ScrollingFrame, tiles: { Tile } }

local TILE = Vector2.new(134, 62)
local GAP = 7
local BARE = "" -- no headgear
local RARITY_COLOURS: { [string]: Color3 } = {
	Common = Color3.fromRGB(200, 200, 195),
	Rare = Color3.fromRGB(90, 160, 255),
	Epic = Color3.fromRGB(190, 120, 255),
	Legendary = Color3.fromRGB(255, 200, 60),
}

local pages: { [string]: Page } = {}
local trying: { [string]: string? } = {} -- by kind: a locked item on show
local onTry: (worn: Worn) -> () = function(_) end
local onLine: (text: string) -> () = function(_) end
local remote: RemoteEvent

local function equipped(kind: Catalog.Kind): string
	local worn = ProfileClient.get().equipped
	return if kind == "Outfit" then worn.outfit else worn.headgear
end

local function owns(kind: Catalog.Kind, id: string): boolean
	local profile = ProfileClient.get()
	if kind == "Outfit" then
		return Career.ownsOutfit(profile, id)
	end
	return id == BARE or Career.owns(profile, Catalog.key(kind, id))
end

-- What the soldier should be shown in: what is equipped, or being tried on.
function WardrobeGrid.shown(): Worn
	return {
		outfit = trying.Outfit or equipped("Outfit"),
		headgear = trying.Headgear or equipped("Headgear"),
	}
end

function WardrobeGrid.isTrying(): boolean
	return next(trying) ~= nil
end

function WardrobeGrid.refresh()
	for kind, page in pages do
		local wearing = equipped(kind :: Catalog.Kind)
		local onShow = trying[kind] or wearing
		for _, tile in page.tiles do
			local owned = owns(kind :: Catalog.Kind, tile.id)
			tile.stroke.Thickness = if tile.id == onShow then 2 else 1
			tile.stroke.Color = if tile.id == onShow
				then UiKit.ACCENT
				elseif tile.item then RARITY_COLOURS[tile.item.rarity]
				else UiKit.MUTED
			tile.stroke.Transparency = if tile.id == onShow then 0 else 0.55
			tile.button.BackgroundTransparency = if owned then 0.1 else 0.5
			tile.state.TextColor3 = if tile.id == wearing then UiKit.ACCENT else UiKit.MUTED
			tile.state.Text = if tile.id == wearing
				then "✓ Wearing"
				elseif owned then "Owned"
				elseif tile.item then `🔒 {UiKit.escape(ItemSource.describe(tile.item))}`
				else ""
		end
	end
end

-- Puts everything back to what is equipped.
function WardrobeGrid.stopTrying()
	table.clear(trying)
	WardrobeGrid.refresh()
end

local function onClicked(kind: Catalog.Kind, id: string, item: Catalog.Item?)
	local name = if item then item.displayName else "No headgear"
	if owns(kind, id) then
		trying[kind] = nil
		remote:FireServer(kind, id)
		onLine(`Wearing: <b>{UiKit.escape(name)}</b>`)
	else
		trying[kind] = id
		local how = if item then ItemSource.describe(item) else ""
		onLine(`Trying on <b>{UiKit.escape(name)}</b>. To unlock it: {UiKit.escape(how)}`)
	end
	WardrobeGrid.refresh()
	local worn = WardrobeGrid.shown()
	onTry(
		if kind == "Outfit"
			then { outfit = id, headgear = worn.headgear }
			else { outfit = worn.outfit, headgear = id }
	)
end

local function band(parent: Instance, color: { number }, y: number, height: number)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.fromRGB(color[1], color[2], color[3])
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(6, 6 + y)
	frame.Size = UDim2.fromOffset(18, height)
	frame.Parent = parent
end

local function swatch(button: TextButton, item: Catalog.Item)
	local colors = item.colors
	if item.kind == "Outfit" then
		band(button, colors.shirt, 0, 20)
		band(button, colors.carrier or colors.shirt, 20, 10)
		band(button, colors.pants, 30, 20)
	else
		band(button, colors.main, 0, 34)
		band(button, colors.trim, 34, 16)
	end
end

local function addTile(page: Page, order: number, id: string, item: Catalog.Item?)
	local button = UiKit.button(
		page.frame,
		if item then item.id else "Bare",
		UDim2.fromOffset(TILE.X, TILE.Y),
		UDim2.new(),
		function()
			onClicked(page.kind, id, item)
		end
	)
	button.Text = ""
	button.LayoutOrder = order
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button
	local left = if item then 31 else 10
	if item then
		swatch(button, item)
	end
	local function line(name: string, y: number, size: number): TextLabel
		local text = UiKit.text(
			button,
			name,
			UDim2.new(1, -left - 4, 0, 34),
			UDim2.fromOffset(left, y),
			size,
			Enum.TextXAlignment.Left
		)
		text.TextWrapped = true
		return text
	end
	local title = line("Name", 3, 14)
	title.Font = UiKit.FONT_BOLD
	title.TextColor3 = if item then RARITY_COLOURS[item.rarity] else UiKit.TEXT
	title.Text = UiKit.escape(if item then item.displayName else "None")
	local state = line("State", 37, 11)
	state.Size = UDim2.new(1, -left - 4, 0, 20)
	state.TextWrapped = false
	state.TextTruncate = Enum.TextTruncate.AtEnd
	table.insert(page.tiles, { id = id, item = item, button = button, stroke = stroke, state = state })
end

local function itemsOf(kind: Catalog.Kind): { Catalog.Item }
	local list = {}
	for _, item in Catalog.all() do
		if item.kind == kind then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a: Catalog.Item, b: Catalog.Item): boolean
		local rankA = table.find(Catalog.RARITIES, a.rarity) or 0
		local rankB = table.find(Catalog.RARITIES, b.rarity) or 0
		return if rankA ~= rankB then rankA < rankB else a.displayName < b.displayName
	end)
	return list
end

-- A scrolling grid of every item of one kind, filling `parent` below `top`.
function WardrobeGrid.build(parent: Frame, kind: Catalog.Kind, top: number, bottom: number): ScrollingFrame
	local frame = Instance.new("ScrollingFrame")
	frame.Name = kind
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(0, top)
	frame.Size = UDim2.new(1, 0, 1, -top - bottom)
	frame.ScrollBarThickness = 5
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.CanvasSize = UDim2.new()
	frame.Visible = false
	frame.Parent = parent
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(TILE.X, TILE.Y)
	grid.CellPadding = UDim2.fromOffset(GAP, GAP)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = frame
	local edge = Instance.new("UIPadding") -- room for the outlines
	edge.PaddingLeft, edge.PaddingTop, edge.PaddingBottom = UDim.new(0, 2), UDim.new(0, 2), UDim.new(0, 2)
	edge.Parent = frame
	local page: Page = { kind = kind, frame = frame, tiles = {} }
	pages[kind] = page
	if kind == "Headgear" then
		addTile(page, 0, BARE, nil)
	end
	for order, item in itemsOf(kind) do
		addTile(page, order, item.id, item)
	end
	return frame
end

-- `try` shows clothes on the soldier; `say` puts a line under the grid.
function WardrobeGrid.connect(try: (worn: Worn) -> (), say: (text: string) -> ())
	onTry, onLine = try, say
	remote = Remotes.event("EquipCosmetic")
	ProfileClient.onChanged(WardrobeGrid.refresh)
	WardrobeGrid.refresh()
end

return WardrobeGrid
