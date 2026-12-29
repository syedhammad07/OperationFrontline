--!strict
-- The level-skip strip on the Stats page: one button per skip that is on sale,
-- and exactly what the one under the pointer gives before anyone pays. It stays
-- hidden while no skip is on sale. In Studio, the Workspace attribute OF_DevShop
-- shows every skip (its buttons then buy nothing).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local LevelSkips = require(ReplicatedStorage.Shared.Progression.LevelSkips)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Xp = require(ReplicatedStorage.Shared.Progression.Xp)

local ProductShop = require(script.Parent.ProductShop)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local UiKit = require(script.Parent.UiKit)

local LevelSkipShop = {}

type Offer = { skip: LevelSkips.Skip, price: number? }

local BUTTON_WIDTH, BUTTON_HEIGHT, GAP = 108, 44, 8
local MAX_NAMES = 6

local strip: Frame
local detail: TextLabel
local offers: { Offer } = {}
local loading = false

local function names(preview: LevelSkips.Preview): string
	local list = {}
	for _, id in preview.guns do
		local config = Registry.get(id)
		if config then
			table.insert(list, config.displayName)
		end
	end
	for _, key in preview.items do
		local kind, id = Catalog.parseKey(key)
		local item = if kind and id then Catalog.get(kind, id) else nil
		if item then
			table.insert(list, item.displayName)
		end
	end
	if #list > MAX_NAMES then
		return `{table.concat(list, ", ", 1, MAX_NAMES)} and {#list - MAX_NAMES} more`
	end
	return table.concat(list, ", ")
end

local function describe(level: number, skip: LevelSkips.Skip)
	local preview = LevelSkips.preview(level, skip.levels)
	if preview then
		local extra = names(preview)
		detail.Text = `<b>Level {preview.toLevel}</b>: {UiKit.thousands(preview.merits)} Merits`
			.. (if extra ~= "" then `, {UiKit.escape(extra)}` else "")
	end
end

local function draw()
	for _, child in strip:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local level = Xp.levelFor(ProfileClient.get().xp)
	local shown = 0
	for _, offer in offers do
		local skip = offer.skip
		if not LevelSkips.preview(level, skip.levels) then
			continue -- it would pass the top level
		end
		local button = UiKit.button(
			strip,
			`Skip{skip.id}`,
			UDim2.fromOffset(BUTTON_WIDTH, BUTTON_HEIGHT),
			UDim2.fromOffset(shown * (BUTTON_WIDTH + GAP), 26),
			function()
				describe(level, skip)
				if skip.productId then
					ProductShop.buy(skip.productId)
				end
			end
		)
		button.RichText = true
		button.TextSize = 15
		button.Text = `<b>+{skip.displayName}</b>\n<font size="12">{if offer.price
			then `{offer.price} Robux`
			else "Robux"}</font>`
		button.MouseEnter:Connect(function()
			describe(level, skip)
		end)
		if shown == 0 then
			describe(level, skip)
		end
		shown += 1
	end
	strip.Visible = shown > 0
end

-- Asks Roblox what is on sale, then draws it. Safe to call on every opening.
function LevelSkipShop.refresh()
	if loading then
		return
	end
	if RunService:IsStudio() and Workspace:GetAttribute("OF_DevShop") == true then
		offers = {}
		for _, skip in LevelSkips.all() do
			table.insert(offers, { skip = skip, price = nil })
		end
		draw()
		return
	end
	local products = LevelSkips.available()
	if #products == 0 then
		return
	end
	loading = true
	task.spawn(function()
		local found: { Offer } = {}
		for _, sale in ProductShop.onSale(products) do
			table.insert(found, { skip = sale.product, price = sale.price })
		end
		offers = found
		loading = false
		draw()
	end)
end

function LevelSkipShop.build(parent: Instance, width: number, position: UDim2)
	strip = Instance.new("Frame")
	strip.Name = "LevelSkips"
	strip.BackgroundTransparency = 1
	strip.Position = position
	strip.Size = UDim2.fromOffset(width, 112)
	strip.Visible = false
	strip.Parent = parent
	local heading =
		UiKit.text(strip, "Heading", UDim2.fromOffset(width, 22), UDim2.new(), 18, Enum.TextXAlignment.Left)
	heading.Font = UiKit.FONT_DISPLAY
	heading.Text = "Skip levels"
	detail = UiKit.text(
		strip,
		"Detail",
		UDim2.fromOffset(width, 36),
		UDim2.fromOffset(0, 74),
		13,
		Enum.TextXAlignment.Left
	)
	detail.TextWrapped = true
	detail.TextYAlignment = Enum.TextYAlignment.Top
	detail.TextColor3 = UiKit.MUTED
end

return LevelSkipShop
