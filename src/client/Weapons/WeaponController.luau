--!strict
-- The local player's weapons: switching, firing, fire modes, reloads, aiming
-- down sights and recoil. Every rule comes from shared, unit-tested modules
-- (Loadout, FireControl, Recoil, Spread); this file wires them to input, the
-- camera, the view model and the server.
--
-- Switching is predicted and sent with a sequence number; the server replies
-- with the slot it holds and the client follows the reply to its latest
-- request. Ammo is predicted too; if the server rejects a shot for ammo it
-- sends its count and the client adopts it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attachments = require(ReplicatedStorage.Shared.Weapons.Attachments)
local AudioController = require(script.Parent.Parent.Audio.AudioController)
local CameraController = require(script.Parent.Parent.Camera.CameraController)
local DefaultLoadout = require(ReplicatedStorage.Shared.Weapons.DefaultLoadout)
local FireControl = require(ReplicatedStorage.Shared.Combat.FireControl)
local PlaceholderModels = require(script.Parent.PlaceholderModels)
local Effects = require(script.Parent.Effects)
local CrosshairView = require(script.Parent.Parent.UI.CrosshairView)
local Hud = require(script.Parent.Parent.UI.Hud)
local InputController = require(script.Parent.Parent.Input.InputController)
local Loadout = require(ReplicatedStorage.Shared.Weapons.Loadout)
local Reach = require(script.Parent.Parent.Effects.Reach)
local Melee = require(ReplicatedStorage.Shared.Combat.Melee)
local MovementController = require(script.Parent.Parent.Movement.MovementController)
local MovementState = require(ReplicatedStorage.Shared.Movement.MovementState)
local Recoil = require(ReplicatedStorage.Shared.Combat.Recoil)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local ReloadMotion = require(ReplicatedStorage.Shared.Weapons.ReloadMotion)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local ScopeOverlay = require(script.Parent.Parent.UI.ScopeOverlay)
local Shooting = require(script.Parent.Shooting)
local Spread = require(ReplicatedStorage.Shared.Combat.Spread)
local ThirdPerson = require(script.Parent.Parent.Camera.ThirdPerson)
local ViewModel = require(script.Parent.ViewModel)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local WeaponController = {}

type Slot = "Primary" | "Secondary"

local WALK_SPEED = 16 -- spread grows with speed relative to walking
local MAX_SHOTS_PER_FRAME = 3
local SCOPE_AT = 0.85 -- how far into aiming the eye reaches the scope
local ACTION_DELAY_SECONDS = 0.14 -- from the shot to working the pump, bolt or lever
local ACTION_SECONDS = 0.42

local player = Players.LocalPlayer

-- The weapons the server will give this life (set with ChooseWeapon), or the
-- default loadout until the attributes arrive.
local function chosenSlots(): Loadout.Slots
	local primary = player:GetAttribute("LoadoutPrimary")
	local secondary = player:GetAttribute("LoadoutSecondary")
	if typeof(primary) ~= "string" or typeof(secondary) ~= "string" then
		return DefaultLoadout
	end
	local primaryConfig, secondaryConfig = Registry.get(primary), Registry.get(secondary)
	if
		not primaryConfig
		or primaryConfig.slot ~= "Primary"
		or not secondaryConfig
		or secondaryConfig.slot ~= "Secondary"
	then
		return DefaultLoadout
	end
	return { Primary = primary, Secondary = secondary }
end

-- The weapon as the server fitted it for this life (AttActive_<id>), built by
-- the same shared function the server uses; cached per attachment text.
local fittedCache: { [string]: WeaponConfig.Config } = {}
local function fitted(id: string): WeaponConfig.Config?
	local base = Registry.get(id)
	if not base then
		return nil
	end
	local text = player:GetAttribute(`AttActive_{id}`)
	if typeof(text) ~= "string" or text == "" then
		return base
	end
	local key = `{id}:{text}`
	local cached = fittedCache[key]
	if not cached then
		cached = Attachments.build(base, Attachments.decode(text)) or base
		fittedCache[key] = cached
	end
	return cached
end

