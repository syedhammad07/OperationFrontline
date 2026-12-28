--!strict
-- The cosmetics and rewards column of the loadout picker (docs/M5_DESIGN.md):
-- the selected gun's skins (SkinGrid) and the outfit (cycles through what is owned),
-- progress towards the next camo and outfit challenge, free supply crates with
-- their odds, and Merit packs when the developer products exist. The server
-- decides every request; this panel only shows the profile and asks.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local MeritPacks = require(ReplicatedStorage.Shared.Progression.MeritPacks)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Rewards = require(ReplicatedStorage.Shared.Progression.Rewards)
local SkinGrid = require(script.Parent.SkinGrid)
local UiKit = require(script.Parent.UiKit)

local CareerPanel = {}

local WIDTH = 240
local KIND_NAMES: { [string]: string } = {
	Skin = "gun skin",
	Outfit = "outfit",
	Headgear = "(headgear)",
	Card = "calling card",
	Title = "title",
	KillEffect = "kill effect",
	Charm = "gun charm",
}
local RARITY_COLOURS: { [string]: string } = {
	Common = "#c8c8c3",
	Rare = "#5aa0ff",
	Epic = "#b46eff",
	Legendary = "#ffc83c",
}

local editingId: () -> string? = function()
	return nil
end
local onTry: (skinId: string) -> () = function(_) end
local trying: string? = nil -- a skin on show that is not owned
local outfitButton: TextButton
local camoLine: TextLabel
local careerLine: TextLabel
local crateButton: TextButton
local resultLine: TextLabel
local statusLine: TextLabel
local equipRemote: RemoteEvent

local function sortedIds(kind: Catalog.Kind, owned: (string) -> boolean): { string }
	local ids = {}
	for _, item in Catalog.all() do
		if item.kind == kind and owned(item.id) then
			table.insert(ids, item.id)
		end
	end
	table.sort(ids)
	return ids
end

local function countOf(kind: Catalog.Kind): number
	local count = 0
	for _, item in Catalog.all() do
		if item.kind == kind then
			count += 1
		end
	end
	return count
end

local function rarityText(item: Catalog.Item?): string
	if not item then
		return "Plain"
	end
	return `<font color="{RARITY_COLOURS[item.rarity] or "#ffffff"}">{UiKit.escape(item.displayName)}</font>`
end

-- "kills 12/50, headshots 3/25" for a challenge goal.
local function progressText(goal: Rewards.Goal, stats: { [string]: number }): string
	local parts = {}
	for _, field in { "kills", "headshots", "wins", "accurateMatches" } do
		local needed = (goal :: any)[field]
		if needed then
			local label = if field == "accurateMatches" then "accurate matches" else field
			table.insert(parts, `{label} {math.min(stats[field] or 0, needed)}/{needed}`)
		end
	end
	return table.concat(parts, ", ")
end

-- The first challenge in the list not yet met, with its progress.
local function nextChallenge(
	list: { Rewards.Challenge },
	stats: { [string]: number },
	kind: Catalog.Kind
): string
	for _, challenge in list do
		if not Rewards.met(challenge.goal, stats) then
			return `{rarityText(Catalog.get(kind, challenge.item))}: {progressText(challenge.goal, stats)}`
		end
	end
	return "all done"
end

local function cycle(ids: { string }, current: string): string
	local index = table.find(ids, current) or 0
	return ids[index % #ids + 1]
end

-- The test range runs no progression, so nothing here would be answered.
local function offOnTestRange(): boolean
	if ProfileClient.isTestRange() then
		CareerPanel.status("Cosmetics and crates are off on the test range")
		return true
	end
	return false
end

local function onSkinPicked(skinId: string)
	local weaponId = editingId()
	if not weaponId or offOnTestRange() then
		return
	end
	local owned = skinId == "" or Career.ownsSkin(ProfileClient.get(), weaponId, skinId)
	trying = if owned then nil else skinId
	if owned then
		equipRemote:FireServer("Skin", skinId, weaponId)
	end
	onTry(skinId)
	CareerPanel.refresh()
end

local function onOutfitClicked()
	if offOnTestRange() then
		return
	end
	local profile = ProfileClient.get()
	local owned = sortedIds("Outfit", function(id)
		return Career.ownsOutfit(profile, id)
	end)
	equipRemote:FireServer("Outfit", cycle(owned, profile.equipped.outfit))
end

local function showCrate(result: unknown, message: unknown)
	if typeof(result) ~= "table" then
		resultLine.Text = if typeof(message) == "string" then UiKit.escape(message) else ""
		return
	end
	local data = result :: { [string]: any }
	local kind, id = Catalog.parseKey(tostring(data.item))
	local item = if kind and id then Catalog.get(kind, id) else nil
	local name = `{rarityText(item)} {KIND_NAMES[kind or ""] or "item"}`
	resultLine.Text = if data.duplicate
		then `Already owned: {name}, +{tonumber(data.merits) or 0} Merits`
		else `New: {name}`
end

function CareerPanel.status(text: string)
	statusLine.Text = text
end

-- Puts the gun's own skin back on show.
function CareerPanel.stopTrying()
	trying = nil
end

function CareerPanel.refresh()
	local profile = ProfileClient.get()
	local weaponId = editingId()
	if weaponId then
		SkinGrid.refresh(weaponId, profile, trying)
		camoLine.Text =
			`Next camo: {nextChallenge(Rewards.CAMO, Profile.weapon(profile, weaponId) :: any, "Skin")}`
	end
	local outfits = #sortedIds("Outfit", function(id)
		return Career.ownsOutfit(profile, id)
	end)
	outfitButton.Text =
		`Outfit: {rarityText(Catalog.get("Outfit", profile.equipped.outfit))}  ({outfits}/{countOf("Outfit")})`
	careerLine.Text = `Next outfit: {nextChallenge(Rewards.CAREER, profile :: any, "Outfit")}`
	crateButton.Text = `Open supply crate ({profile.crates})`
	crateButton.TextColor3 = if profile.crates > 0 then UiKit.ACCENT else UiKit.MUTED
