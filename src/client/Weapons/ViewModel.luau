--!strict
-- The first-person arms and weapon, drawn only on this player's screen
-- (GDD, First-person view model). Positions the model in front of the camera
-- each frame: sway that lags camera turns, sprint poses, aiming down sights,
-- recoil kick and the draw after a switch. The magazine, bolt, pump and
-- support hand move on their own: out and back in a reload (ReloadMotion),
-- back with every shot. All motion uses frame-rate-independent springs or
-- eased progress values.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GunDetail = require(script.Parent.GunDetail)
local GunModel = require(script.Parent.GunModel)
local PlaceholderModels = require(script.Parent.PlaceholderModels)
local ReloadMotion = require(ReplicatedStorage.Shared.Weapons.ReloadMotion)
local Spring = require(ReplicatedStorage.Shared.Math.Spring)

local ViewModel = {}

export type Pose = "Ready" | "Sprint" | "TacticalSprint"

export type Frame = {
	pose: Pose,
	drawProgress: number, -- 0 → 1 over the draw time after a switch
	adsProgress: number, -- 0 hip → 1 fully aimed
	reloadProgress: number?, -- 0 → 1 while reloading, nil otherwise
	reloadKind: ReloadMotion.Kind?,
	cycle: number, -- 0 → 1 → 0 while the pump, bolt or lever is worked after a shot
	empty: boolean, -- nothing in the magazine: the bolt stays back
	bobPhase: number, -- the camera's step (CameraController.bob)
	bobAmount: number, -- 0 standing → 1 walking → 1.6 sprinting
	dip: number, -- studs a landing has pushed the camera down
	strafe: number, -- -1 left → 1 right
	hidden: boolean, -- third person: the gun in the soldier's hands shows instead
}

-- Placeholder tuning values.
local SWAY_SPRING = { frequency = 5, damping = 0.6 }
local POSE_SPRING = { frequency = 4, damping = 0.9 }
local KICK_SPRING = { frequency = 9, damping = 0.55 }
local SWAY_PER_RADIAN_PER_SECOND = 0.03
local MAX_SWAY_RADIANS = 0.12
local ADS_SWAY_SCALE = 0.25
local STRAFE_SPRING = { frequency = 3, damping = 0.9 }
local BOB_SIDE, BOB_DOWN, BOB_SWAY = 0.03, 0.026, 0.02 -- studs, studs, radians at a walk
local RUN_SIDE, RUN_DOWN, RUN_ROLL = 0.05, 0.035, 0.07 -- added while sprinting
local STRAFE_ROLL, STRAFE_SHIFT = 0.055, 0.02
local LAND_PUSH, LAND_PITCH = 0.55, 0.3 -- of the camera's own dip
local ADS_BOB_SCALE = 0.12 -- aiming steadies the gun
local BREATH_STUDS, BREATH_SPEED = 0.006, 1.5
local DRAW_DROP_STUDS = 0.9
local KICK_BACK_STUDS = 0.12 -- per degree of visual kick
local KICK_ROLL = 0.35 -- share of the kick that rolls the gun, a different way each shot
local AIM_ARC = CFrame.new(-0.02, -0.05, 0.05) * CFrame.Angles(0.03, 0, -0.13) -- halfway into aiming
local CLOSED_ACTION: { [string]: boolean } = { Mag44 = true, Twinbore10 = true } -- keep their cases
local BOLT_TRAVEL_STUDS = 0.13
local BOLT_SECONDS = 0.07 -- how long a shot throws the bolt back
local PUMP_TRAVEL_STUDS = 0.3
local MAGAZINE_DROP = CFrame.new(-0.12, -0.95, 0.2) * CFrame.Angles(0.5, 0, 0.2)
local TOP_MAGAZINE_LIFT = CFrame.new(-0.35, 0.45, 0.35) * CFrame.Angles(0, 0, 0.6)
local LOADING_PORT = Vector3.new(0, -0.2, -0.05) -- where shells go in, on guns without a magazine

type Entry = {
	id: string,
	model: Model,
	spec: PlaceholderModels.ModelSpec,
	built: { GunModel.Built },
	parts: { BasePart },
	frames: { CFrame }, -- reused every frame
	charm: { { part: BasePart, rest: CFrame } },
	reach: Vector3, -- from the support hand to the magazine
	hold: Vector3, -- where the hand grips the magazine
	topLoaded: boolean,
	action: string?,
	scoped: boolean,
	port: Vector3?, -- where empty cases come out
}

export type SkinColors = GunModel.SkinColors

