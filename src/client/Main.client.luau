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
local HomeScreen = require(Client.UI.HomeScreen)
local Hud = require(Client.UI.Hud)
local KillEffects = require(Client.Effects.KillEffects)
local KilledBy = require(Client.UI.KilledBy)
local InputController = require(Client.Input.InputController)
local MapVote = require(Client.UI.MapVote)
local MatchHud = require(Client.UI.MatchHud)
local MovementController = require(Client.Movement.MovementController)
local MusicPlayer = require(Client.Audio.MusicPlayer)
local Outlines = require(Client.Effects.Outlines)
local ProfileClient = require(Client.Progression.ProfileClient)
local Projectiles = require(Client.Weapons.Projectiles)
local Results = require(Client.UI.Results)
local Scoreboard = require(Client.UI.Scoreboard)
local Settings = require(game:GetService("ReplicatedStorage").Shared.Settings.Settings)
local SettingsClient = require(Client.Settings.SettingsClient)
local UiKit = require(Client.UI.UiKit)
local WeaponController = require(Client.Weapons.WeaponController)
local WeaponPicker = require(Client.UI.WeaponPicker)
local ViewModel = require(Client.Weapons.ViewModel)
local Catalog = require(game:GetService("ReplicatedStorage").Shared.Cosmetics.Catalog)

ProfileClient.start()
-- Settings first: sound, HUD and menus read them as they start (M6).
SettingsClient.start()
SettingsClient.onChanged(function(settings)
	local theme = Settings.THEMES[settings.theme] or Settings.THEMES.Amber
	UiKit.setTheme(
		Color3.fromRGB(theme.accent[1], theme.accent[2], theme.accent[3]),
		Color3.fromRGB(theme.panel[1], theme.panel[2], theme.panel[3])
	)
end)
-- Equipped weapon skins (docs/M5_DESIGN.md) go on the first-person models.
ProfileClient.onChanged(function(profile)
	local byWeapon: { [string]: ViewModel.SkinColors } = {}
	for weaponId, skinId in profile.equipped.skins do
		local skin = Catalog.get("Skin", skinId)
		if skin then
			byWeapon[weaponId] = skin.colors :: any
		end
	end
	ViewModel.setSkins(byWeapon)
	-- The equipped gun charm (M6) hangs on every gun.
	local charm = if profile.equipped.charm ~= "" then Catalog.get("Charm", profile.equipped.charm) else nil
	ViewModel.setCharm(
		if charm and charm.style then { shape = charm.style, color = charm.colors.main } else nil
	)
end)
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
-- M6: effects, the death card, music and the home screen (opened at join).
Outlines.start()
KillEffects.start()
KilledBy.start()
MusicPlayer.start()
HomeScreen.start()

RunService.PreSimulation:Connect(function(dt: number)
	local frame = InputController.poll()
	if HomeScreen.blocksInput() then
		-- The menu is up: clicks and keys are for the menu, not the gun.
		frame = table.clone(frame)
		frame.fireHeld, frame.firePressed, frame.aimHeld = false, false, false
		frame.reloadPressed, frame.fireModePressed, frame.jumpPressed = false, false, false
		frame.slotRequest = nil
	end
	WeaponController.update(frame, dt)
	MovementController.update(frame, WeaponController.handling(), WeaponController.isAiming(), dt)
end)

RunService:BindToRenderStep("OF_Hud", Enum.RenderPriority.Last.Value, function()
	Hud.update(WeaponController.hudState())
end)

print("[OperationFrontline] client ready")
