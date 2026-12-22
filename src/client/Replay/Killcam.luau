--!strict
-- The death replay (Settings > Display > Death replay): when someone kills this
-- player, the last seconds play again from over the killer's shoulder. The
-- replay is made from this client's own recording (ReplayLog), so it shows the
-- fight as this player's game saw it. Space (A on a gamepad, a tap on a phone)
-- skips it. The lobby opens when it ends. Any menu, map change or match end
-- stops it at once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local ReplayBuffer = require(ReplicatedStorage.Shared.Replay.ReplayBuffer)

local Client = script.Parent.Parent
local AudioController = require(Client.Audio.AudioController)
local CameraClearance = require(Client.Camera.CameraClearance)
local Effects = require(Client.Weapons.Effects)
local Outlines = require(Client.Effects.Outlines)
local ReplayActor = require(script.Parent.ReplayActor)
local ReplayLog = require(script.Parent.ReplayLog)
local SettingsClient = require(Client.Settings.SettingsClient)
local UiKit = require(Client.UI.UiKit)
local WorldGuns = require(Client.Weapons.WorldGuns)

local Killcam = {}

local STEP_NAME = "OF_Killcam"
local PAUSE_SECONDS = 0.5 -- after dying, before the replay cuts in
local BEFORE_SECONDS = 2.8 -- of the fight shown up to the death
local AFTER_SECONDS = 0.4 -- and after it (respawn comes 5 s after death)
local SHORTEST_SECONDS = 0.6 -- a killer seen for less than this makes no replay
local WAIT_FOR_KILLER_SECONDS = 0.5
local CAMERA_OFFSET = Vector3.new(2.6, 1.6, 7.5) -- right, up, back from the killer's head
local CAMERA_SPEED = 9
local TOO_CLOSE_STUDS = 4.5 -- nearer than this the killer would fill the screen
local FOV_NEAR, FOV_FAR = 70, 32 -- zooms in on long-range kills
local FOV_FROM_STUDS, FOV_PER_STUD = 40, 0.3
local NEAREST_FOCUS_STUDS = 12 -- how far ahead of the killer the camera aims at least
local TRACER_SECONDS = 0.07
local MAX_TRACER_STUDS = 600
local NEAR_VICTIM_STUDS = 3 -- a shot passing this close is drawn ending on them
local HEAD_INDEX = 4 -- in ReplayLog.PARTS
local TORSO_INDEX = 3

type Replay = {
	killer: Model,
	victim: Model,
	killerActor: ReplayActor.Actor,
	victimActor: ReplayActor.Actor,
	poses: ReplayBuffer.Buffer<ReplayLog.Pose>,
	shots: { ReplayLog.Shot },
	nextShot: number,
	time: number,
	endsAt: number,
	look: Vector3?,
	hidden: { [Instance]: number },
	names: { [Humanoid]: Enum.HumanoidDisplayDistanceType },
}

local player = Players.LocalPlayer
local gui: ScreenGui
local barsGui: ScreenGui -- under the match HUD, so the respawn countdown shows on it
local current: Replay? = nil
local life = 0 -- counts deaths and spawns, so a late timer cannot act on a new life
local watching = false -- from a death until its replay is over (or there is none)
local living: Model? = nil -- our soldier, until this client has noticed them die
local onOver: (() -> ())? = nil
local killer: Model? = nil -- who the server says killed us, for this death

local function hide(replay: Replay)
	for model in WorldGuns.all() do
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") or descendant:IsA("Decal") then
				if replay.hidden[descendant] == nil then
					replay.hidden[descendant] = descendant.LocalTransparencyModifier
				end
				descendant.LocalTransparencyModifier = 1
			end
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid and replay.names[humanoid] == nil then
			replay.names[humanoid] = humanoid.DisplayDistanceType
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
end

local function unhide(replay: Replay)
	for instance, modifier in replay.hidden do
		(instance :: BasePart).LocalTransparencyModifier = modifier
	end
	for humanoid, display in replay.names do
		humanoid.DisplayDistanceType = display
	end
end

-- The death has been shown: the lobby may open.
local function over()
	if watching then
		watching = false
		if onOver then
			onOver()
		end
	end
end

local function finish()
	local replay = current
	if not replay then
		return
	end
	current = nil
	RunService:UnbindFromRenderStep(STEP_NAME)
	ReplayActor.destroy(replay.killerActor)
	ReplayActor.destroy(replay.victimActor)
	unhide(replay)
	ReplayLog.setPlaying(false)
	Outlines.setPaused(false)
	gui.Enabled, barsGui.Enabled = false, false
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
	over()
end

local function interrupted(): boolean
	if UiKit.menuOpen() or player:GetAttribute("InMenu") == true then
		return true
	end
	local match = ReplicatedStorage:FindFirstChild("Match")
	if not match then
		return false
	end
	local phase = match:GetAttribute("Phase")
	return phase == "Results" or phase == "Vote" or match:GetAttribute("LoadingMap") ~= nil
