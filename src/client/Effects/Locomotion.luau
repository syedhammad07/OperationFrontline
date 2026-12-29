--!strict
-- The legs, hips and chest of every soldier: walking, running, standing,
-- turning on the spot, crouching, sliding, jumping and landing. Bots have no
-- animations of their own (Roblox's Animate script only runs for players), and
-- players' own were made for other speeds, so both used to glide. Each client
-- works this out for itself from where the bodies are, so everyone sees the
-- same walk and nothing extra is sent. Gait decides where the feet go; this
-- bends the joints to put them there, over whatever animation is playing.
-- The arms belong to WorldGuns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArmReach = require(ReplicatedStorage.Shared.Math.ArmReach)
local Gait = require(ReplicatedStorage.Shared.Movement.Gait)
local Spring = require(ReplicatedStorage.Shared.Math.Spring)

local Locomotion = {}

local SCAN_SECONDS = 0.25
local TELEPORT_STUDS = 6 -- moved further than this in one frame: a respawn, not a step
local FAR_STUDS = 400 -- further soldiers (a dot, even through a scope) are posed every third frame
local VELOCITY_EASE, TURN_EASE, LEAN_EASE, STATE_EASE = 18, 10, 8, 16 -- per second
local AIR_GAP = 0.55 -- studs above standing height before a soldier counts as in the air
local STEP_UP, STEP_DOWN = 0.9, 1.8 -- how much higher or lower a foot may land
local SLIDE_DROP, SLIDE_SPEED = 0.8, 13 -- this low and this fast is a slide
local DIP_SPRING = { frequency = 3.2, damping = 0.75 }
local DIP_PER_FALL_SPEED, MAX_DIP = 0.16, 0.55
local TOE = 0.3 -- studs from the ankle to where the foot rolls
local FLIP = CFrame.Angles(0, math.pi, 0) -- knees bend forwards, elbows back
local WALK_LEAN, RUN_LEAN, SPRINT_LEAN = math.rad(1.5), math.rad(6), math.rad(4)
local KNEEL_DROP, KNEEL_EASE = 0.6, 7
local KNEEL_FRONT, KNEEL_BACK, KNEEL_HEEL = 0.5, 0.6, 0.95 -- studs, studs, radians
local SLIDE_LEAN = math.rad(-20)
local CHEST_LEAN, HEAD_LEAN = 0.55, 0.15 -- share of the hips' lean they keep
local CHEST_TWIST = math.rad(4)

type Leg = {
	hip: AnimationConstraint,
	knee: AnimationConstraint,
	ankle: AnimationConstraint,
	origin: Vector3, -- the hip joint, in the lower torso's space
	straighten: CFrame,
	upper: number,
	lower: number,
	sole: number, -- from the ankle joint down to the ground
}
type Rig = {
	humanoid: Humanoid,
	root: BasePart,
	joints: { root: AnimationConstraint, waist: AnimationConstraint, neck: AnimationConstraint },
	legs: { Leg }, -- left, right, as in Gait
	standing: number, -- the root's height above the ground when standing up straight
	feet: Gait.Feet,
	last: Vector3,
	frame: CFrame, -- the root where it will be once this frame's movement is done
	velocity: Vector3,
	turn: number,
	backwards: boolean,
	lean: Vector3, -- radians, towards x and z of the body
	air: number,
	slide: number,
	kneel: number, -- 0 → 1 crouched and still
	fall: number,
	dip: Spring.State,
	poses: { [AnimationConstraint]: CFrame },
	wait: number,
	waited: number,
}

local rigs: { [Model]: Rig } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local floorY = 0 -- under the soldier being posed; Gait asks about single spots

local function jointOf(character: Model, part: string, name: string): AnimationConstraint?
	local limb = character:FindFirstChild(part)
	local joint = limb and limb:FindFirstChild(name)
	if not joint or not joint:IsA("AnimationConstraint") then
		return nil
	end
	return if joint.Attachment0 and joint.Attachment1 then joint else nil
end

local function ends(joint: AnimationConstraint): (CFrame, CFrame)
	return (joint.Attachment0 :: Attachment).CFrame, (joint.Attachment1 :: Attachment).CFrame
end

local function legOf(character: Model, side: string): Leg?
	local hip = jointOf(character, `{side}UpperLeg`, `{side}Hip`)
	local knee = jointOf(character, `{side}LowerLeg`, `{side}Knee`)
	local ankle = jointOf(character, `{side}Foot`, `{side}Ankle`)
	local foot = character:FindFirstChild(`{side}Foot`)
	if not hip or not knee or not ankle or not foot or not foot:IsA("BasePart") then
		return nil
	end
	local hipIn, hipOut = ends(hip)
	local kneeIn, kneeOut = ends(knee)
	local ankleIn, ankleOut = ends(ankle)
	return {
		hip = hip,
		knee = knee,
		ankle = ankle,
		origin = hipIn.Position,
		straighten = ArmReach.straighten(kneeIn.Position - hipOut.Position),
		upper = (hipOut.Position - kneeIn.Position).Magnitude,
		lower = (kneeOut.Position - ankleIn.Position).Magnitude,
		sole = ankleOut.Position.Y + foot.Size.Y / 2,
	}
end

local function yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local function rigOf(character: Model): Rig?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootJoint = jointOf(character, "LowerTorso", "Root")
	local waist = jointOf(character, "UpperTorso", "Waist")
	local neck = jointOf(character, "Head", "Neck")
	local left, right = legOf(character, "Left"), legOf(character, "Right")
	if not root or not root:IsA("BasePart") or not humanoid or not left or not right then
		return nil
	elseif not rootJoint or not waist or not neck then
		return nil
	end
	local rootIn, rootOut = ends(rootJoint)
	local hipHeight = rootIn.Position.Y - rootOut.Position.Y + left.origin.Y -- above the root's centre
	return {
		humanoid = humanoid,
		root = root,
		joints = { root = rootJoint, waist = waist, neck = neck },
		legs = { left, right },
		standing = left.upper + left.lower + left.sole - hipHeight,
		feet = Gait.new(root.Position, yawOf(root.CFrame.LookVector)),
		last = root.Position,
		frame = root.CFrame,
		velocity = Vector3.zero,
		turn = 0,
		backwards = false,
		lean = Vector3.zero,
		air = 0,
		slide = 0,
		kneel = 0,
		fall = 0,
		dip = Spring.rest(0),
		poses = {},
		wait = 0,
		waited = 0,
	}
end

-- The joint setting that turns the outer part by `turn` (and moves it by `offset`)
-- relative to the inner one.
local function set(rig: Rig, joint: AnimationConstraint, turn: CFrame, offset: Vector3?)
	local inner, outer = ends(joint)
	local back: CFrame = inner.Rotation:Inverse()
	local transform: CFrame = back * turn.Rotation * outer.Rotation
	rig.poses[joint] = if offset then transform + back:VectorToWorldSpace(offset) else transform
end

local function groundUnder(point: Vector3): Vector3
	local from = Vector3.new(point.X, floorY + STEP_UP, point.Z)
	local hit = Workspace:Raycast(from, Vector3.new(0, -STEP_UP - STEP_DOWN, 0), params)
	return Vector3.new(point.X, if hit then hit.Position.Y else floorY, point.Z)
end

-- Tips the body `angle` radians towards a direction along the ground.
local function tilt(lean: Vector3): CFrame
	local angle = lean.Magnitude
	return if angle < 1e-4
		then CFrame.identity
		else CFrame.fromAxisAngle(Vector3.new(lean.Z, 0, -lean.X) / angle, angle)
end

-- Where the ankle is when the foot rolls over its toes or heel.
local function ankleOf(sole: Vector3, yaw: number, pitch: number, height: number): (Vector3, CFrame)
	local flat = CFrame.Angles(0, yaw, 0)
	local turned = flat * CFrame.Angles(-pitch, 0, 0)
	local pivot = if pitch >= 0 then -TOE else TOE
	return sole + flat * Vector3.new(0, 0, pivot) + turned * Vector3.new(0, height, -pivot), turned
end

local function poseLeg(rig: Rig, leg: Leg, hips: CFrame, ankle: Vector3, foot: CFrame)
	local target = hips:PointToObjectSpace(ankle)
	local pole = hips:VectorToObjectSpace(foot.LookVector * Vector3.new(1, 0, 1) + Vector3.new(0, 0.25, 0))
	local upper, lower = ArmReach.solve(leg.origin, target, leg.upper, leg.lower, pole)
	local thigh: CFrame = upper * FLIP * leg.straighten
	local shin: CFrame = lower * FLIP
	set(rig, leg.hip, thigh)
	set(rig, leg.knee, (thigh:ToObjectSpace(shin)))
	local shinInWorld: CFrame = hips.Rotation * shin.Rotation
	set(rig, leg.ankle, (shinInWorld:ToObjectSpace(foot)))
end

-- What the body is doing, from how it moved: speed, in the air, sliding.
local function observe(rig: Rig, dt: number, ahead: number): number
	local position = rig.root.Position
	local moved = position - rig.last
	local flat = Vector3.new(moved.X, 0, moved.Z)
	rig.last = position
	if moved.Magnitude > TELEPORT_STUDS then
		rig.velocity = Vector3.zero
		rig.feet = Gait.new(position, yawOf(rig.root.CFrame.LookVector))
		flat = Vector3.zero
	end
	rig.velocity += (flat / dt - rig.velocity) * (1 - math.exp(-VELOCITY_EASE * dt))
	-- Joints are set before the body moves for this frame, and drawn after it.
	rig.frame = rig.root.CFrame + rig.velocity * ahead
	local hit = Workspace:Raycast(position, Vector3.new(0, -rig.standing - 4, 0), params)
	local height = if hit then position.Y - hit.Position.Y else math.huge
	local climb = moved.Y / dt
	local airborne = height > rig.standing + AIR_GAP and (height < math.huge or math.abs(climb) > 4)
	floorY = if hit and not airborne then hit.Position.Y else position.Y - rig.standing
	if airborne then
		rig.fall = math.max(rig.fall, -climb)
	elseif rig.fall > 0 then
		rig.dip = Spring.impulse(rig.dip, math.min(rig.fall, 60) * DIP_PER_FALL_SPEED)
		rig.fall = 0
	end
	local low = rig.standing - height
	local sliding = not airborne and low > SLIDE_DROP and rig.velocity.Magnitude > SLIDE_SPEED
	local ease = 1 - math.exp(-STATE_EASE * dt)
	rig.air += ((if airborne then 1 else 0) - rig.air) * ease
	rig.slide += ((if sliding then 1 else 0) - rig.slide) * ease
	local kneeling = not airborne and not sliding and low > KNEEL_DROP and not rig.feet.moving
	rig.kneel += ((if kneeling then 1 else 0) - rig.kneel) * (1 - math.exp(-KNEEL_EASE * dt))
	return flat.Magnitude
end

-- Hips, chest and head: turned and leaning into the movement, gun still level.
local function poseTorso(rig: Rig, stride: Gait.Stride, dt: number): CFrame
	local facing = rig.frame
	local speed = rig.velocity.Magnitude
	local wantedLean = Vector3.zero
	if speed > Gait.MOVING_SPEED then
		local amount = WALK_LEAN + RUN_LEAN * stride.run + SPRINT_LEAN * math.clamp((speed - 17) / 6, 0, 1)
		wantedLean = facing:VectorToObjectSpace(rig.velocity / speed) * amount * (1 - rig.air)
	end
	wantedLean += Vector3.new(0, 0, -SLIDE_LEAN * rig.slide)
	rig.lean += (wantedLean - rig.lean) * (1 - math.exp(-LEAN_EASE * dt))
	rig.dip = Spring.step(rig.dip, 0, DIP_SPRING, dt)
	local drop = Gait.hipDrop(rig.feet, stride) * (1 - rig.air) + math.clamp(rig.dip.position, 0, MAX_DIP)
	local swing = if rig.feet.moving then math.sin(2 * math.pi * rig.feet.phase) else 0
	local breath = math.sin(os.clock() * 1.7 + rig.standing * 40) * 0.012 * (1 - stride.run)
	local hips = tilt(rig.lean) * CFrame.Angles(0, rig.turn, 0)
	local chest = tilt(rig.lean * CHEST_LEAN)
		* CFrame.Angles(breath, swing * CHEST_TWIST * (0.4 + stride.run), 0)
	local offset = Vector3.new(0, -drop, 0)
	set(rig, rig.joints.root, hips, offset)
	set(rig, rig.joints.waist, hips:Inverse() * chest)
	set(rig, rig.joints.neck, chest:Inverse() * tilt(rig.lean * HEAD_LEAN))
	local inner, outer = ends(rig.joints.root)
	return facing * (CFrame.new(inner.Position + offset) * hips * CFrame.new(-outer.Position))
end

local function poseLegs(rig: Rig, hips: CFrame)
	local base = CFrame.new(rig.frame.Position) * CFrame.Angles(0, yawOf(rig.frame.LookVector), 0)
	local floor = floorY - rig.frame.Position.Y
	for index, foot in rig.feet.feet do
		local leg = rig.legs[index]
		-- Crouched and still: down on one knee, the back foot up on its toes.
		local reach = if foot.side < 0 then KNEEL_FRONT else -KNEEL_BACK
		local heel = if foot.side < 0 then 0 else KNEEL_HEEL
		local sole = foot.position + base.LookVector * reach * rig.kneel
		local ankle, turned = ankleOf(sole, foot.yaw, foot.pitch + heel * rig.kneel, leg.sole)
		if rig.air > 0.01 then -- one knee up in front, the other leg trailing
			local tucked = if foot.side < 0
				then Vector3.new(-0.32, -2.1, -0.55)
				else Vector3.new(0.32, -2.3, 0.6)
			ankle = ankle:Lerp(base * tucked, rig.air)
			turned = turned:Lerp(base.Rotation * CFrame.Angles(-0.5, 0, 0), rig.air)
		end
		if rig.slide > 0.01 then -- one leg out in front, the other folded under
			local out = if foot.side < 0
				then Vector3.new(-0.4, floor + 0.35, -0.35)
				else Vector3.new(0.35, floor + 0.35, -1.7)
			ankle = ankle:Lerp(base * out, rig.slide)
			turned = turned:Lerp(base.Rotation * CFrame.Angles(0.6, 0, 0), rig.slide)
		end
		poseLeg(rig, leg, hips, ankle, turned)
	end
end

-- `dt` since this soldier was last posed; `ahead` is the length of this frame.
local function update(rig: Rig, dt: number, ahead: number)
	local travelled = observe(rig, dt, ahead)
	local facing = yawOf(rig.frame.LookVector)
	local speed = rig.velocity.Magnitude
	local wantedTurn = 0
	if speed > Gait.MOVING_SPEED and rig.air < 0.5 and rig.slide < 0.5 then
		local off = Gait.turnBetween(facing, yawOf(rig.velocity))
		wantedTurn, rig.backwards = Gait.hipTurn(off, rig.backwards)
	end
	rig.turn += (wantedTurn - rig.turn) * (1 - math.exp(-TURN_EASE * dt))
	local position = rig.frame.Position
	local under = Vector3.new(position.X, floorY, position.Z)
	local stride: Gait.Stride
	if rig.air > 0.5 or rig.slide > 0.5 then
		Gait.place(rig.feet, under, facing) -- ready to land
		stride = Gait.stride(speed)
	else
		stride = Gait.step(rig.feet, {
			hips = under,
			forward = facing + rig.turn,
			velocity = rig.velocity,
			travelled = travelled,
		}, dt, groundUnder)
	end
	poseLegs(rig, poseTorso(rig, stride, dt))
end

local function scan()
	local ignored: { Instance } = {}
	local function add(character: Model)
		table.insert(ignored, character)
		if not rigs[character] and character:IsDescendantOf(Workspace) then
			local rig = rigOf(character)
			if rig then
				rigs[character] = rig
			end
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			add(player.Character)
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	for _, model in if bots then bots:GetChildren() else {} do
		if model:IsA("Model") then
			add(model)
		end
	end
	if Workspace.CurrentCamera then
		table.insert(ignored, Workspace.CurrentCamera)
	end
	params.FilterDescendantsInstances = ignored
	for character in rigs do
		if not character:IsDescendantOf(Workspace) then
			rigs[character] = nil
		end
	end
end

-- After the animations have written their joints, before physics reads them.
local function step(dt: number)
	if dt <= 0 then
		return
	end
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for character, rig in rigs do
		local hips = rig.joints.root
		if rig.humanoid.Health <= 0 or not hips.Attachment0 or not hips.Attachment1 then
			rigs[character] = nil -- Ragdoll has the body now, or it was taken away or rebuilt
			continue
		end
		rig.waited += dt
		rig.wait -= 1
		if rig.wait <= 0 then
			update(rig, rig.waited, dt)
			rig.waited = 0
			rig.wait = if (rig.root.Position - eye).Magnitude > FAR_STUDS then 3 else 1
		end
		for joint, transform in rig.poses do
			joint.Transform = transform
		end
	end
end

function Locomotion.start()
	RunService.PreSimulation:Connect(step)
	task.spawn(function()
		while true do
			scan()
			task.wait(SCAN_SECONDS)
		end
	end)
end

return Locomotion