end

local function label(parent: Instance, name: string, y: number, height: number, size: number): TextLabel
	local text = UiKit.text(parent, name, UDim2.fromOffset(WIDTH, height), UDim2.fromOffset(0, y), size)
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextYAlignment = Enum.TextYAlignment.Top
	return text
end

local function oddsText(): string
	local parts = {}
	for _, entry in Rewards.CRATE_ODDS do
		table.insert(
			parts,
			`<font color="{RARITY_COLOURS[entry.rarity]}">{entry.rarity} {entry.percent}%</font>`
		)
	end
	return "Odds: " .. table.concat(parts, ", ")
end

-- Packs whose developer product is on sale right now. A pack that is off sale,
-- or whose info cannot be fetched, is left out rather than shown as a button
-- that only produces Roblox's "not for sale" error.
local function onSale(packs: { MeritPacks.Pack }): { MeritPacks.Pack }
	local out = {}
	for _, pack in packs do
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(pack.productId :: number, Enum.InfoType.Product)
		end)
		if ok and info.IsForSale == true then
			table.insert(out, pack)
		end
	end
	return out
end

local function addPackButtons(column: Frame, y: number, packs: { MeritPacks.Pack })
	label(column, "PacksTitle", y, 20, 14).Text = "<b>MERITS</b>"
	for index, pack in packs do
		local productId = pack.productId :: number
		local button = UiKit.button(
			column,
			`Pack{pack.id}`,
			UDim2.fromOffset(WIDTH, 28),
			UDim2.fromOffset(0, y + 22 + (index - 1) * 32),
			function()
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, productId)
			end
		)
		button.Text = `Buy {pack.displayName}`
		button.TextSize = 14
	end
end

-- Asks Roblox which packs are on sale without holding up the rest of the panel.
local function buildPacks(column: Frame, y: number)
	local packs = MeritPacks.available()
	if #packs == 0 then
		return
	end
	task.spawn(function()
		local selling = onSale(packs)
		if #selling > 0 and column.Parent then
			addPackButtons(column, y, selling)
		end
	end)
end

-- Returns how tall the column is, Merit packs included. `onSkin` is told which
-- skin to show on the gun.
function CareerPanel.build(
	parent: Frame,
	position: UDim2,
	getEditingId: () -> string?,
	onSkin: (skinId: string) -> ()
): number
	editingId, onTry = getEditingId, onSkin
	local column = Instance.new("Frame")
	column.Name = "Career"
	column.BackgroundTransparency = 1
	column.Position = position
	column.Parent = parent
	equipRemote = Remotes.event("EquipCosmetic")
	local y = 0
	local function title(name: string, text: string)
		local heading = label(column, name, y, 26, 18)
		heading.Font = UiKit.FONT_DISPLAY
		heading.Text = text
		y += 30
	end
	title("SkinsTitle", "Gun skins")
	y += SkinGrid.build(column, y, WIDTH, onSkinPicked)
	camoLine = label(column, "Camo", y, 34, 13)
	y += 42
	title("OutfitTitle", "Outfit")
	outfitButton =
		UiKit.button(column, "Outfit", UDim2.fromOffset(WIDTH, 34), UDim2.fromOffset(0, y), onOutfitClicked)
	outfitButton.RichText = true
	outfitButton.TextSize = 14
	careerLine = label(column, "Career", y + 38, 34, 13)
	y += 80
	title("CratesTitle", "Supply crates")
	local crateRemote = Remotes.event("OpenCrate")
	crateButton = UiKit.button(
		column,
		"Crate",
		UDim2.fromOffset(WIDTH, 34),
		UDim2.fromOffset(0, y),
		function()
			if not offOnTestRange() then
				crateRemote:FireServer()
			end
		end
	)
	crateButton.TextSize = 14
	resultLine = label(column, "CrateResult", y + 38, 34, 14)
	label(column, "Odds", y + 74, 34, 13).Text = oddsText()
	label(column, "CrateNote", y + 110, 34, 12).Text =
		`<font color="#a0a09b">Free: one every {Rewards.MATCHES_PER_CRATE} matches and one per level from {Rewards.FIRST_CRATE_LEVEL}. Never sold.</font>`
	statusLine = label(column, "Status", y + 146, 34, 14)
	UiKit.accented(statusLine, "TextColor3")
	y += 184
	buildPacks(column, y)
	y += 22 + #MeritPacks.available() * 32
	column.Size = UDim2.fromOffset(WIDTH, y)
	crateRemote.OnClientEvent:Connect(showCrate)
	equipRemote.OnClientEvent:Connect(function(ok: unknown, message: unknown)
		if ok ~= true and typeof(message) == "string" then
			CareerPanel.status(UiKit.escape(message))
		end
	end)
	ProfileClient.onChanged(function()
		CareerPanel.refresh()
	end)
	return y
end

return CareerPanel