local loadout = Loadout.new(chosenSlots(), fitted, os.clock())
local fireStates: { [string]: FireControl.State } = {}
local recoil = Recoil.new()
local adsProgress = 0
local aimWanted = false
local alive = false
local stowed = false -- a knife, stick or bottle is in hand instead (MeleeController)
local unstowedAt = -math.huge
local sequence = 0
local reloadHeard = 0 -- how much of the current reload has been played
local shotAt = -math.huge
local actionHeard = true
local remotes: { equip: RemoteEvent?, reload: RemoteEvent? } = {}

local function equippedConfig(): WeaponConfig.Config
	return fitted(Loadout.equippedId(loadout)) :: WeaponConfig.Config
end

local function showWeapon()
	local id = Loadout.equippedId(loadout)
	local text = player:GetAttribute(`AttActive_{id}`)
	ViewModel.show(id, if typeof(text) == "string" then text else nil)
end

local function fireStateFor(config: WeaponConfig.Config): FireControl.State
	return fireStates[config.id] or FireControl.new(config)
end

local function otherSlot(slot: Slot): Slot
	return if slot == "Primary" then "Secondary" else "Primary"
end

local function isSprinting(stance: MovementState.Stance): boolean
	return stance == "Sprint" or stance == "TacticalSprint"
end

local function switchTo(slot: Slot)
	local config = equippedConfig()
	fireStates[config.id] = FireControl.cancelReload(fireStateFor(config)) -- switching cancels a reload
	loadout = Loadout.requestSwitch(loadout, slot, fitted, os.clock())
	showWeapon()
	AudioController.handling("Draw", equippedConfig().class)
end

local function onEquipReply(replySequence: unknown, slot: unknown)
	if replySequence ~= sequence then
		return -- a reply to an older request; a newer one is in flight
	end
	if (slot == "Primary" or slot == "Secondary") and slot ~= loadout.equipped then
		switchTo(slot)
	end
end

local function onAmmoSync(weaponId: unknown, magazine: unknown, reserve: unknown)
	if typeof(weaponId) ~= "string" or typeof(magazine) ~= "number" or typeof(reserve) ~= "number" then
		return
	end
	local config = fitted(weaponId)
	if not config then
		return
	end
	local synced: any = table.clone(fireStateFor(config))
	local most = config.magazineSize + (if config.noChamberedRound then 0 else 1)
	synced.magazine = math.clamp(math.floor(magazine), 0, most)
	synced.reserve = math.max(0, math.floor(reserve))
	fireStates[weaponId] = synced
end

-- A kill earned a spare magazine; the server has already added it.
local function onResupply(weaponId: unknown)
	local config = if typeof(weaponId) == "string" then fitted(weaponId) else nil
	if config then
		fireStates[config.id] = FireControl.resupply(fireStateFor(config), config)
	end
end

local function requestReload(
	config: WeaponConfig.Config,
	state: FireControl.State,
	now: number
): FireControl.State
	local reloading = FireControl.startReload(state, config, now)
	if reloading ~= state and remotes.reload then
		remotes.reload:FireServer("start")
	end
	return reloading
end

local function currentSpread(config: WeaponConfig.Config): number
	return Spread.coneDegrees(
		config.spread,
		adsProgress,
		MovementController.speed() / WALK_SPEED,
		MovementController.grounded(),
		MovementController.crouched()
	)
end

local function ejectCase()
	local port = ViewModel.ejectionPort()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if port then
		local carried = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity else Vector3.zero
		Effects.eject(port, carried)
	end
end

-- Looking through a scope that fills the screen.
local function isScoped(): boolean
	return ViewModel.scoped() and adsProgress > SCOPE_AT
end

local function onFired(config: WeaponConfig.Config, now: number)
	Shooting.fire(config, currentSpread(config), isScoped())
	recoil = Recoil.kick(recoil, config.recoil, now, adsProgress, MovementController.crouched())
	CameraController.kick(config.recoil.visualKickDegrees)
	ViewModel.kick(config.recoil.visualKickDegrees)
	CrosshairView.fired()
	shotAt, actionHeard = now, false
	if not PlaceholderModels.action(config.id) then
		ejectCase()
	end
end

local function handleSlotRequest(frame: InputController.Frame)
	local request = frame.slotRequest
	local equipRemote = remotes.equip
	if not request or not equipRemote then
		return
	end
	local target: Slot = if request == "Toggle" then otherSlot(loadout.equipped) else request
	if target == loadout.equipped then
		return
	end
	switchTo(target)
	sequence += 1
	equipRemote:FireServer(target, sequence)