end

local function mapOnly(): RaycastParams
	local params = RaycastParams.new()
	local ignore: { Instance } = { Effects.folder() }
	for model in WorldGuns.all() do
		table.insert(ignore, model)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	return params
end

-- Draws one recorded shot as a short streak, ending on the victim if it went there.
local function drawShot(replay: Replay, shot: ReplayLog.Shot, gun: CFrame?, victimAt: Vector3)
	local config = Registry.get(shot.weaponId)
	if not config then
		return
	end
	local from = if gun then gun.Position + gun.LookVector * 1.5 else shot.origin
	local toVictim = victimAt - shot.origin
	local along = toVictim:Dot(shot.direction)
	local hit = Workspace:Raycast(shot.origin, shot.direction * MAX_TRACER_STUDS, mapOnly())
	local reach = if hit then hit.Distance else MAX_TRACER_STUDS
	local nearest = shot.origin + shot.direction * along
	if shot.shooter == replay.killer and along > 0 and (victimAt - nearest).Magnitude < NEAR_VICTIM_STUDS then
		reach = along
	end
	Effects.muzzleFlash(from, shot.direction, if shot.suppressed then "Suppressed" else "Normal")
	AudioController.shot({ id = config.id, class = config.class, suppressed = shot.suppressed }, from)
	local tracer = Effects.newTracer()
	if tracer then
		Effects.placeTracer(tracer, from, shot.origin + shot.direction * reach)
		task.delay(TRACER_SECONDS, Effects.freeTracer, tracer)
	end
end

-- Until the killer can see the victim, the camera looks where the killer looks;
-- aimed at a victim behind a building it would show nothing but the wall.
local function wantedLook(torso: CFrame, head: Vector3, toVictim: Vector3): (Vector3, boolean)
	local seen = toVictim.Magnitude > 1 and Workspace:Raycast(head, toVictim, mapOnly()) == nil
	return if seen then toVictim.Unit else torso.LookVector, seen
end

local function placeCamera(replay: Replay, torso: CFrame, head: Vector3, victimAt: Vector3, dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local toVictim = victimAt - head
	local wanted, seen = wantedLook(torso, head, toVictim)
	local focus = if seen then toVictim.Magnitude else 0
	local previous = replay.look
	local look = if previous then previous:Lerp(wanted, 1 - math.exp(-CAMERA_SPEED * dt)) else wanted
	look = if look.Magnitude > 0.01 then look.Unit else wanted
	replay.look = look
	local aim = CFrame.lookAlong(head, look)
	local offset = aim:VectorToWorldSpace(CAMERA_OFFSET)
	local share = CameraClearance.share(head, offset)
	ReplayActor.showBody(replay.killerActor, offset.Magnitude * share > TOO_CLOSE_STUDS)
	camera.CameraType = Enum.CameraType.Scriptable
	local fieldOfView = math.clamp(FOV_NEAR - (focus - FOV_FROM_STUDS) * FOV_PER_STUD, FOV_FAR, FOV_NEAR)
	camera.FieldOfView += (fieldOfView - camera.FieldOfView) * (1 - math.exp(-CAMERA_SPEED * dt))
	camera.CFrame = CFrame.lookAt(head + offset * share, head + look * math.max(focus, NEAREST_FOCUS_STUDS))
end

local function step(dt: number)
	local replay = current
	if not replay then
		return
	end
	if interrupted() then
		finish()
		return
	end
	replay.time += dt
	if replay.time >= replay.endsAt then
		finish()
		return
	end
	hide(replay)
	local kBefore, kAfter, kAlpha = ReplayBuffer.at(replay.poses, replay.killer, replay.time)
	local vBefore, vAfter, vAlpha = ReplayBuffer.at(replay.poses, replay.victim, replay.time)
	if not kBefore or not kAfter or not vBefore or not vAfter then
		finish()
		return
	end
	ReplayActor.pose(replay.killerActor, kBefore, kAfter, kAlpha)
	ReplayActor.pose(replay.victimActor, vBefore, vAfter, vAlpha)
	local head = kBefore[HEAD_INDEX].Position:Lerp(kAfter[HEAD_INDEX].Position, kAlpha)
	local victimAt = vBefore[TORSO_INDEX].Position:Lerp(vAfter[TORSO_INDEX].Position, vAlpha)
	while replay.shots[replay.nextShot] and replay.shots[replay.nextShot].at <= replay.time do
		local shot = replay.shots[replay.nextShot]
		local gun = if shot.shooter == replay.killer
			then kAfter[ReplayLog.GUN]
			elseif shot.shooter == replay.victim then vAfter[ReplayLog.GUN]
			else nil
		drawShot(replay, shot, gun, victimAt)
		replay.nextShot += 1
	end
	local torso = kBefore[TORSO_INDEX]:Lerp(kAfter[TORSO_INDEX], kAlpha)
	placeCamera(replay, torso, head, victimAt, dt)
end

-- Starts the replay; false when there is nothing worth showing.
local function play(killerModel: Model, victim: Model, diedAt: number): boolean
	local poses, shots = ReplayLog.copy()
	local seen = ReplayBuffer.firstSeen(poses, killerModel)
	if not seen or diedAt - seen < SHORTEST_SECONDS or not ReplayBuffer.firstSeen(poses, victim) then
		return false
	end
	local folder = Effects.folder()
	local killerActor = ReplayActor.new(killerModel, folder)
	local victimActor = ReplayActor.new(victim, folder)
	if not killerActor or not victimActor then
		for _, actor in { killerActor, victimActor } do
			ReplayActor.destroy(actor)
		end
		return false
	end
	local from = math.max(diedAt - BEFORE_SECONDS, seen)
	local nextShot = 1
	while shots[nextShot] and shots[nextShot].at < from do
		nextShot += 1
	end
	current = {
		killer = killerModel,
		victim = victim,
		killerActor = killerActor,
		victimActor = victimActor,
		poses = poses,
		shots = shots,
		nextShot = nextShot,
		time = from,
		endsAt = diedAt + AFTER_SECONDS,
		look = nil,
		hidden = {},
		names = {},
	}
	ReplayLog.setPlaying(true)
	Outlines.setPaused(true)
	gui.Enabled, barsGui.Enabled = true, true
	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 4, step)
	return true
