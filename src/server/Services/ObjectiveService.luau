--!strict
-- Runs the zones of Domination and the flags of Capture the Flag during a live
-- match: who stands where, what changes hands, and what it scores. The rules
-- are in Shared/Match (Zones, Flags); this moves the real thing.
--
-- Clients draw everything from Workspace.Objectives:
--   Zone_A..C: parts at ground level with the attributes Zone (letter), Owner,
--              Side, Progress (0 to 1) and Contested;
--   Flag_<team>: a model with the attributes FlagTeam, Place ("Home",
--              "Carried", "Dropped") and Carrier (a target id), welded to its
--              carrier's back while carried;
--   Stand_<team>: the flag's home, a part with the attribute StandTeam.
-- What happened goes out through the Objective remote.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BotGoals = require(ReplicatedStorage.Shared.Match.BotGoals)
local Flags = require(ReplicatedStorage.Shared.Match.Flags)
local MatchState = require(ReplicatedStorage.Shared.Match.MatchState)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Xp = require(ReplicatedStorage.Shared.Progression.Xp)
local Zones = require(ReplicatedStorage.Shared.Match.Zones)

local MapService = require(script.Parent.Parent.Maps.MapService)
local ObjectiveModels = require(script.Parent.ObjectiveModels)
local TargetRegistry = require(script.Parent.TargetRegistry)

local ObjectiveService = {}

export type Scored = {
	read points: { [string]: number }, -- for the teams
	read earned: { [string]: number }, -- XP, by target id
}

local STEP_SECONDS = 0.2
local SEED_SECONDS = 20 -- how often a bot may change its mind
local FALL_STUDS = 60 -- a flag dropped this far below its stand goes home at once

type Running = {
	mode: MatchState.Mode,
	folder: Folder,
	zones: { Zones.Zone },
	places: { Vector3 },
	zoneParts: { BasePart },
	payAt: number,
	flags: Flags.Set,
	homes: { [string]: Vector3 },
	flagModels: { [string]: Model },
}

local running: Running? = nil
local listener: ((Scored) -> ())? = nil
local remote: RemoteEvent
local nextStepAt = 0

local function now(): number
	return Workspace:GetServerTimeNow()
end

function ObjectiveService.onScored(callback: (Scored) -> ())
	listener = callback
end

local function award(points: { [string]: number }, earned: { [string]: number })
	if listener then
		listener({ points = points, earned = earned })
	end
end

local function living(): { TargetRegistry.Target }
	local list = {}
	for _, target in TargetRegistry.all() do
		if target.humanoid.Health > 0 and target.model:IsDescendantOf(Workspace) then
			table.insert(list, target)
		end
	end
	return list
end

local function isNear(position: Vector3, place: Vector3, radius: number, height: number): boolean
	local offset = position - place
	return math.abs(offset.Y) <= height and Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius
end

-- Tells everyone what happened, and pays the people who did it.
local function report(kind: string, team: string, zone: string?, doers: { TargetRegistry.Target })
	local worth = (Xp.OBJECTIVES :: { [string]: number })[kind] or 0
	local userIds: { number } = {}
	local earned: { [string]: number } = {}
	for _, doer in doers do
		earned[doer.id] = worth
		if doer.player then
			table.insert(userIds, doer.player.UserId)
		end
	end
	remote:FireAllClients(kind, team, zone, userIds)
	return earned
end

-- Zones ----------------------------------------------------------------------

local function showZone(part: BasePart, zone: Zones.Zone)
	part:SetAttribute("Owner", zone.owner)
	part:SetAttribute("Side", zone.side)
	part:SetAttribute("Progress", math.round(zone.progress * 50) / 50) -- fewer updates to send
	part:SetAttribute("Contested", zone.contested)
end

local function stepZones(run: Running, soldiers: { TargetRegistry.Target })
	for index, place in run.places do
		local inside: { [string]: number } = {}
		local people: { [string]: { TargetRegistry.Target } } = {}
		for _, target in soldiers do
			local team = TargetRegistry.teamOf(target)
			if team and isNear(target.root.Position, place, Zones.RADIUS, Zones.HEIGHT) then
				inside[team] = (inside[team] or 0) + 1
				people[team] = people[team] or {}
				table.insert(people[team], target)
			end
		end
		local zone, event = Zones.step(run.zones[index], inside, STEP_SECONDS)
		run.zones[index] = zone
		showZone(run.zoneParts[index], zone)
		if event then
			local team = next(inside) :: string -- alone inside, or nothing would have happened
			award({}, report(`Zone{event}`, team, Zones.LETTERS[index], people[team]))
		end
	end
	if now() >= run.payAt then
		run.payAt += Zones.PAY_SECONDS
		local held = Zones.held(run.zones)
		if next(held) then
			award(held, {})
		end
	end
end

-- Flags ----------------------------------------------------------------------

local function showFlag(run: Running, team: string)
	local flag = run.flags[team]
	local model = run.flagModels[team]
	model:SetAttribute("Place", flag.place)
	model:SetAttribute("Carrier", flag.carrier)
	local carrier = if flag.carrier then TargetRegistry.byId(flag.carrier) else nil
	if carrier then
		ObjectiveModels.carry(model, carrier.model)
	else
		ObjectiveModels.plant(model, flag.position or run.homes[team])
	end
end