end

local function shoot(
	config: WeaponConfig.Config,
	state: FireControl.State,
	frame: InputController.Frame,
	now: number
): FireControl.State
	local trigger = { pressed = frame.firePressed, held = frame.fireHeld }
	for _ = 1, MAX_SHOTS_PER_FRAME do
		local result
		state, result = FireControl.tryFire(state, config, now, trigger)
		if result ~= "Fired" then
			if result == "Empty" then
				if frame.firePressed and state.reserve == 0 then
					AudioController.handling("Dry", config.class)
				end
				state = requestReload(config, state, now) -- holding or pulling the trigger on empty reloads
			end
			break
		end
		onFired(config, now)
		trigger = { pressed = false, held = frame.fireHeld }
	end
	return state
end

-- 0 → 1 → 0 while a hand-worked action is cycled after a shot.
local function actionCycle(config: WeaponConfig.Config, now: number): number
	if not PlaceholderModels.action(config.id) then
		return 0
	end
	local progress = (now - shotAt - ACTION_DELAY_SECONDS) / ACTION_SECONDS
	return math.sin(math.clamp(progress, 0, 1) * math.pi)
end

-- Plays the handling sounds as the reload or the action reaches them.
local function playHandling(config: WeaponConfig.Config, state: FireControl.State, now: number)
	if not actionHeard and now - shotAt >= ACTION_DELAY_SECONDS then
		actionHeard = true
		if PlaceholderModels.action(config.id) then
			AudioController.handling("Pump", config.class)
			ejectCase() -- worked by hand: the case comes out with the action
		end
	end
	local reload = state.reload
	local progress = if reload then WeaponController.reloadProgress(config, state) else 0
	if not reload or progress < reloadHeard then
		reloadHeard = 0
	end
	if reload then
		for _, sound in ReloadMotion.crossed(reload.kind, reloadHeard, progress) do
			AudioController.handling(sound, config.class)
		end
		reloadHeard = progress
	end
end

function WeaponController.update(frame: InputController.Frame, dt: number)
	handleSlotRequest(frame)
	if not alive then
		return
	end
	local config = equippedConfig()
	local now = os.clock()
	local state = fireStateFor(config)
	-- Hands full of something else count as running: no shooting, no reloading.
	local sprinting = isSprinting(MovementController.stance()) or stowed

	if frame.fireModePressed then
		state = FireControl.cycleMode(state, config)
	end
	if sprinting and state.reload then
		state = FireControl.cancelReload(state) -- sprinting cancels a reload
		if remotes.reload then
			remotes.reload:FireServer("cancel") -- keep the server's magazine in step (review M4)
		end
	end
	if frame.reloadPressed then
		state = requestReload(config, state, now)
	end

	aimWanted = frame.aimHeld and not sprinting
	local adsStep = dt / config.adsSeconds
	adsProgress = math.clamp(adsProgress + (if aimWanted then adsStep else -adsStep), 0, 1)

	-- An empty gun reloads itself once the player stops shooting it.
	if state.magazine == 0 and not state.reload and now >= state.nextShotAt and not sprinting then
		state = requestReload(config, state, now)
	end

	local canShoot = not sprinting
		and Loadout.isReady(loadout, now)
		and now >= unstowedAt + Melee.STOW_SECONDS
		and MovementController.canFire(WeaponController.handling())
	if canShoot then
		state = shoot(config, state, frame, now)
	else
		state = FireControl.update(state, config, now)
	end
	fireStates[config.id] = state
	playHandling(config, state, now)

	recoil = Recoil.recover(recoil, config.recoil, now, dt)
	CameraController.setRecoil(recoil.pitch, recoil.yaw)
	CameraController.setAim(adsProgress, config.adsZoom)
end

local function drawProgress(config: WeaponConfig.Config): number
	local drawn = 1 - math.clamp((loadout.readyAt - os.clock()) / config.drawSeconds, 0, 1)
	return math.min(drawn, (os.clock() - unstowedAt) / Melee.STOW_SECONDS, Reach.raised())
end

