--!strict
-- Teams for team modes (GDD, Shared match system > Team assignment): new
-- joiners fill the smaller team. Bots are not Players, so they carry their
-- team as a model attribute (TargetRegistry.teamOf reads both).
-- Party grouping and the hidden skill rating are not built yet (known issues).

local Players = game:GetService("Players")
local Teams = game:GetService("Teams")

local TeamBalance = require(game:GetService("ReplicatedStorage").Shared.Match.TeamBalance)

local TeamService = {}

local COLOURS: { [string]: BrickColor } = {
	Alpha = BrickColor.new("Bright blue"),
	Bravo = BrickColor.new("Bright orange"),
}

local teamNames: { string } = {}
local teamObjects: { [string]: Team } = {}

-- Real players on each team.
function TeamService.counts(): { [string]: number }
	local counts: { [string]: number } = {}
	for _, name in teamNames do
		counts[name] = 0
	end
	for _, player in Players:GetPlayers() do
		local team = player.Team
		if team and counts[team.Name] then
			counts[team.Name] += 1
		end
	end
	return counts
end

function TeamService.assign(player: Player)
	if #teamNames == 0 then
		player.Team = nil
		return
	end
	local counts = TeamService.counts()
	local current = player.Team
	if current and counts[current.Name] then
		counts[current.Name] -= 1 -- do not count the player against their own team
	end
	player.Team = teamObjects[TeamBalance.pickTeam(teamNames, counts)]
end

-- Sets up the teams a mode uses (an empty list for free-for-all) and places everyone.
function TeamService.configure(names: { string })
	for _, team in Teams:GetTeams() do
		if not table.find(names, team.Name) then
			team:Destroy()
		end
	end
	teamNames = table.clone(names)
	table.clear(teamObjects)
	for _, name in names do
		local team = Teams:FindFirstChild(name)
		if not team then
			team = Instance.new("Team")
			team.Name = name
			team.TeamColor = COLOURS[name] or BrickColor.Gray()
			team.AutoAssignable = false
			team.Parent = Teams
		end
		teamObjects[name] = team :: Team
	end
	for _, player in Players:GetPlayers() do
		player.Team = nil
	end
	for _, player in Players:GetPlayers() do
		TeamService.assign(player)
	end
end

function TeamService.names(): { string }
	return table.clone(teamNames)
end

function TeamService.colour(name: string?): Color3
	local brick = if name then COLOURS[name] else nil
	-- Free For All: everyone wears the enemy colour, because everyone is one.
	return (if brick then brick else COLOURS.Bravo).Color
end

function TeamService.start()
	Players.PlayerAdded:Connect(TeamService.assign)
end

return TeamService
