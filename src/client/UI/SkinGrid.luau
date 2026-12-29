--!strict
-- Every gun skin as a swatch of its own colours. Clicking one puts it on the
-- gun in the preview: a skin the player owns is equipped as well, one they
-- don't says how to get it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local Rewards = require(ReplicatedStorage.Shared.Progression.Rewards)
local UiKit = require(script.Parent.UiKit)

local SkinGrid = {}

type Swatch = { id: string, item: Catalog.Item?, button: TextButton, outline: UIStroke, lock: TextLabel }

local COLUMNS = 6
local CELL = 35
local GAP = 5
local PLAIN = "" -- the gun's own colours

local swatches: { Swatch } = {}
local line: TextLabel

local function rgb(color: { number }): Color3
	return Color3.fromRGB(color[1], color[2], color[3])
end

local function band(parent: Instance, color: Color3, y: number, height: number)
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromScale(0, y)
	frame.Size = UDim2.fromScale(1, height)
	frame.Parent = parent
end

-- The skin in miniature: its tones side by side (blended, for a fade) over its
-- metal, or its three colours.
local function swatchOf(button: TextButton, item: Catalog.Item)
	local finish = item.finish
	local tones = finish and finish.tones
	if not finish or not tones then
		band(button, rgb(item.colors.body), 0, 0.5)
		band(button, rgb(item.colors.furniture), 0.5, 0.3)
		band(button, rgb(item.colors.metal), 0.8, 0.2)
		return
	end
	local keys = {}
	for index, tone in tones do
		local from = (index - 1) / #tones
		if finish.pattern == "Fade" then
			table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#tones - 1), rgb(tone)))
		else
			table.insert(keys, ColorSequenceKeypoint.new(if index == 1 then 0 else from + 0.001, rgb(tone)))
			table.insert(keys, ColorSequenceKeypoint.new(index / #tones, rgb(tone)))
		end
	end
	local field = Instance.new("Frame")
	field.BorderSizePixel = 0
	field.BackgroundColor3 = Color3.new(1, 1, 1)
	field.Size = UDim2.fromScale(1, 0.84)
	field.Parent = button
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(keys)
	gradient.Rotation = if finish.pattern == "Camo" then 35 else 0
	gradient.Parent = field
	band(button, rgb(item.colors.metal), 0.84, 0.16)
end

local function howToGet(id: string): string
	for _, challenge in Rewards.CAMO do
		if challenge.item == id then
			return `Unlocks with {challenge.label} on this gun.`
		end
	end
	for level, keys in Rewards.LEVEL_ITEMS do
		if table.find(keys, Catalog.key("Skin", id)) then
			return `Unlocks for every gun at level {level}.`
		end
	end
	for _, challenge in Rewards.CAREER do
		if challenge.kind == "Skin" and challenge.item == id then
			return `Unlocks for every gun with {challenge.label}.`
		end
	end
	return "Found in supply crates."
end

function SkinGrid.refresh(weaponId: string, profile: Profile.Profile, trying: string?)
	local equipped = profile.equipped.skins[weaponId] or PLAIN
	local shown = trying or equipped
	for _, swatch in swatches do
		local owned = swatch.id == PLAIN or Career.ownsSkin(profile, weaponId, swatch.id)
		swatch.outline.Enabled = swatch.id == shown
		swatch.lock.Visible = not owned
		if swatch.id == shown then
			local name = if swatch.item
				then `{swatch.item.displayName}, {string.lower(swatch.item.rarity)}`
				else "Plain"
			line.Text = `<b>{UiKit.escape(name)}</b>\n`
				.. (
					if swatch.id == equipped
						then "Equipped on this gun."
						elseif owned then ""
						else howToGet(swatch.id)
				)
		end
	end
end

-- Returns the height it takes up.
function SkinGrid.build(parent: Instance, y: number, width: number, onPick: (id: string) -> ()): number
	local items: { Catalog.Item } = {}
	for _, item in Catalog.all() do
		if item.kind == "Skin" then
			table.insert(items, item)
		end
	end
	table.sort(items, function(a: Catalog.Item, b: Catalog.Item)
		local rankA = table.find(Catalog.RARITIES, a.rarity) or 0
		local rankB = table.find(Catalog.RARITIES, b.rarity) or 0
		if rankA ~= rankB then
			return rankA < rankB
		end
		return a.id < b.id
	end)
	local function add(index: number, id: string, item: Catalog.Item?)
		local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		local button = UiKit.button(
			parent,
			`Skin{id}`,
			UDim2.fromOffset(CELL, CELL),
			UDim2.fromOffset(2 + column * (CELL + GAP), y + 2 + row * (CELL + GAP)),
			function()
				onPick(id)
			end
		)
		button.Text = if item then "" else "Plain"
		button.TextSize = 11
		button.ClipsDescendants = true
		if item then
			swatchOf(button, item)
		end
		local lock = UiKit.text(button, "Lock", UDim2.fromScale(1, 1), UDim2.new(), 14)
		lock.Text = "🔒"
		table.insert(
			swatches,
			{ id = id, item = item, button = button, outline = UiKit.outline(button), lock = lock }
		)
	end
	add(1, PLAIN, nil)
	for index, item in items do
		add(index + 1, item.id, item)
	end
	local rows = math.ceil((#items + 1) / COLUMNS)
	local tall = rows * (CELL + GAP) + 4
	line = UiKit.text(
		parent,
		"SkinLine",
		UDim2.fromOffset(width, 36),
		UDim2.fromOffset(0, y + tall),
		13,
		Enum.TextXAlignment.Left
	)
	line.TextWrapped = true
	line.TextYAlignment = Enum.TextYAlignment.Top
	return tall + 38
end

return SkinGrid