function WeaponController.reloadProgress(config: WeaponConfig.Config, state: FireControl.State): number
	local reload = state.reload
	if not reload then
		return 0
	end
	local duration = if reload.kind == "Tactical"
		then config.reloadTacticalSeconds
		elseif reload.kind == "Empty" then config.reloadEmptySeconds
		else config.reloadPerRoundSeconds or 0.5
	return 1 - math.clamp((reload.endsAt - os.clock()) / duration, 0, 1)
end

local function render(dt: number)
	if not alive then
		return
	end
	local config = equippedConfig()
	local stance = MovementController.stance()
	local pose: ViewModel.Pose = if stance == "Sprint"
		then "Sprint"
		elseif stance == "TacticalSprint" then "TacticalSprint"
		else "Ready"
	local state = fireStateFor(config)
	local scoped = isScoped()
	ScopeOverlay.set(scoped)
	local bobPhase, bobAmount, dip = CameraController.bob()
	ViewModel.update(dt, {
		bobPhase = bobPhase,
		bobAmount = bobAmount,
		dip = dip,
		strafe = MovementController.strafe(),
		pose = pose,
		drawProgress = drawProgress(config),
		adsProgress = adsProgress,
		reloadProgress = if state.reload then WeaponController.reloadProgress(config, state) else nil,
		reloadKind = if state.reload then state.reload.kind else nil,
		cycle = actionCycle(config, os.clock()),
		empty = state.magazine == 0,
		hidden = ThirdPerson.active() or scoped or stowed,
	})
end

-- No gun in hand: dead, or taken off the field for a new match. Otherwise it
-- would float over the death camera (KI-011) or the lobby.
local function putAway()
	alive = false
	adsProgress = 0
	CameraController.setAim(0, 1)
	ScopeOverlay.set(false)
	ViewModel.hide()
end

local function onCharacter(character: Model)
	alive = false
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	loadout = Loadout.new(chosenSlots(), fitted, os.clock())
	table.clear(fireStates)
	recoil = Recoil.new()
	adsProgress = 0
	CameraController.resetRecoil()
	showWeapon()
	alive = true
	humanoid.Died:Connect(putAway)
end

function WeaponController.start()
	remotes.equip = Remotes.event("EquipSlot")
	remotes.reload = Remotes.event("Reload")
	Remotes.event("EquipSlot").OnClientEvent:Connect(onEquipReply)
	Remotes.event("AmmoSync").OnClientEvent:Connect(onAmmoSync)
	Remotes.event("Resupply").OnClientEvent:Connect(onResupply)
	Shooting.start()
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(putAway)
	-- The server's attachment attributes can land just after the respawn: a
	-- weapon still untouched since then restarts with the fitted magazine.
	player.AttributeChanged:Connect(function(name: string)
		local id = string.match(name, "^AttActive_([%w_]+)$")
		local state = id and fireStates[id]
		if id and state and not state.reload and state.nextShotAt == -math.huge then
			fireStates[id] = nil -- never fired this life (FireControl.new starts at -huge)
		end
		if id and alive and id == Loadout.equippedId(loadout) then
			showWeapon() -- the newly fitted attachments
		end
	end)
	-- After the camera effects, so the weapon follows the final camera position.
	RunService:BindToRenderStep("OF_ViewModel", Enum.RenderPriority.Camera.Value + 2, render)
end

-- The gun is put away for something in the other hand, or taken up again.
function WeaponController.setStowed(value: boolean)
	if stowed == value then
		return
	end
	stowed = value
	if not value then
		unstowedAt = os.clock()
		if alive then
			AudioController.handling("Draw", equippedConfig().class)
		end
	end
end

function WeaponController.handling(): MovementState.WeaponHandling
	return Loadout.handling(loadout, fitted)
end

function WeaponController.isAiming(): boolean
	return aimWanted
end

function WeaponController.hudState(): Hud.State
	local config = equippedConfig()
	local state = fireStateFor(config)
	return {
		weaponName = config.displayName,
		magazineSize = config.magazineSize,
		magazine = state.magazine,
		reserve = state.reserve,
		mode = state.mode,
		reloading = state.reload ~= nil,
		spreadDegrees = currentSpread(config),
		adsProgress = adsProgress,
	}
end

return WeaponController
