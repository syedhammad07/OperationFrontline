--!strict
-- Temporary weapon picker until the M6 loadout screen: opens on death and with
-- B, lists every weapon by slot, and sends ChooseWeapon. The choice applies at
-- the next spawn; the current choice is read back from the LoadoutPrimary /
-- LoadoutSecondary attributes the server sets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)

local WeaponPicker = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local buttons: { { button: TextButton, id: string, slot: string, name: string } } = {}

local function refresh()
	for _, entry in buttons do
		local chosen = player:GetAttribute(`Loadout{entry.slot}`) == entry.id
		entry.button.Text = (if chosen then "✓ " else "") .. entry.name
		entry.button.TextColor3 = if chosen then UiKit.ACCENT else UiKit.TEXT
	end
end

local function setOpen(open: boolean)
	gui.Enabled = open
	if open then
		refresh()
	end
end

function WeaponPicker.start()
	gui = UiKit.screen("WeaponPicker", 25)
	gui.Enabled = false
	local panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(520, 300), UDim2.fromScale(0.5, 0.42))
	local title = UiKit.text(panel, "Title", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 8), 20)
	title.Text = '<b>CHOOSE WEAPONS</b>  <font color="#a0a09b">(next spawn · B to close)</font>'
	local remote = Remotes.event("ChooseWeapon")
	local columns = { Primary = 0, Secondary = 0 }
	for _, config in Registry.all() do
		local slot = config.slot
		local row = columns[slot]
		columns[slot] = row + 1
		local x = if slot == "Primary" then 16 else 272
		local id = config.id
		local button = UiKit.button(
			panel,
			id,
			UDim2.fromOffset(232, 34),
			UDim2.fromOffset(x, 48 + row * 40),
			function()
				remote:FireServer(slot, id)
			end
		)
		table.insert(buttons, { button = button, id = id, slot = slot, name = config.displayName })
	end
	player:GetAttributeChangedSignal("LoadoutPrimary"):Connect(refresh)
	player:GetAttributeChangedSignal("LoadoutSecondary"):Connect(refresh)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.B then
			setOpen(not gui.Enabled)
		end
	end)
	local function watch(character: Model)
		setOpen(false)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				setOpen(true)
			end)
		end
	end
	if player.Character then
		task.spawn(watch, player.Character)
	end
	player.CharacterAdded:Connect(watch)
end

return WeaponPicker