local entries: { [string]: Entry } = {}
local skins: { [string]: SkinColors } = {}
-- The equipped gun charm (M6): a shape and a colour, or nil for none.
export type CharmLook = { shape: string, color: { number } }
local charm: CharmLook? = nil
local CHARM_ANCHOR = Vector3.new(-0.16, -0.06, -0.15) -- left of the receiver
local current: Entry? = nil
local swayYaw = Spring.rest(0)
local swayPitch = Spring.rest(0)
local sprintPose = Spring.rest(0)
local tacticalPose = Spring.rest(0)
local kick = Spring.rest(0)
local kickRoll = 0
local strafe = Spring.rest(0)
local lastYaw: number? = nil
local lastPitch: number? = nil
local lastPivot = CFrame.new()
local lastShotAt = -math.huge

local function build(id: string, fitted: GunDetail.Fitted): Entry
	local spec = GunDetail.refit(PlaceholderModels.get(id), fitted)
	local model = Instance.new("Model")
	model.Name = `ViewModel_{id}`
	local built = GunModel.build(id, fitted, true)
	local parts: { BasePart } = {}
	for _, item in built do
		item.part.Anchored = true
		item.part.Parent = model
		table.insert(parts, item.part)
	end
	local ejection: Vector3? = nil
	if not CLOSED_ACTION[id] then
		for _, item in built do
			if item.part.Name == "BoltFace" or item.part.Name == "Chamber" then
				ejection = item.rest.Position
			end
		end
	end
	local port, topLoaded = LOADING_PORT, false
	for _, item in spec.parts do
		if string.find(item.name, "Magazine") then
			topLoaded = item.name == "TopMagazine"
			port = item.offset - Vector3.new(0, if topLoaded then -0.1 else item.size.Y / 2, 0)
		end
	end
	return {
		id = id,
		model = model,
		spec = spec,
		built = built,
		parts = parts,
		frames = table.create(#parts, CFrame.identity),
		charm = {},
		reach = port - GunModel.handOffset(spec, "LeftHand"),
		hold = port,
		topLoaded = topLoaded,
		action = GunDetail.action(id),
		scoped = GunDetail.isScoped(spec, fitted),
		port = ejection,
	}
end

-- Hangs the equipped charm off a built model (or takes it off).
local function hangCharm(entry: Entry)
	local old = entry.model:FindFirstChild("Charm")
	if old then
		old:Destroy()
	end
	table.clear(entry.charm)
	local look = charm
	if not look then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = "Charm"
	local function piece(name: string, size: Vector3, offset: CFrame, shape: Enum.PartType?)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = CFrame.new(CHARM_ANCHOR) * offset
		part.Color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
		part.Material = Enum.Material.Metal
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = holder
		table.insert(entry.charm, { part = part, rest = part.CFrame })
		return part
	end
	local cord = piece("Cord", Vector3.new(0.015, 0.1, 0.015), CFrame.new(0, -0.05, 0))
	cord.Color = Color3.fromRGB(40, 40, 40)
	local below = CFrame.new(0, -0.15, 0)
	local shape = look.shape
	if shape == "Tag" then
		piece("Body", Vector3.new(0.1, 0.14, 0.015), below)
	elseif shape == "Cube" then
		piece("Body", Vector3.new(0.08, 0.08, 0.08), below * CFrame.Angles(0.3, 0.5, 0))
	elseif shape == "Coin" then
		piece("Body", Vector3.new(0.02, 0.12, 0.12), below, Enum.PartType.Cylinder)
	elseif shape == "Ball" then
		piece("Body", Vector3.new(0.09, 0.09, 0.09), below, Enum.PartType.Ball)
	elseif shape == "Gem" then
		local gem =
			piece("Body", Vector3.new(0.07, 0.07, 0.07), below * CFrame.Angles(math.rad(45), 0, math.rad(45)))
		gem.Material = Enum.Material.Glass
		gem.Transparency = 0.15
	else -- Ring
		piece("Body", Vector3.new(0.02, 0.13, 0.13), below, Enum.PartType.Cylinder)
		local hole = piece("Hole", Vector3.new(0.025, 0.07, 0.07), below, Enum.PartType.Cylinder)
		hole.Color = Color3.fromRGB(20, 20, 20)
	end
	holder.Parent = entry.model -- built around the gun's origin; update() moves it
end

-- The charm on every gun (M6: one charm for the whole loadout); nil for none.
function ViewModel.setCharm(look: CharmLook?)
	charm = look
	for _, entry in entries do
		hangCharm(entry)
	end
end

-- The skin on each weapon (by weapon id); weapons not listed are plain.
function ViewModel.setSkins(byWeapon: { [string]: SkinColors })
	skins = byWeapon
	for _, entry in entries do
		GunModel.paint(entry.built, skins[entry.id])
	end
end

-- Shortest signed difference between two angles.
local function angleDelta(a: number, b: number): number
	return (a - b + math.pi) % (2 * math.pi) - math.pi
end

local function clampSway(rate: number): number
	return math.clamp(-rate * SWAY_PER_RADIAN_PER_SECOND, -MAX_SWAY_RADIANS, MAX_SWAY_RADIANS)
end

-- `attachments` is the text of the gun's AttActive_ attribute (nil: none fitted).
function ViewModel.show(id: string, attachments: string?)
	if current then
		current.model.Parent = nil
	end
	local key = `{id}:{attachments or ""}`
	local entry = entries[key]
	if not entry then
		for oldKey, old in entries do
			if old.id == id then -- the same gun with other attachments
				old.model:Destroy()
				entries[oldKey] = nil
			end
		end
		entry = build(id, GunModel.fitted(attachments))
		GunModel.paint(entry.built, skins[id])
		hangCharm(entry)
		entries[key] = entry
	end
	current = entry
	-- Parented in update(), so a missing camera at this moment is not fatal.
end

function ViewModel.hide()
	if current then
		current.model.Parent = nil
	end
	current = nil
end

-- A shot's visual kick, in degrees (camera recoil is separate).
function ViewModel.kick(degrees: number)
	kick = Spring.impulse(kick, degrees * 12)
	kickRoll = (math.random() * 2 - 1) * KICK_ROLL
	lastShotAt = os.clock()
end

-- Whether aiming the gun on screen looks through a magnifying scope.
function ViewModel.scoped(): boolean
	return current ~= nil and current.scoped
end

-- Where the gun on screen throws its empty cases, facing along the barrel; nil
-- for guns that keep them, and while the gun is not drawn.
function ViewModel.ejectionPort(): CFrame?
	local entry = current
	if not entry or not entry.port or not entry.model.Parent then
		return nil
	end
	return lastPivot * CFrame.new(entry.port)
end

-- World position of the barrel tip, for muzzle flash and tracers.
function ViewModel.muzzlePosition(): Vector3?
	local entry = current
	if not entry then
		return nil
	end
	return lastPivot * entry.spec.muzzle
end

local function updateSway(cameraCFrame: CFrame, dt: number)
	local pitch, yaw = cameraCFrame:ToEulerAnglesYXZ()
	local yawRate = if lastYaw then angleDelta(yaw, lastYaw) / dt else 0
	local pitchRate = if lastPitch then (pitch - lastPitch) / dt else 0
	lastYaw, lastPitch = yaw, pitch
	swayYaw = Spring.step(swayYaw, clampSway(yawRate), SWAY_SPRING, dt)
	swayPitch = Spring.step(swayPitch, clampSway(pitchRate), SWAY_SPRING, dt)
end

-- The gun swinging to the soldier's steps: a figure of eight at a walk, wider
-- with a roll in a sprint, leaning into a sidestep, dropping on a landing.
local function stepOffset(frame: Frame, ads: number, sprint: number, dt: number): CFrame
	strafe = Spring.step(strafe, frame.strafe, STRAFE_SPRING, dt)
	local scale = 1 + (ADS_BOB_SCALE - 1) * ads
	local amount = frame.bobAmount * scale
	local side, down = math.sin(frame.bobPhase), math.abs(math.sin(frame.bobPhase))
	local breath = math.sin(os.clock() * BREATH_SPEED)
		* BREATH_STUDS
		* (1 - math.min(frame.bobAmount, 1))
		* scale
	local x = side * (BOB_SIDE + RUN_SIDE * sprint) * amount + strafe.position * STRAFE_SHIFT * scale
	local y = -down * (BOB_DOWN + RUN_DOWN * sprint) * amount + breath + frame.dip * LAND_PUSH * scale
	return CFrame.new(x, y, 0)
		* CFrame.Angles(
			-frame.dip * LAND_PITCH * scale,
			-side * BOB_SWAY * amount,
			-side * RUN_ROLL * sprint * amount - strafe.position * STRAFE_ROLL * scale
		)
end

local function easeOutCubic(remaining: number): number
	return remaining * remaining * remaining
end

-- Where each moving group sits, relative to the gun.
local function groupOffsets(entry: Entry, frame: Frame, pose: ReloadMotion.Pose): { [string]: CFrame }
	local drop = if entry.topLoaded then TOP_MAGAZINE_LIFT else MAGAZINE_DROP
	local magazine = CFrame.new():Lerp(drop, pose.magazine)
	local thrown = 1 - math.clamp((os.clock() - lastShotAt) / BOLT_SECONDS, 0, 1)
	local held = if frame.empty and not entry.action then 1 else 0
	local worked = if entry.action == "Bolt" then frame.cycle * 2 else 0
	local bolt = CFrame.new(0, 0, BOLT_TRAVEL_STUDS * (math.max(thrown, pose.bolt, held) + worked))
	local pump = CFrame.new(0, 0, if entry.action == "Pump" then PUMP_TRAVEL_STUDS * frame.cycle else 0)
	-- The support hand rides the pump, or goes to the magazine and moves with it.
	local hand = CFrame.new(ReloadMotion.handShift(entry.reach, entry.hold, magazine, pose))
	return { Magazine = magazine, Bolt = bolt, Pump = pump, Support = pump * hand }
end

local function place(entry: Entry, pivot: CFrame, offsets: { [string]: CFrame })
	local bases = { Gun = pivot }
	for group, offset in offsets do
		bases[group] = pivot * offset
	end
	for index, item in entry.built do
		entry.frames[index] = bases[item.group] * item.rest
	end
	Workspace:BulkMoveTo(entry.parts, entry.frames, Enum.BulkMoveMode.FireCFrameChanged)
	for _, item in entry.charm do
		item.part.CFrame = pivot * item.rest
	end
end

function ViewModel.update(dt: number, frame: Frame)
	local camera = Workspace.CurrentCamera
	local entry = current
	if not camera or not entry or dt <= 0 then
		return
	end
	local parent: Instance? = if frame.hidden then nil else camera
	if entry.model.Parent ~= parent then
		entry.model.Parent = parent
	end
	local cameraCFrame = camera.CFrame
	updateSway(cameraCFrame, dt)
	sprintPose = Spring.step(sprintPose, if frame.pose == "Sprint" then 1 else 0, POSE_SPRING, dt)
	tacticalPose = Spring.step(tacticalPose, if frame.pose == "TacticalSprint" then 1 else 0, POSE_SPRING, dt)
	kick = Spring.step(kick, 0, KICK_SPRING, dt)

	local ads = math.clamp(frame.adsProgress, 0, 1)
	local hold = entry.spec.hold:Lerp(entry.spec.adsHold, ads)
	local s, t = sprintPose.position, tacticalPose.position
	-- Sprint: weapon tilts down and across. Tactical sprint: raised to the shoulder.
	local poseOffset = CFrame.new(0.15 * s - 0.2 * t, -0.2 * s + 0.15 * t, 0.1 * s)
		* CFrame.Angles(-0.45 * s + 0.6 * t, 0.55 * s, 0.25 * s + 0.8 * t)
	local eased = easeOutCubic(1 - math.clamp(frame.drawProgress, 0, 1))
	local drawOffset = CFrame.new(0, -DRAW_DROP_STUDS * eased, 0.2 * eased)
		* CFrame.Angles(-0.9 * eased, 0, 0)
	local swayScale = 1 + (ADS_SWAY_SCALE - 1) * ads
	local swayOffset = CFrame.Angles(
		swayPitch.position * swayScale,
		swayYaw.position * swayScale,
		swayYaw.position * 0.5 * swayScale
	)
	local kickAmount = kick.position
	local kickOffset = CFrame.new(0, 0, KICK_BACK_STUDS * kickAmount)
		* CFrame.Angles(math.rad(kickAmount), 0, math.rad(kickAmount * kickRoll * (1 - ads)))
	-- Raising the gun swings it up through a slight cant rather than sliding it.
	local aimArc = CFrame.new():Lerp(AIM_ARC, 4 * ads * (1 - ads))
	local reloadOffset = CFrame.new()
	local reload = frame.reloadProgress
	local pose: ReloadMotion.Pose = ReloadMotion.pose("Tactical", 0)
	if reload then
		pose = ReloadMotion.pose(frame.reloadKind or "Tactical", math.clamp(reload, 0, 1))
		local tilt = pose.tilt -- raised and turned, so the magazine well faces the player
		reloadOffset = CFrame.new(-0.08 * tilt, 0.1 * tilt, 0.1 * tilt)
			* CFrame.Angles(0.28 * tilt, 0.18 * tilt, -0.42 * tilt)
	end
	if entry.action then -- working the pump, bolt or lever dips the gun a little
		reloadOffset *= CFrame.new(0, -0.05 * frame.cycle, 0) * CFrame.Angles(
			0.1 * frame.cycle,
			0,
			-0.08 * frame.cycle
		)
	end

	local stepped = stepOffset(frame, ads, math.clamp(s + t, 0, 1), dt)
	lastPivot = cameraCFrame
		* stepped
		* hold
		* aimArc
		* swayOffset
		* poseOffset
		* drawOffset
		* kickOffset
		* reloadOffset
	if parent then
		place(entry, lastPivot, groupOffsets(entry, frame, pose))
	end
end

return ViewModel
