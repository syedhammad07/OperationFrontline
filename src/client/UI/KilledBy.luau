--!strict
-- "Killed by" (docs/M6_DESIGN.md, Clearer): when the local player dies, shows
-- who did it with their calling card and title, the gun, and whether it was
-- a headshot, for a few seconds. Bots show the default card.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local CardView = require(script.Parent.CardView)
local UiKit = require(script.Parent.UiKit)

local KilledBy = {}

local SHOW_SECONDS = 5

local player = Players.LocalPlayer
local gui: ScreenGui
local holder: Frame
local detail: TextLabel
local shownAt = 0
local last: string? = nil -- this death in one line, for the lobby

local function onKillFeed(
	killerName: unknown,
	_: unknown,
	_victimName: unknown,
	_: unknown,
	weaponId: unknown,
	headshot: unknown,
	_effect: unknown,
	_position: unknown,
	killerUserId: unknown,
	victimUserId: unknown
)
	-- Names in the feed are display names; match players by user id.
	if victimUserId ~= player.UserId or typeof(killerName) ~= "string" or killerUserId == player.UserId then
		return
	end
	for _, child in holder:GetChildren() do
		child:Destroy()
	end
	local killer = if typeof(killerUserId) == "number" then Players:GetPlayerByUserId(killerUserId) else nil
	local cardId = if killer then killer:GetAttribute("Card") else nil
	local titleId = if killer then killer:GetAttribute("Title") else nil
	CardView.render(holder, {
		cardId = if typeof(cardId) == "string" then cardId else nil,
		titleId = if typeof(titleId) == "string" then titleId else nil,
		name = killerName,
	})
	local weapon = if typeof(weaponId) == "string" then Registry.get(weaponId) else nil
	detail.Text = string.format(
		"%s%s",
		UiKit.escape(if weapon then weapon.displayName else Melee.nameOf(weaponId) or "Unknown"),
		if headshot == true then ", <b>headshot</b>" else ""
	)
	last = `Killed by <b>{UiKit.escape(killerName)}</b> with {detail.Text}`
	gui.Enabled = true
	shownAt = os.clock()
	local mine = shownAt
	task.delay(SHOW_SECONDS, function()
		if shownAt == mine then
			gui.Enabled = false
		end
	end)
end

-- Who ended the last life, in one line, until the next one starts.
function KilledBy.last(): string?
	return last
end

-- Makes room for the lobby.
function KilledBy.hide()
	gui.Enabled = false
end

function KilledBy.start()
	gui = UiKit.screen("KilledBy", 30)
	gui.Enabled = false
	local panel =
		UiKit.panel(gui, "Panel", UDim2.fromOffset(380, 150), UDim2.new(0, 32, 0.5, 0), Vector2.new(0, 0.5))
	UiKit.fit(panel, 900, 480)
	local header = UiKit.text(
		panel,
		"Header",
		UDim2.new(1, -24, 0, 22),
		UDim2.fromOffset(12, 8),
		15,
		Enum.TextXAlignment.Left
	)
	header.Font = UiKit.FONT_DISPLAY
	header.Text = "Killed by"
	UiKit.accented(header, "TextColor3")
	holder = Instance.new("Frame")
	holder.Name = "CardHolder"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, -24, 0, 84)
	holder.Position = UDim2.fromOffset(12, 32)
	holder.Parent = panel
	detail = UiKit.text(
		panel,
		"Detail",
		UDim2.new(1, -24, 0, 22),
		UDim2.fromOffset(12, 120),
		15,
		Enum.TextXAlignment.Left
	)
	Remotes.event("KillFeed").OnClientEvent:Connect(onKillFeed)
	-- Gone once the player is back in.
	player.CharacterAdded:Connect(function()
		gui.Enabled = false
		last = nil
	end)
end

return KilledBy
