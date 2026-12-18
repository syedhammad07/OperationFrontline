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
local CameraController = require(script.Parent.Parent.Camera.CameraController)
local DefaultLoadout = require(ReplicatedStorage.Shared.Weapons.DefaultLoadout)
local FireControl = require(ReplicatedStorage.Shared.Combat.FireControl)
local Hud = require(script.Parent.Parent.UI.Hud)
local InputController = require(script.Parent.Parent.Input.InputController)
local Loadout = require(ReplicatedStorage.Shared.Weapons.Loadout)
local MovementController = require(script.Parent.Parent.Movement.MovementController)
local MovementState = require(ReplicatedStorage.Shared.Movement.MovementState)
local Recoil = require(ReplicatedStorage.Shared.Combat.Recoil)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Shooting = require(script.Parent.Shooting)
local Spread = require(ReplicatedStorage.Shared.Combat.Spread)
local ViewModel = require(script.Parent.ViewModel)
local WeaponConfig = require(ReplicatedStorage.Shared.Weapons.WeaponConfig)

local WeaponController = {}

type Slot = "Primary" | "Secondary"

local WALK_SPEED = 16 -- spread grows with speed relative to walking
local MAX_SHOTS_PER_FRAME = 3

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
local sequence = 0
local remotes: { equip: RemoteEvent?, reload: RemoteEvent? } = {}

local function equippedConfig(): WeaponConfig.Config
	return fitted(Loadout.equippedId(loadout)) :: WeaponConfig.Config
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
	ViewModel.show(Loadout.equippedId(loadout))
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

local function onFired(config: WeaponConfig.Config, now: number)
	Shooting.fire(config, currentSpread(config))
	recoil = Recoil.kick(recoil, config.recoil, now, adsProgress, MovementController.crouched())
	CameraController.kick(config.recoil.visualKickDegrees)
	ViewModel.kick(config.recoil.visualKickDegrees)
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
			if result == "Empty" and frame.firePressed then
				state = requestReload(config, state, now) -- pulling the trigger on empty reloads
			end
			break
		end
		onFired(config, now)
		trigger = { pressed = false, held = frame.fireHeld }
	end
	return state
end

function WeaponController.update(frame: InputController.Frame, dt: number)
	handleSlotRequest(frame)
	if not alive then
		return
	end
	local config = equippedConfig()
	local now = os.clock()
	local state = fireStateFor(config)
	local sprinting = isSprinting(MovementController.stance())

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

	local canShoot = not sprinting
		and Loadout.isReady(loadout, now)
		and MovementController.canFire(WeaponController.handling())
	if canShoot then
		state = shoot(config, state, frame, now)
	else
		state = FireControl.update(state, config, now)
	end
	fireStates[config.id] = state

	recoil = Recoil.recover(recoil, config.recoil, now, dt)
	CameraController.setRecoil(recoil.pitch, recoil.yaw)
	CameraController.setAim(adsProgress, config.adsZoom)
end

local function drawProgress(config: WeaponConfig.Config): number
	return 1 - math.clamp((loadout.readyAt - os.clock()) / config.drawSeconds, 0, 1)
end

local function reloadProgress(config: WeaponConfig.Config, state: FireControl.State): number?
	local reload = state.reload
	if not reload then
		return nil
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
	ViewModel.update(dt, {
		pose = pose,
		drawProgress = drawProgress(config),
		adsProgress = adsProgress,
		reloadProgress = reloadProgress(config, fireStateFor(config)),
	})
end

local function onCharacter(character: Model)
	alive = false
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	loadout = Loadout.new(chosenSlots(), fitted, os.clock())
	table.clear(fireStates)
	recoil = Recoil.new()
	adsProgress = 0
	CameraController.resetRecoil()
	ViewModel.show(Loadout.equippedId(loadout))
	alive = true
	humanoid.Died:Connect(function()
		alive = false
		adsProgress = 0
		CameraController.setAim(0, 1)
		ViewModel.hide() -- no floating weapon on the death camera (KI-011)
	end)
end

function WeaponController.start()
	remotes.equip = Remotes.event("EquipSlot")
	remotes.reload = Remotes.event("Reload")
	Remotes.event("EquipSlot").OnClientEvent:Connect(onEquipReply)
	Remotes.event("AmmoSync").OnClientEvent:Connect(onAmmoSync)
	Shooting.start()
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
	-- The server's attachment attributes can land just after the respawn: a
	-- weapon still untouched since then restarts with the fitted magazine.
	player.AttributeChanged:Connect(function(name: string)
		local id = string.match(name, "^AttActive_([%w_]+)$")
		local state = id and fireStates[id]
		if id and state and not state.reload and state.nextShotAt == -math.huge then
			fireStates[id] = nil -- never fired this life (FireControl.new starts at -huge)
		end
	end)
	-- After the camera effects, so the weapon follows the final camera position.
	RunService:BindToRenderStep("OF_ViewModel", Enum.RenderPriority.Camera.Value + 2, render)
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
		magazine = state.magazine,
		reserve = state.reserve,
		mode = state.mode,
		reloading = state.reload ~= nil,
		spreadDegrees = currentSpread(config),
		adsProgress = adsProgress,
	}
end

return WeaponController
