--!strict
-- The first-person arms and weapon, drawn only on this player's screen
-- (GDD, First-person view model). Positions the model in front of the camera
-- each frame: sway that lags camera turns, sprint poses, aiming down sights,
-- recoil kick, a placeholder reload motion and the draw after a switch. All
-- motion uses frame-rate-independent springs or eased progress values.
-- Keyed animation clips replace the placeholder motions later (M4/M7).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PlaceholderModels = require(script.Parent.PlaceholderModels)
local Spring = require(ReplicatedStorage.Shared.Math.Spring)

local ViewModel = {}

export type Pose = "Ready" | "Sprint" | "TacticalSprint"

export type Frame = {
	pose: Pose,
	drawProgress: number, -- 0 → 1 over the draw time after a switch
	adsProgress: number, -- 0 hip → 1 fully aimed
	reloadProgress: number?, -- 0 → 1 while reloading, nil otherwise
}

-- Placeholder tuning values.
local SWAY_SPRING = { frequency = 5, damping = 0.6 }
local POSE_SPRING = { frequency = 4, damping = 0.9 }
local KICK_SPRING = { frequency = 9, damping = 0.55 }
local SWAY_PER_RADIAN_PER_SECOND = 0.03
local MAX_SWAY_RADIANS = 0.12
local ADS_SWAY_SCALE = 0.25
local DRAW_DROP_STUDS = 0.9
local KICK_BACK_STUDS = 0.12 -- per degree of visual kick
local RELOAD_DIP_STUDS = 0.35

type Entry = { model: Model, spec: PlaceholderModels.ModelSpec }

-- Which colour of a weapon skin each grey-box part takes (docs/M5_DESIGN.md,
-- Cosmetics). Arms and hands keep their own colours; anything unlisted is metal.
local SKIN_ROLES: { [string]: string } = {
	Receiver = "body",
	Body = "body",
	Frame = "body",
	Slide = "body",
	Handguard = "body",
	Forend = "body",
	Tube = "body",
	Cylinder = "body",
	Stock = "furniture",
	Grip = "furniture",
	Pump = "furniture",
	Magazine = "furniture",
	BoxMagazine = "furniture",
	TopMagazine = "furniture",
	LongMagazine = "furniture",
	CurvedMagazine = "furniture",
	Lever = "furniture",
}
local UNSKINNED = { RightArm = true, RightHand = true, LeftArm = true, LeftHand = true }

export type SkinColors = { [string]: { number } } -- body / furniture / metal → RGB

local entries: { [string]: Entry } = {}
local skins: { [string]: SkinColors } = {}
local current: Entry? = nil
local swayYaw = Spring.rest(0)
local swayPitch = Spring.rest(0)
local sprintPose = Spring.rest(0)
local tacticalPose = Spring.rest(0)
local kick = Spring.rest(0)
local lastYaw: number? = nil
local lastPitch: number? = nil
local lastPivot = CFrame.new()

local function build(id: string): Entry
	local spec = PlaceholderModels.get(id)
	local model = Instance.new("Model")
	model.Name = `ViewModel_{id}`
	for _, partSpec in spec.parts do
		local part = Instance.new("Part")
		part.Name = partSpec.name
		part.Size = partSpec.size
		part.CFrame = CFrame.new(partSpec.offset)
		part.Color = partSpec.color
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = model
	end
	model.WorldPivot = CFrame.new()
	return { model = model, spec = spec }
end

-- Paints a built model with its skin, or back to the plain grey-box colours.
local function paint(entry: Entry, colors: SkinColors?)
	for _, partSpec in entry.spec.parts do
		local part = entry.model:FindFirstChild(partSpec.name)
		if part and part:IsA("BasePart") and not UNSKINNED[partSpec.name] then
			local rgb = colors and colors[SKIN_ROLES[partSpec.name] or "metal"]
			part.Color = if rgb then Color3.fromRGB(rgb[1], rgb[2], rgb[3]) else partSpec.color
		end
	end
end

-- The skin on each weapon (by weapon id); weapons not listed are plain.
function ViewModel.setSkins(byWeapon: { [string]: SkinColors })
	skins = byWeapon
	for id, entry in entries do
		paint(entry, skins[id])
	end
end

-- Shortest signed difference between two angles.
local function angleDelta(a: number, b: number): number
	return (a - b + math.pi) % (2 * math.pi) - math.pi
end

local function clampSway(rate: number): number
	return math.clamp(-rate * SWAY_PER_RADIAN_PER_SECOND, -MAX_SWAY_RADIANS, MAX_SWAY_RADIANS)
end

function ViewModel.show(id: string)
	if current then
		current.model.Parent = nil
	end
	local entry = entries[id]
	if not entry then
		entry = build(id)
		paint(entry, skins[id])
		entries[id] = entry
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

local function easeOutCubic(remaining: number): number
	return remaining * remaining * remaining
end

function ViewModel.update(dt: number, frame: Frame)
	local camera = Workspace.CurrentCamera
	local entry = current
	if not camera or not entry or dt <= 0 then
		return
	end
	if entry.model.Parent ~= camera then
		entry.model.Parent = camera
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
		* CFrame.Angles(math.rad(kickAmount), 0, 0)
	local reloadOffset = CFrame.new()
	local reload = frame.reloadProgress
	if reload then
		local dip = math.sin(math.clamp(reload, 0, 1) * math.pi) -- down and back up
		reloadOffset = CFrame.new(0, -RELOAD_DIP_STUDS * dip, 0) * CFrame.Angles(0.3 * dip, 0, -0.6 * dip)
	end

	lastPivot = cameraCFrame * hold * swayOffset * poseOffset * drawOffset * kickOffset * reloadOffset
	entry.model:PivotTo(lastPivot)
end

return ViewModel
