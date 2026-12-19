--!strict
-- This player's own profile, as the server last sent it (ProfileSync). Read
-- by the loadout picker (locks, prices, skins, crates) and the view model
-- (weapon skins). Display only: every change is asked of the server, which
-- decides with its own copy. Before the first copy arrives the default
-- profile stands in, so screens never wait on it.
-- The test range (Workspace OF_TestRange) runs no progression: the server
-- locks nothing there, so these checks lock nothing either.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local ProfileClient = {}

type Listener = (profile: Profile.Profile) -> ()

local current: Profile.Profile = Profile.default()
local listeners: { Listener } = {}

function ProfileClient.get(): Profile.Profile
	return current
end

function ProfileClient.isTestRange(): boolean
	return Workspace:GetAttribute("OF_TestRange") == true
end

-- The same rule LoadoutService applies on the server.
function ProfileClient.canUseWeapon(weaponId: string): boolean
	return ProfileClient.isTestRange() or Career.canUseWeapon(current, weaponId)
end

-- The ids in `ids` unlocked on this gun at its weapon level, in order.
function ProfileClient.allowedAttachments(weaponId: string, ids: { string }): { string }
	return if ProfileClient.isTestRange() then ids else Career.allowedAttachments(current, weaponId, ids)
end

-- Called with every new copy, and once straight away with the current one.
function ProfileClient.onChanged(listener: Listener)
	table.insert(listeners, listener)
	task.spawn(listener, current)
end

function ProfileClient.start()
	if ProfileClient.isTestRange() then
		return -- no ProfileSync on the test range
	end
	local remote = Remotes.event("ProfileSync")
	remote.OnClientEvent:Connect(function(raw: unknown)
		local profile, reason = Profile.fromStored(raw)
		if not profile then
			warn(`[ProfileClient] ignored a profile copy: {reason}`)
			return
		end
		current = profile
		for _, listener in listeners do
			task.spawn(listener, profile)
		end
	end)
	remote:FireServer() -- the copy sent at join may have arrived before this connected
end

return ProfileClient
