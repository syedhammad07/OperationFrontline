--!strict
-- The cosmetics and rewards column of the loadout picker (docs/M5_DESIGN.md):
-- the selected gun's skin and the outfit (each cycles through what is owned),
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
local UiKit = require(script.Parent.UiKit)

local CareerPanel = {}

local WIDTH = 232
local RARITY_COLOURS: { [string]: string } = {
	Common = "#c8c8c3",
	Rare = "#5aa0ff",
	Epic = "#b46eff",
	Legendary = "#ffc83c",
}

local editingId: () -> string? = function()
	return nil
end
local skinButton: TextButton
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

-- "kills 12/50 · headshots 3/25" for a challenge goal.
local function progressText(goal: Rewards.Goal, stats: { [string]: number }): string
	local parts = {}
	for _, field in { "kills", "headshots", "wins", "accurateMatches" } do
		local needed = (goal :: any)[field]
		if needed then
			local label = if field == "accurateMatches" then "accurate matches" else field
			table.insert(parts, `{label} {math.min(stats[field] or 0, needed)}/{needed}`)
		end
	end
	return table.concat(parts, " · ")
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

local function onSkinClicked()
	local weaponId = editingId()
	if not weaponId or offOnTestRange() then
		return
	end
	local profile = ProfileClient.get()
	local owned = sortedIds("Skin", function(id)
		return Career.ownsSkin(profile, weaponId, id)
	end)
	table.insert(owned, 1, "") -- "" is the plain finish
	equipRemote:FireServer("Skin", cycle(owned, profile.equipped.skins[weaponId] or ""), weaponId)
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
	local name = `{rarityText(item)} {if kind == "Outfit" then "outfit" else "skin"}`
	resultLine.Text = if data.duplicate
		then `Already owned: {name}, +{tonumber(data.merits) or 0} Merits`
		else `New: {name}`
end

function CareerPanel.status(text: string)
	statusLine.Text = text
end

function CareerPanel.refresh()
	local profile = ProfileClient.get()
	local weaponId = editingId()
	if weaponId then
		local skinId = profile.equipped.skins[weaponId]
		local owned = #sortedIds("Skin", function(id)
			return Career.ownsSkin(profile, weaponId, id)
		end)
		skinButton.Text =
			`Skin: {rarityText(skinId and Catalog.get("Skin", skinId))}  ({owned}/{countOf("Skin")})`
		camoLine.Text =
			`Next camo · {nextChallenge(Rewards.CAMO, Profile.weapon(profile, weaponId) :: any, "Skin")}`
	end
	local outfits = #sortedIds("Outfit", function(id)
		return Career.ownsOutfit(profile, id)
	end)
	outfitButton.Text =
		`Outfit: {rarityText(Catalog.get("Outfit", profile.equipped.outfit))}  ({outfits}/{countOf("Outfit")})`
	careerLine.Text = `Next outfit · {nextChallenge(Rewards.CAREER, profile :: any, "Outfit")}`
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
	return "Odds: " .. table.concat(parts, " · ")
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

function CareerPanel.build(parent: Frame, position: UDim2, getEditingId: () -> string?)
	editingId = getEditingId
	local column = Instance.new("Frame")
	column.Name = "Career"
	column.BackgroundTransparency = 1
	column.Size = UDim2.fromOffset(WIDTH, 470)
	column.Position = position
	column.Parent = parent
	equipRemote = Remotes.event("EquipCosmetic")
	label(column, "CosmeticsTitle", 0, 24, 16).Text = "<b>COSMETICS</b>"
	skinButton =
		UiKit.button(column, "Skin", UDim2.fromOffset(WIDTH, 30), UDim2.fromOffset(0, 26), onSkinClicked)
	skinButton.RichText = true
	skinButton.TextSize = 14
	camoLine = label(column, "Camo", 60, 36, 14)
	outfitButton =
		UiKit.button(column, "Outfit", UDim2.fromOffset(WIDTH, 30), UDim2.fromOffset(0, 100), onOutfitClicked)
	outfitButton.RichText = true
	outfitButton.TextSize = 14
	careerLine = label(column, "Career", 134, 36, 14)
	label(column, "CratesTitle", 178, 24, 16).Text = "<b>SUPPLY CRATES</b>"
	local crateRemote = Remotes.event("OpenCrate")
	crateButton = UiKit.button(
		column,
		"Crate",
		UDim2.fromOffset(WIDTH, 30),
		UDim2.fromOffset(0, 204),
		function()
			if not offOnTestRange() then
				crateRemote:FireServer()
			end
		end
	)
	crateButton.TextSize = 14
	label(column, "Odds", 238, 32, 13).Text = oddsText()
	resultLine = label(column, "CrateResult", 272, 36, 14)
	label(column, "CrateNote", 308, 32, 12).Text =
		`<font color="#a0a09b">Free: one every {Rewards.MATCHES_PER_CRATE} matches and one per level from {Rewards.FIRST_CRATE_LEVEL}. Never sold.</font>`
	buildPacks(column, 342)
	statusLine = label(column, "Status", 446, 24, 14)
	UiKit.accented(statusLine, "TextColor3")
	crateRemote.OnClientEvent:Connect(showCrate)
	equipRemote.OnClientEvent:Connect(function(ok: unknown, message: unknown)
		if ok ~= true and typeof(message) == "string" then
			CareerPanel.status(UiKit.escape(message))
		end
	end)
	ProfileClient.onChanged(function()
		CareerPanel.refresh()
	end)
end

return CareerPanel
