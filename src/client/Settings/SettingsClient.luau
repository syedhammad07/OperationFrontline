--!strict
-- The local player's settings (docs/M6_DESIGN.md, Settings). Starts from the
-- defaults, takes the saved copy from the profile the first time it arrives,
-- and from then on the client is the authority: every change applies at once
-- (listeners) and is sent to the server a moment after the last change, so
-- dragging a volume up ten steps sends one request.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Settings = require(ReplicatedStorage.Shared.Settings.Settings)

local ProfileClient = require(script.Parent.Parent.Progression.ProfileClient)

local SettingsClient = {}

local SAVE_DELAY_SECONDS = 1.5

type Listener = (settings: Settings.Settings) -> ()

local current: Settings.Settings = Settings.default()
local listeners: { Listener } = {}
local loadedFromProfile = false
local saveGeneration = 0

local function notify()
	for _, listener in listeners do
		task.spawn(listener, current)
	end
end

local function scheduleSave()
	if Workspace:GetAttribute("OF_TestRange") == true then
		return -- nothing is saved on the test range
	end
	saveGeneration += 1
	local mine = saveGeneration
	task.delay(SAVE_DELAY_SECONDS, function()
		if mine == saveGeneration then
			Remotes.event("SaveSettings"):FireServer(table.clone(current))
		end
	end)
end

local function replace(updated: Settings.Settings)
	if updated == current then
		return
	end
	current = updated
	notify()
	scheduleSave()
end

function SettingsClient.get(): Settings.Settings
	return current
end

function SettingsClient.set(key: string, value: any)
	replace(Settings.with(current, key, value))
end

-- One arrow press on the Settings screen.
function SettingsClient.step(key: string, direction: number)
	replace(Settings.step(current, key, direction))
end

function SettingsClient.loudness(category: Settings.Category): number
	return Settings.loudness(current, category)
end

-- Called now with the current settings, then after every change.
function SettingsClient.onChanged(listener: Listener)
	table.insert(listeners, listener)
	task.spawn(listener, current)
end

function SettingsClient.start()
	ProfileClient.onChanged(function(profile)
		if loadedFromProfile then
			return
		end
		loadedFromProfile = true
		current = Settings.clean(profile.settings)
		notify()
	end)
end

return SettingsClient