end

-- The replay of this death, if there is one to show. False when there is not.
local function replayDeath(victim: Model, mine: number, diedAt: number): boolean
	if not SettingsClient.get().killcam then
		task.wait(PAUSE_SECONDS)
		return false
	end
	-- The server names the killer in a message that may land just after the death.
	while not killer and os.clock() - diedAt < WAIT_FOR_KILLER_SECONDS do
		task.wait()
	end
	local by = killer
	task.wait(math.max(0, PAUSE_SECONDS - (os.clock() - diedAt)))
	if life ~= mine or interrupted() then
		return false
	end
	-- A fall or a reset has no killer, so there is nothing to show.
	return by ~= nil and by ~= victim and play(by, victim, diedAt)
end

local function onDied(victim: Model)
	life += 1
	local mine = life
	living = nil
	watching = true
	if not replayDeath(victim, mine, os.clock()) and life == mine then
		over()
	end
end

local function watch(character: Model)
	life += 1
	killer = nil
	watching = false
	living = character
	finish()
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			onDied(character)
		end)
	end
end

-- A soldier taken off the field without dying (a new match) has no replay.
local function onRemoving(character: Model)
	if living == character then
		living = nil
		if onOver then
			onOver()
		end
	end
end

local function skip()
	if current then
		finish()
	end
end

local function buildScreen()
	gui = UiKit.screen("Killcam", 25)
	gui.Enabled = false
	barsGui = UiKit.screen("KillcamBars", 4)
	barsGui.Enabled = false
	barsGui.ScreenInsets = Enum.ScreenInsets.None -- past a phone's notch too
	for index, edge in { 0, 1 } do
		local bar = Instance.new("Frame")
		bar.Name = `Bar{index}`
		bar.AnchorPoint = Vector2.new(0, edge)
		bar.Position = UDim2.fromScale(0, edge)
		bar.Size = UDim2.fromScale(1, 0.1)
		bar.BackgroundColor3 = Color3.new()
		bar.BorderSizePixel = 0
		bar.Parent = barsGui
	end
	local title = UiKit.text(gui, "Title", UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0.1, 78), 28)
	title.Font = UiKit.FONT_BOLD
	title.Text = "KILLCAM"
	UiKit.accented(title, "TextColor3")
	local hint = UiKit.text(gui, "Hint", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 1, -100), 16)
	hint.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		then "Tap to skip"
		else "Space  skip"
end

-- True from a death until its replay has ended. The server's word that we are
-- waiting to deploy can arrive just before this client sees our soldier die, so
-- one not yet known to be dead counts too: otherwise the lobby would open first
-- and stop the replay.
function Killcam.watching(): boolean
	return watching or living ~= nil
end

-- Called when a death has been shown (or skipped, or had nothing to show).
function Killcam.onOver(listener: () -> ())
	onOver = listener
end

function Killcam.start()
	buildScreen()
	Remotes.event("Killcam").OnClientEvent:Connect(function(model: unknown)
		killer = if typeof(model) == "Instance" and model:IsA("Model") then model else nil
	end)
	UserInputService.InputBegan:Connect(function(input)
		if
			input.KeyCode == Enum.KeyCode.Space
			or input.KeyCode == Enum.KeyCode.ButtonA
			or input.UserInputType == Enum.UserInputType.Touch
		then
			skip()
		end
	end)
	if player.Character then
		task.spawn(watch, player.Character)
	end
	player.CharacterAdded:Connect(watch)
	player.CharacterRemoving:Connect(onRemoving)
end

return Killcam
