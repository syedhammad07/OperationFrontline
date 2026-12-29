--!strict
-- Where the player stands between the lobby and the field, for the screens
-- that depend on it. The server decides (attributes InMenu, AwaitingDeploy and
-- RespawnAt, see SpawnService); this asks to deploy and words the button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local Killcam = require(script.Parent.Parent.Replay.Killcam)
local UiKit = require(script.Parent.UiKit)

local Lobby = {}

-- Joining = never deployed yet; Waiting = dead or between matches.
export type State = "Joining" | "Waiting" | "Playing"

local player = Players.LocalPlayer
local asked = false -- Deploy was pressed and the server has not spawned us yet

function Lobby.state(): State
	if player:GetAttribute("InMenu") == true then
		return "Joining"
	end
	return if player:GetAttribute("AwaitingDeploy") == true then "Waiting" else "Playing"
end

local function matchAttribute(name: string): unknown
	local match = ReplicatedStorage:FindFirstChild("Match")
	return match and match:GetAttribute(name)
end

-- The match is over and the next one is not ready: results, the vote and the
-- map change have the screen.
local function betweenMatches(): boolean
	local phase = matchAttribute("Phase")
	return phase == "Results" or phase == "Vote" or matchAttribute("LoadingMap") ~= nil
end

-- Whether the lobby should be on screen now.
function Lobby.wanted(): boolean
	local state = Lobby.state()
	if state == "Waiting" then
		return not betweenMatches() and not Killcam.watching()
	end
	-- Not deployed yet: the menu stays, but steps aside so they can vote too.
	return state == "Joining" and matchAttribute("Phase") ~= "Vote"
end

function Lobby.deploy()
	asked = true
	Remotes.event("Deploy"):FireServer()
end

function Lobby.reset()
	asked = false
end

-- What the main button says, counting down to the earliest deploy.
function Lobby.buttonText(): string
	if Lobby.state() == "Playing" then
		return "Resume"
	end
	local readyAt = player:GetAttribute("RespawnAt")
	local left = if typeof(readyAt) == "number" then math.ceil(readyAt - UiKit.now()) else 0
	local word = if asked then "Deploying" else "Deploy"
	return if left > 0 then `{word} in {left}` else word
end

return Lobby
