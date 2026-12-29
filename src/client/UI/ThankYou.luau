--!strict
-- The thank-you after a second finished match: shows the skin the player was just
-- given and, separately, asks what they think of the game. The skin is theirs
-- already (Rewards.THANKS_SKIN, granted with the match); no button here earns it,
-- because rewarding ratings or reviews is not something we do.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local DefaultLoadout = require(ReplicatedStorage.Shared.Weapons.DefaultLoadout)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Rewards = require(ReplicatedStorage.Shared.Progression.Rewards)

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local Feedback = require(script.Parent.Feedback)
local GunPreview = require(script.Parent.GunPreview)
local Lobby = require(script.Parent.Lobby)
local UiKit = require(script.Parent.UiKit)

local ThankYou = {}

local WIDTH, HEIGHT = 520, 400
local MARGIN = 24

local gui: ScreenGui
local preview: GunPreview.Live
local useButton: TextButton
local waiting = false

local function primary(): string
	local id = Players.LocalPlayer:GetAttribute("LoadoutPrimary")
	return if typeof(id) == "string" then id else DefaultLoadout.Primary
end

local function close()
	gui.Enabled = false
	preview.stop()
end

function ThankYou.show()
	local skin = Catalog.get("Skin", Rewards.THANKS_SKIN)
	if not skin then
		return
	end
	useButton.Text = "Put it on my gun"
	preview.show(primary(), {}, skin)
	preview.start()
	gui.Enabled = true
	AudioController.levelUp()
	task.spawn(function() -- left open, it must not cover the field, the results or the vote
		repeat
			task.wait(0.25)
		until not gui.Enabled or not Lobby.wanted()
		if gui.Enabled then
			close()
		end
	end)
end

-- Waits for the lobby, so the card never covers the results, the vote or a fight.
local function showInLobby()
	if waiting then
		return
	end
	waiting = true
	task.spawn(function()
		repeat
			task.wait(0.5)
		until Lobby.wanted()
		waiting = false
		ThankYou.show()
	end)
end

local function line(parent: Instance, name: string, y: number, height: number, size: number): TextLabel
	local label = UiKit.text(
		parent,
		name,
		UDim2.fromOffset(WIDTH - 2 * MARGIN, height),
		UDim2.fromOffset(MARGIN, y),
		size,
		Enum.TextXAlignment.Left
	)
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	return label
end

local function build()
	gui = UiKit.menuScreen("ThankYou", 45) -- over the home screen
	gui.Enabled = false
	local shade = Instance.new("TextButton") -- takes clicks meant for the menu behind
	shade.Name = "Shade"
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.45
	shade.Size = UDim2.fromScale(1, 1)
	shade.Parent = gui
	local panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(WIDTH, HEIGHT), UDim2.fromScale(0.5, 0.5))
	panel.BackgroundTransparency = UiKit.SOLID
	UiKit.fit(panel, WIDTH + 40, HEIGHT + 40)
	local title = line(panel, "Title", 16, 40, 34)
	title.Font = UiKit.FONT_DISPLAY
	title.Text = "Two matches in. Thank you!"
	line(panel, "Gift", 60, 22, 16).Text = "The <b>First Tour</b> skin is yours to keep. It fits every gun."
	preview =
		GunPreview.live(panel, "Gun", UDim2.fromOffset(WIDTH - 2 * MARGIN, 150), UDim2.fromOffset(MARGIN, 90))
	line(panel, "Ask", 256, 44, 15).Text =
		"What should we fix or add next? Tell us here. You can also rate the game on its Roblox page. Your skin stays either way."
	local width = (WIDTH - 2 * MARGIN - 12) / 2
	local function button(name: string, x: number, y: number, w: number, onClick: () -> ()): TextButton
		return UiKit.button(panel, name, UDim2.fromOffset(w, 36), UDim2.fromOffset(x, y), onClick)
	end
	useButton = button("Use", MARGIN, 306, width, function()
		Remotes.event("EquipCosmetic"):FireServer("Skin", Rewards.THANKS_SKIN, primary())
		useButton.Text = "It's on your gun"
	end)
	UiKit.setPrimary(useButton, true)
	local ask: TextButton
	ask = button("Feedback", MARGIN + width + 12, 306, width, function()
		if not Feedback.ask() then
			ask.Text = "Roblox couldn't open feedback"
		end
	end)
	ask.Text = "Tell us what you think"
	button("Close", MARGIN, 350, WIDTH - 2 * MARGIN, close).Text = "Back to the lobby"
end

function ThankYou.start()
	build()
	UiKit.onTheme(function()
		UiKit.setPrimary(useButton, true)
	end)
	Remotes.event("MatchResults").OnClientEvent:Connect(function(results: unknown)
		local rewards = if typeof(results) == "table" then (results :: any).rewards else nil
		local items = if typeof(rewards) == "table" then rewards.items else nil
		if typeof(items) == "table" and table.find(items, Rewards.THANKS_KEY) then
			showInLobby()
		end
	end)
end

return ThankYou
