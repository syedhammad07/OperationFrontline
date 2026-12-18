--!strict
-- Temporary weapon picker until the M6 loadout screen: opens on death and with
-- B, lists every weapon by slot, and sends ChooseWeapon. The choice applies at
-- the next spawn; the current choice is read back from the LoadoutPrimary /
-- LoadoutSecondary attributes the server sets.
-- Attachments: one button per slot cycles through what fits the selected
-- weapon (the server checks again) and sends ChooseAttachments; a stat line
-- compares the fitted weapon with the plain one. The M6 customisation screen
-- replaces this with a 3D preview and stat bars (GDD).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local UiKit = require(script.Parent.UiKit)

local WeaponPicker = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local buttons: { { button: TextButton, id: string, slot: string, name: string } } = {}
local editing: "Primary" | "Secondary" = "Primary"
local slotButtons: { [string]: TextButton } = {}
local tabButton: TextButton
local statLine: TextLabel
local attachmentRemote: RemoteEvent

local function editingId(): string?
	local id = player:GetAttribute(`Loadout{editing}`)
	return if typeof(id) == "string" and Registry.get(id) then id else nil
end

local function chosenAttachments(id: string): { string }
	local text = player:GetAttribute(`AttChosen_{id}`)
	return if typeof(text) == "string" then Attachments.decode(text) else {}
end

local function inSlot(ids: { string }, slot: string): string?
	for _, attachmentId in ids do
		local attachment = Attachments.get(attachmentId)
		if attachment and attachment.slot == slot then
			return attachmentId
		end
	end
	return nil
end

local function describe(base: any, fitted: any): string
	local function pair(label: string, before: number, after: number, format: string): string
		if math.abs(before - after) < 1e-6 then
			return `{label} {string.format(format, before)}`
		end
		return `{label} {string.format(format, before)}→<b>{string.format(format, after)}</b>`
	end
	return table.concat({
		pair("ADS", base.adsSeconds, fitted.adsSeconds, "%.2fs"),
		pair("Speed", base.moveSpeedMultiplier, fitted.moveSpeedMultiplier, "%.2f"),
		pair("Recoil", base.recoil.verticalDegrees, fitted.recoil.verticalDegrees, "%.2f°"),
		pair("Range", base.damage.falloffStart, fitted.damage.falloffStart, "%.0f"),
		pair("Mag", base.magazineSize, fitted.magazineSize, "%d"),
	}, "  ·  ")
end

local function refreshAttachments()
	local id = editingId()
	local base = id and Registry.get(id)
	tabButton.Text = `Editing: {if base then base.displayName else "—"}  (click to switch)`
	if not id or not base then
		return
	end
	local ids = chosenAttachments(id)
	local allowed = Attachments.allowedFor(base)
	for _, slot in Attachments.SLOTS do
		local button = slotButtons[slot]
		local current = inSlot(ids, slot)
		local attachment = current and Attachments.get(current)
		local available = allowed[slot] ~= nil
		button.Text =
			`{slot}: {if attachment then attachment.displayName elseif available then "None" else "—"}`
		button.TextColor3 = if attachment then UiKit.ACCENT elseif available then UiKit.TEXT else UiKit.MUTED
	end
	local fitted = Attachments.build(base, ids)
	statLine.Text = if fitted then describe(base, fitted) else ""
end

-- Moves one slot to its next option that fits within the five-attachment limit.
local function cycle(slot: Attachments.Slot)
	local id = editingId()
	local base = id and Registry.get(id)
	if not id or not base then
		return
	end
	local ids = chosenAttachments(id)
	local current = inSlot(ids, slot)
	local others: { string } = {}
	for _, attachmentId in ids do
		if attachmentId ~= current then
			table.insert(others, attachmentId)
		end
	end
	local options: { string } = { "" } -- "" is the empty slot
	for _, attachment in Attachments.allowedFor(base)[slot] or {} do
		table.insert(options, attachment.id)
	end
	local start = 1
	for index, option in options do
		if option == (current or "") then
			start = index
		end
	end
	for step = 1, #options do
		local option = options[(start - 1 + step) % #options + 1]
		local candidate = table.clone(others)
		if option ~= "" then
			table.insert(candidate, option)
		end
		if Attachments.build(base, candidate) then
			attachmentRemote:FireServer(id, candidate)
			return
		end
	end
end

local function refresh()
	for _, entry in buttons do
		local chosen = player:GetAttribute(`Loadout{entry.slot}`) == entry.id
		entry.button.Text = (if chosen then "✓ " else "") .. entry.name
		entry.button.TextColor3 = if chosen then UiKit.ACCENT else UiKit.TEXT
	end
	refreshAttachments()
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
	local panel = UiKit.panel(gui, "Panel", UDim2.fromOffset(520, 500), UDim2.fromScale(0.5, 0.48))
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
	attachmentRemote = Remotes.event("ChooseAttachments")
	local heading =
		UiKit.text(panel, "AttachmentsTitle", UDim2.fromOffset(232, 24), UDim2.fromOffset(272, 132), 16)
	heading.Text = "<b>ATTACHMENTS</b>"
	tabButton = UiKit.button(
		panel,
		"EditTab",
		UDim2.fromOffset(232, 30),
		UDim2.fromOffset(272, 158),
		function()
			editing = if editing == "Primary" then "Secondary" else "Primary"
			refreshAttachments()
		end
	)
	for index, slot in Attachments.SLOTS do
		slotButtons[slot] = UiKit.button(
			panel,
			`Slot{slot}`,
			UDim2.fromOffset(232, 30),
			UDim2.fromOffset(272, 158 + index * 34),
			function()
				cycle(slot)
			end
		)
	end
	statLine = UiKit.text(panel, "Stats", UDim2.new(1, -32, 0, 36), UDim2.fromOffset(16, 456), 13)
	statLine.TextWrapped = true
	player.AttributeChanged:Connect(function(name: string)
		if string.sub(name, 1, 10) == "AttChosen_" then
			refreshAttachments()
		end
	end)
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
