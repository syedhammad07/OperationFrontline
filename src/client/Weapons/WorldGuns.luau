--!strict
-- The gun in every soldier's hands, as seen by everyone else, and by the
-- player themselves in third person. Built on each client from the same plan as
-- the first-person view, without the fine detail. The gun is welded to the upper torso and both
-- arms are posed to reach it (ArmReach), over whatever animation is playing, so
-- it stays pointed forward at a walk or a run. The parts are massless and invisible
-- to raycasts, so they never move a character or stop a bullet.
-- Other people's up/down aim is not replicated; it is read from their shots.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArmReach = require(ReplicatedStorage.Shared.Math.ArmReach)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local GunDetail = require(script.Parent.GunDetail)
local GunModel = require(script.Parent.GunModel)
local PlaceholderModels = require(script.Parent.PlaceholderModels)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)

local WorldGuns = {}

local EQUIPPED_ATTRIBUTE = "EquippedWeapon" -- on the player, or on a bot's model
local GUN_NAME = "WorldGun"
local ROOT_NAME = "GunRoot"
local SCAN_SECONDS = 0.2
local SCALE = 1.2 -- larger than in first person: Roblox bodies are wide, and the gun has to read at a distance
local PIVOT = Vector3.new(0.42, 0.36, -0.45) -- on the upper torso: where the stock meets the shoulder
local REACH = CFrame.new(0, 0, -0.8) -- from there to the gun's own origin
local COMFORTABLE_REACH = 0.97 -- of the full arm: never quite locked straight
local PALM = 0.15 -- from the wrist to the middle of the hand
local RIGHT_ELBOW = Vector3.new(0.6, -1, 0.3) -- which way each elbow bends
local LEFT_ELBOW = Vector3.new(-0.5, -1, 0.1)
local PITCH_LIMIT = math.rad(65)
local PITCH_SPEED = 12 -- per second, exponential
local PITCH_HOLD_SECONDS = 1.2 -- after a shot, before the gun levels out again

-- One arm's joints and bone lengths, read once from the character.
type Arm = {
	side: string,
	shoulder: AnimationConstraint,
	elbow: AnimationConstraint,
	wrist: AnimationConstraint?,
	origin: Vector3, -- the shoulder, in the torso's space
	straighten: CFrame, -- see ArmReach.straighten
	upper: number,
	lower: number,
	grip: Vector3, -- where this hand holds the gun, in the gun's space
	pole: Vector3,
}
type Pose = { joint: AnimationConstraint, transform: CFrame }

type Rig = {
	character: Model,
	owner: Player?,
	gunId: string,
	skinId: string?,
	fitted: string, -- the AttActive_ text it was built with
	gun: Model,
	weld: Weld,
	muzzle: Vector3,
	root: BasePart,
	arms: { Arm },
	poses: { Pose }, -- worked out again only when the gun tilts
	pitch: number,
	wantedPitch: number,
	holdUntil: number,
	carry: Vector3?, -- where the right fist is while it holds something else (carry)
}

-- On the back, slantwise, while the hands hold something else.
local SLUNG = CFrame.new(0.1, 0.1, 1.28)
	* CFrame.Angles(0, 0, math.rad(52))
	* CFrame.Angles(0, math.rad(90), 0)

local rigs: { [Model]: Rig } = {}

-- A place on the gun as drawn here, from its place on the plan.
local function scaled(offset: CFrame): CFrame
	return offset.Rotation + offset.Position * SCALE
end

local function gunOffset(pitch: number): CFrame
	return CFrame.new(PIVOT) * CFrame.Angles(pitch, 0, 0) * REACH
end

local function dismantle(rig: Rig)
	rigs[rig.character] = nil
	rig.gun:Destroy()
end

local function jointOf(character: Instance, part: string, name: string): AnimationConstraint?
	local limb = character:FindFirstChild(part)
	local joint = limb and limb:FindFirstChild(name)
	return if joint and joint:IsA("AnimationConstraint") then joint else nil
end

