--!strict
-- Client entry point. Waits for the game to finish loading (so shared modules
-- and remotes have replicated), starts each controller, then drives input,
-- weapons and movement once per frame before physics runs. Camera, view model
-- and HUD run on render-step bindings; bullets step after physics.

local RunService = game:GetService("RunService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Client = script.Parent
local AudioController = require(Client.Audio.AudioController)
local CameraController = require(Client.Camera.CameraController)
local Hud = require(Client.UI.Hud)
local InputController = require(Client.Input.InputController)
local MapVote = require(Client.UI.MapVote)
local MatchHud = require(Client.UI.MatchHud)
local MovementController = require(Client.Movement.MovementController)
local Projectiles = require(Client.Weapons.Projectiles)
local Results = require(Client.UI.Results)
local Scoreboard = require(Client.UI.Scoreboard)
local WeaponController = require(Client.Weapons.WeaponController)
local WeaponPicker = require(Client.UI.WeaponPicker)

InputController.start()
MovementController.start()
CameraController.start()
Hud.start()
Projectiles.start()
AudioController.start()
WeaponController.start()
-- Match screens (they switch themselves off on the test range).
MatchHud.start()
Scoreboard.start()
Results.start()
MapVote.start()
WeaponPicker.start()

RunService.PreSimulation:Connect(function(dt: number)
	local frame = InputController.poll()
	WeaponController.update(frame, dt)
	MovementController.update(frame, WeaponController.handling(), WeaponController.isAiming(), dt)
end)

RunService:BindToRenderStep("OF_Hud", Enum.RenderPriority.Last.Value, function()
	Hud.update(WeaponController.hudState())
end)

print("[OperationFrontline] client ready")
