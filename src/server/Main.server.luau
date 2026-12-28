--!strict
-- Server entry point: create the remotes, then start services in dependency
-- order (remotes before anything that connects to them; the target registry
-- before anything that registers or reads targets).
--
-- Two modes:
--   * match (default): teams, spawning, every mode, bots, saving;
--   * test range: set the Workspace attribute OF_TestRange = true in Studio to
--     get the M1/M2 shooting range and practice dummies instead of a match.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Server = script.Parent
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local BreakService = require(Server.Services.BreakService)
local CombatService = require(Server.Services.CombatService)
local DamageService = require(Server.Services.DamageService)
local DoorService = require(Server.Services.DoorService)
local GlassService = require(Server.Services.GlassService)
local HealthService = require(Server.Services.HealthService)
local LoadoutService = require(Server.Services.LoadoutService)
local MeleeService = require(Server.Services.MeleeService)
local TargetRegistry = require(Server.Services.TargetRegistry)

Remotes.createAll()
TargetRegistry.start()
DamageService.start()
HealthService.start()
LoadoutService.start()
CombatService.start()
GlassService.start()
BreakService.start()
MeleeService.start()
DoorService.start()

if Workspace:GetAttribute("OF_TestRange") == true then
	local TargetDummies = require(Server.Maps.TargetDummies)
	local TestRange = require(Server.Maps.TestRange)
	TestRange.build()
	TargetDummies.build()
	print("[OperationFrontline] server ready (test range)")
else
	local BotService = require(Server.Services.BotService)
	local CareerService = require(Server.Services.CareerService)
	local MatchService = require(Server.Services.MatchService)
	local MovementService = require(Server.Services.MovementService)
	local Ragdoll = require(Server.Services.Ragdoll)
	local ObjectiveService = require(Server.Services.ObjectiveService)
	local PickupService = require(Server.Services.PickupService)
	local ProgressionService = require(Server.Services.ProgressionService)
	local SpawnService = require(Server.Services.SpawnService)
	local TeamService = require(Server.Services.TeamService)
	TeamService.start()
	ProgressionService.start()
	CareerService.start()
	SpawnService.setDescriber(CareerService.describe) -- players spawn as their soldier (M7)
	MovementService.start()
	Ragdoll.start()
	SpawnService.start()
	PickupService.start()
	ObjectiveService.start()
	BotService.setGoals(ObjectiveService.goalFor)
	BotService.start()
	MatchService.start()
	print("[OperationFrontline] server ready (match)")
end