local function armOf(character: Model, side: string, grip: Vector3): Arm?
	local shoulder = jointOf(character, `{side}UpperArm`, `{side}Shoulder`)
	local elbow = jointOf(character, `{side}LowerArm`, `{side}Elbow`)
	local wrist = jointOf(character, `{side}Hand`, `{side}Wrist`)
	if not shoulder or not elbow or not wrist then
		return nil -- an unusual rig: leave its arms to the animations
	end
	local shoulderIn, shoulderOut = shoulder.Attachment0, shoulder.Attachment1
	local elbowIn, elbowOut = elbow.Attachment0, elbow.Attachment1
	local wristIn = wrist.Attachment0
	if not shoulderIn or not shoulderOut or not elbowIn or not elbowOut or not wristIn then
		return nil
	end
	return {
		side = side,
		shoulder = shoulder,
		elbow = elbow,
		wrist = wrist,
		origin = shoulderIn.Position,
		straighten = ArmReach.straighten(elbowIn.Position - shoulderOut.Position),
		upper = (shoulderOut.Position - elbowIn.Position).Magnitude,
		lower = (elbowOut.Position - wristIn.Position).Magnitude + PALM,
		grip = grip,
		pole = if side == "Right" then RIGHT_ELBOW else LEFT_ELBOW,
	}
end

-- The joint transforms that put both hands on the gun, held at `hold` on the
-- torso; or, with a `carry`, the right fist there and the left arm left alone.
local function posesFor(arms: { Arm }, hold: CFrame, carry: Vector3?): { Pose }
	local poses: { Pose } = {}
	for _, arm in arms do
		if carry and arm.side == "Left" then
			continue
		end
		local reach = (arm.upper + arm.lower) * COMFORTABLE_REACH
		local grip = carry or ArmReach.slide(arm.origin, hold * arm.grip, -hold.LookVector, reach)
		local upper, lower = ArmReach.solve(arm.origin, grip, arm.upper, arm.lower, arm.pole)
		upper *= arm.straighten
		-- Turns only: the joint itself keeps the bones attached.
		local function add(joint: AnimationConstraint, turn: CFrame)
			local a0, a1 = joint.Attachment0, joint.Attachment1
			if not a0 or not a1 then
				return -- the body is being taken apart; the next scan drops its gun
			end
			local transform = a0.CFrame.Rotation:Inverse() * turn.Rotation * a1.CFrame.Rotation
			table.insert(poses, { joint = joint, transform = transform })
		end
		add(arm.shoulder, upper)
		add(arm.elbow, upper:ToObjectSpace(lower))
		if arm.wrist then
			add(arm.wrist, CFrame.identity)
		end
	end
	return poses
end

local function assemble(
	character: Model,
	owner: Player?,
	gunId: string,
	skinId: string?,
	fitted: string
): Rig?
	local torso = character:FindFirstChild("UpperTorso")
	if not torso or not torso:IsA("BasePart") then
		return nil
	end
	local spec = GunDetail.refit(PlaceholderModels.get(gunId), GunModel.fitted(fitted))
	local gun = Instance.new("Model")
	gun.Name = GUN_NAME
	local root = Instance.new("Part")
	root.Name = ROOT_NAME
	root.Size = Vector3.new(0.1, 0.1, 0.1)
	root.Transparency = 1
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root.Massless = true
	root.CFrame = CFrame.new()
	root.Parent = gun
	local built = GunModel.build(gunId, GunModel.fitted(fitted), false)
	for _, item in built do
		local part = item.part
		part.Massless = true
		part.CastShadow = true
		local joint = Instance.new("Weld")
		joint.Part0, joint.Part1 = root, part
		joint.C0 = scaled(part.CFrame)
		part.Size *= SCALE
		joint.Parent = part
		part.Parent = gun
	end
	local skin = if skinId then Catalog.get("Skin", skinId) else nil
	GunModel.paint(built, skin)
	local weld = Instance.new("Weld")
	weld.Name = "Hold"
	weld.Part0, weld.Part1 = torso, root
	weld.C0 = gunOffset(0)
	weld.Parent = root
	gun:PivotTo(torso.CFrame * weld.C0)
	gun.Parent = character
	local arms: { Arm } = {}
	for _, side in { "Right", "Left" } do
		local arm = armOf(character, side, GunModel.handOffset(spec, `{side}Hand`) * SCALE)
		if arm then
			table.insert(arms, arm)
		end
	end
	return {
		character = character,
		owner = owner,
		gunId = gunId,
		skinId = skinId,
		fitted = fitted,
		gun = gun,
		weld = weld,
		muzzle = spec.muzzle * SCALE,
		root = root,
		arms = arms,
		poses = posesFor(arms, weld.C0),
		pitch = 0,
		wantedPitch = 0,
		holdUntil = 0,
	}