-- The ground under a fallen carrier, so the flag does not hang in the air.
local function groundUnder(position: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = TargetRegistry.models()
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(position, Vector3.new(0, -40, 0), params)
	return if hit then hit.Position else position - Vector3.new(0, 3, 0)
end

local function dropFlag(run: Running, id: string, position: Vector3)
	local flags, dropped = Flags.drop(run.flags, id, groundUnder(position), now())
	if not dropped then
		return
	end
	run.flags = flags
	showFlag(run, dropped.team)
	report("FlagDropped", dropped.team, nil, {})
end

-- Carriers who died, left or fell off the map let go of the flag.
local function dropLostFlags(run: Running)
	for _, flag in run.flags do
		local id = flag.carrier
		if id then
			local target = TargetRegistry.byId(id)
			if not target or target.humanoid.Health <= 0 then
				local pivot = run.flagModels[flag.team]:GetPivot().Position
				local lost = pivot.Y < run.homes[flag.team].Y - FALL_STUDS
				dropFlag(run, id, if lost then run.homes[flag.team] else pivot)
			end
		end
	end
end

local function touchFlags(run: Running, target: TargetRegistry.Target, team: string)
	for flagTeam, flag in run.flags do
		local place = flag.position or run.homes[flagTeam]
		if
			flag.place == "Carried"
			or not isNear(target.root.Position, place, Flags.TOUCH_STUDS, Flags.TOUCH_HEIGHT)
		then
			continue
		end
		local flags, event = Flags.touch(run.flags, flagTeam, target.id, team)
		if event then
			run.flags = flags
			for each in flags do
				showFlag(run, each)
			end
			local earned = report(`Flag{event}`, team, nil, { target })
			award(if event == "Captured" then { [team] = 1 } else {}, earned)
			return
		end
	end
end

local function stepFlags(run: Running, soldiers: { TargetRegistry.Target })
	dropLostFlags(run)
	for _, target in soldiers do
		local team = TargetRegistry.teamOf(target)
		if team then
			touchFlags(run, target, team)
		end
		if running ~= run then
			return -- that capture ended the match
		end
	end
	local flags, returned = Flags.expire(run.flags, now())
	if returned then
		run.flags = flags
		showFlag(run, returned)
		report("FlagReturned", returned, nil, {})
	end
end

-- Running --------------------------------------------------------------------

local function build(mode: MatchState.Mode): Running?
	local spots = MapService.objectives()
	if not spots then
		warn(`[ObjectiveService] this map has no places for {mode.displayName}`)
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "Objectives"
	local run: Running = {
		mode = mode,
		folder = folder,
		zones = {},
		places = {},
		zoneParts = {},
		payAt = now() + Zones.PAY_SECONDS,
		flags = Flags.new({}),
		homes = {},
		flagModels = {},
	}
	if mode.objective == "Zones" then
		run.places = spots.zones
		for index, place in spots.zones do
			run.zones[index] = Zones.new()
			run.zoneParts[index] = ObjectiveModels.zone(folder, Zones.LETTERS[index], place, Zones.RADIUS)
			showZone(run.zoneParts[index], run.zones[index])
		end
	else
		run.flags = Flags.new(mode.teams)
		run.homes = spots.flags
		for _, team in mode.teams do
			ObjectiveModels.stand(folder, team, spots.flags[team])
			run.flagModels[team] = ObjectiveModels.flag(folder, team)
			showFlag(run, team)
		end
	end
	folder.Parent = Workspace
	return run
end

-- Takes everything away: the match is over, or another mode is next.
function ObjectiveService.stop()
	local run = running
	running = nil
	if run then
		for _, model in run.flagModels do
			model:Destroy() -- may be on somebody's back, not in the folder
		end
		run.folder:Destroy()
	end
end

-- Fresh zones or flags for a match going live; nothing in the other modes.
function ObjectiveService.begin(mode: MatchState.Mode)
	ObjectiveService.stop()
	if mode.objective then
		running = build(mode)
	end
end

-- Where a bot should go, or nil to go by its own judgement.
function ObjectiveService.goalFor(id: string, team: string?, from: Vector3): BotGoals.Goal?
	local run = running
	if not run or not team then
		return nil
	end
	-- Differs per bot, and changes now and then: a number from 0 to 1.
	local turn = math.floor(now() / SEED_SECONDS)
	local sum = turn * 31
	for index = 1, #id do
		sum += string.byte(id, index) * (index + 6)
	end
	local seed = (sum * 0.6180339) % 1
	if run.mode.objective == "Zones" then
		return BotGoals.zone(run.zones, run.places, team, from, seed)
	end
	local enemy = if team == run.mode.teams[1] then run.mode.teams[2] else run.mode.teams[1]
	return BotGoals.flag(run.flags, run.homes, id, team, enemy, function(carrier: string): Vector3?
		local target = TargetRegistry.byId(carrier)
		return if target then target.root.Position else nil
	end, seed)
end

function ObjectiveService.start()
	remote = Remotes.event("Objective")
	RunService.Heartbeat:Connect(function()
		local run = running
		local t = now()
		if not run or t < nextStepAt then
			return
		end
		nextStepAt = t + STEP_SECONDS
		if run.mode.objective == "Zones" then
			stepZones(run, living())
		else
			stepFlags(run, living())
		end
	end)
end

return ObjectiveService
