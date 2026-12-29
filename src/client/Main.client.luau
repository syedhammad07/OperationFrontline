--!strict
-- Client entry point. Waits for the game to finish loading (so shared modules
-- and remotes have replicated), starts each controller, then drives input,
-- weapons and movement once per frame before physics runs. Camera, view model
-- and HUD run on render-step bindings; bullets step after physics.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Client = script.Parent
local AudioController = require(Client.Audio.AudioController)
local CameraController = require(Client.Camera.CameraController)
local Locomotion = require(Client.Effects.Locomotion)
local DamageArrows = require(Client.UI.DamageArrows)
local Doors = require(Client.Effects.Doors)
local Reach = require(Client.Effects.Reach)
local Glass = require(Client.Effects.Glass)
local GunModel = require(Client.Weapons.GunModel)
local HomeScreen = require(Client.UI.HomeScreen)
local Hud = require(Client.UI.Hud)
local KillEffects = require(Client.Effects.KillEffects)
local Killcam = require(Client.Replay.Killcam)
local KilledBy = require(Client.UI.KilledBy)
local InputController = require(Client.Input.InputController)
local Lobby = require(Client.UI.Lobby)
local MapCurtain = require(Client.UI.MapCurtain)
local MapVote = require(Client.UI.MapVote)
local MatchHud = require(Client.UI.MatchHud)
local MeleeController = require(Client.Melee.MeleeController)
local MovementController = require(Client.Movement.MovementController)
local MusicPlayer = require(Client.Audio.MusicPlayer)
local ObjectiveHud = require(Client.UI.ObjectiveHud)
local ObjectiveView = require(Client.Effects.ObjectiveView)
local Outlines = require(Client.Effects.Outlines)
local ProfileClient = require(Client.Progression.ProfileClient)
local Projectiles = require(Client.Weapons.Projectiles)
local ReplayLog = require(Client.Replay.ReplayLog)
local Results = require(Client.UI.Results)
local Scoreboard = require(Client.UI.Scoreboard)
local ScopeOverlay = require(Client.UI.ScopeOverlay)
local Settings = require(game:GetService("ReplicatedStorage").Shared.Settings.Settings)
local SettingsClient = require(Client.Settings.SettingsClient)
local TeamTags = require(Client.Effects.TeamTags)
local ThankYou = require(Client.UI.ThankYou)
local ThirdPerson = require(Client.Camera.ThirdPerson)
local PromptHud = require(Client.UI.PromptHud)
local Tips = require(Client.UI.Tips)
local TouchControls = require(Client.UI.TouchControls)
local UiKit = require(Client.UI.UiKit)
local WeaponController = require(Client.Weapons.WeaponController)
local WeaponPicker = require(Client.UI.WeaponPicker)
local ViewModel = require(Client.Weapons.ViewModel)
local WorldGuns = require(Client.Weapons.WorldGuns)
local XpPops = require(Client.UI.XpPops)
local Catalog = require(game:GetService("ReplicatedStorage").Shared.Cosmetics.Catalog)

ProfileClient.start()
-- Settings first: sound, HUD and menus read them as they start (M6).
SettingsClient.start()
SettingsClient.onChanged(function(settings)
	ThirdPerson.setEnabled(settings.view == "Third")
	local theme = Settings.THEMES[settings.theme] or Settings.THEMES.Amber
	UiKit.setTheme(
		Color3.fromRGB(theme.accent[1], theme.accent[2], theme.accent[3]),
		Color3.fromRGB(theme.panel[1], theme.panel[2], theme.panel[3])
	)
end)
-- Equipped weapon skins (docs/M5_DESIGN.md) go on the first-person models.
ProfileClient.onChanged(function(profile)
	local byWeapon: { [string]: ViewModel.Skin } = {}
	for weaponId, skinId in profile.equipped.skins do
		local skin = Catalog.get("Skin", skinId)
		if skin then
			byWeapon[weaponId] = skin
		end
	end
	-- The sight colour first: painting the skins also paints the sights.
	local sight = Catalog.get("Sight", profile.equipped.sight) or Catalog.get("Sight", Catalog.DEFAULT_SIGHT)
	if sight then
		local rgb = sight.colors.main
		local color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
		GunModel.setReticle(color)
		ScopeOverlay.setColor(color)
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
DamageArrows.start()
Projectiles.start()
AudioController.start()
WeaponController.start()
WorldGuns.start()
MeleeController.start()
Locomotion.start()
ReplayLog.start()
-- Match screens (they switch themselves off on the test range).
MatchHud.start()
ObjectiveView.start()
ObjectiveHud.start()
Scoreboard.start()
Results.start()
MapVote.start()
MapCurtain.start()
WeaponPicker.start()
-- M6: effects, the death card, music and the home screen (opened at join).
Outlines.start()
TeamTags.start()
KillEffects.start()
Glass.start()
Doors.start()
Reach.start()
KilledBy.start()
XpPops.start()
Killcam.start()
MusicPlayer.start()
HomeScreen.start()
ThankYou.start()
TouchControls.start()
PromptHud.start()
Tips.start()

RunService.PreSimulation:Connect(function(dt: number)
	local frame = InputController.poll()
	local menu = HomeScreen.blocksInput() or UiKit.menuOpen()
	MeleeController.setPrompts(not menu and Lobby.state() == "Playing")
	if menu then
		-- A menu is up: clicks and keys are for the menu, not the gun.
		frame = table.clone(frame)
		frame.fireHeld, frame.firePressed, frame.aimHeld = false, false, false
		frame.reloadPressed, frame.fireModePressed, frame.jumpPressed = false, false, false
		frame.meleePressed, frame.dropPressed = false, false
		frame.slotRequest = nil
	end
	frame = MeleeController.update(frame)
	WeaponController.setStowed(MeleeController.isOut())
	WeaponController.update(frame, dt)
	MovementController.update(frame, WeaponController.handling(), WeaponController.isAiming(), dt)
end)

-- Menus need a free mouse. In a match Roblox's first-person camera locks it to
-- the centre every frame (Modal buttons did not undo that), so while a menu is
-- open in a match the view is held still as a Scriptable camera, which the
-- camera script leaves alone, and handed back on close. Before deploying, the
-- home screen runs its own Scriptable camera, so only the mouse is freed then.
local frozenView: CFrame? = nil
RunService:BindToRenderStep("OF_MenuCursor", Enum.RenderPriority.Camera.Value + 3, function()
	local camera = Workspace.CurrentCamera
	local deployed = Lobby.state() == "Playing"
	if UiKit.menuOpen() then
		if deployed and camera then
			frozenView = frozenView or camera.CFrame
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = frozenView :: CFrame
		end
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	elseif frozenView then
		frozenView = nil
		if camera then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
end)

RunService:BindToRenderStep("OF_Hud", Enum.RenderPriority.Last.Value, function()
	Hud.update(WeaponController.hudState(), MeleeController.hud())
	TouchControls.update()
end)

Players.LocalPlayer:SetAttribute("ClientReady", true) -- the join screen fades out
print("[OperationFrontline] client ready")