end

local function sync(character: Model, owner: Player?)
	local source: Instance = owner or character
	local gunId = source:GetAttribute(EQUIPPED_ATTRIBUTE)
	if typeof(gunId) ~= "string" or not Registry.get(gunId) then
		return
	end
	local skinId = source:GetAttribute(`Skin_{gunId}`)
	local wantedSkin = if typeof(skinId) == "string" then skinId else nil
	local attachments = source:GetAttribute(`AttActive_{gunId}`)
	local fitted = if typeof(attachments) == "string" then attachments else ""
	local existing = rigs[character]
	if existing then
		local same = existing.gunId == gunId and existing.skinId == wantedSkin and existing.fitted == fitted
		if same and existing.gun.Parent then
			return
		end
		dismantle(existing)
	end
	local rig = assemble(character, owner, gunId, wantedSkin, fitted)
	if rig then
		rigs[character] = rig
	end
end

local function scan()
	for character, rig in rigs do
		if not character:IsDescendantOf(Workspace) then
			dismantle(rig)
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character:IsDescendantOf(Workspace) then
			sync(character, player)
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, model in bots:GetChildren() do
			if model:IsA("Model") then
				sync(model, nil)
			end
		end
	end
end

local function pitchOf(direction: Vector3): number
	return math.clamp(math.asin(math.clamp(direction.Y, -1, 1)), -PITCH_LIMIT, PITCH_LIMIT)
end

-- After the animations have written their joints, before physics reads them.
local function holdGuns()
	for _, rig in rigs do
		for _, pose in rig.poses do
			pose.joint.Transform = pose.transform
		end
	end
end

local function animate(dt: number)
	local ease = 1 - math.exp(-PITCH_SPEED * dt)
	local t = os.clock()
	local camera = Workspace.CurrentCamera
	for _, rig in rigs do
		if rig.owner == Players.LocalPlayer and camera then
			rig.wantedPitch = pitchOf(camera.CFrame.LookVector)
		elseif t > rig.holdUntil then
			rig.wantedPitch = 0
		end
		if math.abs(rig.wantedPitch - rig.pitch) > 1e-3 then
			rig.pitch += (rig.wantedPitch - rig.pitch) * ease
			if rig.carry then
				continue
			end
			rig.weld.C0 = gunOffset(rig.pitch)
			rig.poses = posesFor(rig.arms, rig.weld.C0)
		end
	end
end

-- Someone fired: point their gun up or down the way they shot.
function WorldGuns.aimed(character: Model, direction: Vector3)
	local rig = rigs[character]
	if rig then
		rig.wantedPitch = pitchOf(direction)
		rig.holdUntil = os.clock() + PITCH_HOLD_SECONDS
	end
end

-- Slings the gun and puts the right fist at `hand` (on the upper torso) for a
-- knife, stick or bottle; nil takes the gun in both hands again.
function WorldGuns.carry(character: Model, hand: Vector3?)
	local rig = rigs[character]
	if not rig or rig.carry == hand then
		return
	end
	rig.carry = hand
	rig.weld.C0 = if hand then SLUNG else gunOffset(rig.pitch)
	rig.poses = posesFor(rig.arms, rig.weld.C0, hand)
end

-- Every soldier with a gun and that gun's root part (the killcam records them).
function WorldGuns.all(): { [Model]: BasePart }
	local list: { [Model]: BasePart } = {}
	for character, rig in rigs do
		list[character] = rig.root
	end
	return list
end

-- World position of the barrel tip of the gun a character holds.
function WorldGuns.muzzleOf(character: Model): Vector3?
	local rig = rigs[character]
	return if rig then rig.root.CFrame * rig.muzzle else nil
end

function WorldGuns.start()
	RunService.PreAnimation:Connect(animate)
	RunService.PreSimulation:Connect(holdGuns)
	task.spawn(function()
		while true do
			scan()
			task.wait(SCAN_SECONDS)
		end
	end)
end

return WorldGuns
