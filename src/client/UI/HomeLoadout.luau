--!strict
-- The equipped guns on the home screen: a picture of the primary as it will be
-- carried (attachments and skin included) and both names. Clicking opens the
-- loadout. The picture is redrawn only when the gun changes and is thrown away
-- while the home screen is closed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local GunModel = require(script.Parent.Parent.Weapons.GunModel)
local GunPreview = require(script.Parent.GunPreview)
local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local UiKit = require(script.Parent.UiKit)

local HomeLoadout = {}

HomeLoadout.HEIGHT = 96
local PICTURE = Vector2.new(196, 84)

local player = Players.LocalPlayer
local picture: ViewportFrame
local primaryLabel: TextLabel
local detailLabel: TextLabel
local drawn = ""

local function equipped(slot: string): string?
	local id = player:GetAttribute(`Loadout{slot}`)
	return if typeof(id) == "string" and Registry.get(id) then id else nil
end

local function nameOf(id: string?): string
	local config = if id then Registry.get(id) else nil
	return if config then UiKit.escape(config.displayName) else "None"
end

function HomeLoadout.refresh()
	local primary = equipped("Primary")
	local chosen = if primary then player:GetAttribute(`AttChosen_{primary}`) else nil
	local fitted = if typeof(chosen) == "string" then Attachments.decode(chosen) else {}
	primaryLabel.Text = nameOf(primary)
	detailLabel.Text = (
		if #fitted == 0
			then "No attachments"
			elseif #fitted == 1 then "1 attachment"
			else `{#fitted} attachments`
	) .. `\nSidearm: {nameOf(equipped("Secondary"))}`
	local skinId = if primary then ProfileClient.get().equipped.skins[primary] or "" else ""
	local key = `{primary}|{chosen}|{skinId}`
	if key == drawn then
		return
	end
	drawn = key
	GunPreview.empty(picture)
	if primary then
		local set = {}
		for _, id in fitted do
			set[id] = true
		end
		local skin = Catalog.get("Skin", skinId)
		GunPreview.still(
			picture,
			GunModel.display(primary, set, true),
			PICTURE.X / PICTURE.Y,
			if skin then skin.colors :: any else nil
		)
	end
end

-- Called when the home screen closes.
function HomeLoadout.clear()
	drawn = ""
	GunPreview.empty(picture)
end

function HomeLoadout.build(parent: Instance, width: number, position: UDim2, onClick: () -> ())
	local button =
		UiKit.button(parent, "LoadoutCard", UDim2.fromOffset(width, HomeLoadout.HEIGHT), position, onClick)
	button.Text = ""
	button.BackgroundColor3 = UiKit.CARD
	button.BackgroundTransparency = UiKit.SOLID
	picture =
		GunPreview.slot(button, "Picture", UDim2.fromOffset(PICTURE.X, PICTURE.Y), UDim2.fromOffset(6, 6))
	local left = PICTURE.X + 16
	primaryLabel = UiKit.text(
		button,
		"Primary",
		UDim2.new(1, -left - 6, 0, 30),
		UDim2.fromOffset(left, 12),
		24,
		Enum.TextXAlignment.Left
	)
	primaryLabel.Font = UiKit.FONT_DISPLAY
	primaryLabel.TextTruncate = Enum.TextTruncate.AtEnd
	detailLabel = UiKit.text(
		button,
		"Detail",
		UDim2.new(1, -left - 6, 0, 36),
		UDim2.fromOffset(left, 44),
		14,
		Enum.TextXAlignment.Left
	)
	detailLabel.TextColor3 = UiKit.MUTED
end

return HomeLoadout
