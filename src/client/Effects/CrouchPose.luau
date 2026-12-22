--!strict
-- Bends the legs of players who are crouching or sliding. Crouching lowers the
-- whole body (MovementController), which would push straight legs through the
-- floor. Nothing extra is sent: a body that is closer to the ground than
-- standing height is a crouched one, so each client works it out for itself.
-- Written over the animations, like the arms in WorldGuns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArmReach = require(ReplicatedStorage.Shared.Math.ArmReach)

local CrouchPose = {}

local STANDING_LEG = 0.97 -- of the leg's full length when standing
local LEAST_DROP = 0.25 -- studs lower than standing before the legs bend
local MAX_DROP = 1.6
local EASE = 14 -- per second
local KNEE = Vector3.new(0, 0.2, -1) -- knees bend forwards
local STEP_STUDS = 0.45 -- how far the feet swing at a crouched walk
local STEP_RADIANS_PER_STUD = 1.4

type Leg = {
	hip: AnimationConstraint,
	knee: AnimationConstraint,
	origin: Vector3,
	straighten: CFrame,
	upper: number,
	lower: number,
	side: number,
}
type Body = { root: BasePart, legs: { Leg }, standing: number, drop: number, phase: number }

local bodies: { [Model]: Body } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true

local function joint(character: Model, part: string, name: string): AnimationConstraint?
	local limb = character:FindFirstChild(part)
	local found = limb and limb:FindFirstChild(name)
	return if found and found:IsA("AnimationConstraint") then found else nil
end

local function legOf(character: Model, side: string, sign: number): Leg?
	local hip = joint(character, `{side}UpperLeg`, `{side}Hip`)
	local knee = joint(character, `{side}LowerLeg`, `{side}Knee`)
	local ankle = joint(character, `{side}Foot`, `{side}Ankle`)
	if not hip or not knee or not ankle then
		return nil
	end
	local hipIn, hipOut = hip.Attachment0, hip.Attachment1
	local kneeIn, kneeOut, ankleIn = knee.Attachment0, knee.Attachment1, ankle.Attachment0
	if not hipIn or not hipOut or not kneeIn or not kneeOut or not ankleIn then
		return nil
	end
	return {
		hip = hip,
		knee = knee,
		origin = hipIn.Position,
		straighten = ArmReach.straighten(kneeIn.Position - hipOut.Position),
		upper = (hipOut.Position - kneeIn.Position).Magnitude,
		lower = (kneeOut.Position - ankleIn.Position).Magnitude,
		side = sign,
	}
end

local function bodyOf(character: Model): Body?
	local existing = bodies[character]
	if existing then
		return existing
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return nil
	end
	local left, right = legOf(character, "Left", 1), legOf(character, "Right", -1)
	if not left or not right then
		return nil
	end
	local body: Body = {
		root = root,
		legs = { left, right },
		standing = 0,
		drop = 0,
		phase = 0,
	}
	bodies[character] = body
	return body
end

local function groundBelow(character: Model, root: BasePart): number?
	params.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -5, 0), params)
	return if hit then root.Position.Y - hit.Position.Y else nil
end

local function bend(body: Body)
	for _, leg in body.legs do
		local length = (leg.upper + leg.lower) * STANDING_LEG
		local swing = math.sin(body.phase + (if leg.side > 0 then 0 else math.pi)) * STEP_STUDS
		local foot = leg.origin + Vector3.new(0, -length + body.drop, swing)
		local upper, lower = ArmReach.solve(leg.origin, foot, leg.upper, leg.lower, KNEE)
		upper *= leg.straighten
		local function pose(constraint: AnimationConstraint, turn: CFrame)
			local a0, a1 = constraint.Attachment0, constraint.Attachment1
			if a0 and a1 then
				constraint.Transform = a0.CFrame.Rotation:Inverse() * turn.Rotation * a1.CFrame.Rotation
			end
		end
		pose(leg.hip, upper)
		pose(leg.knee, upper:ToObjectSpace(lower))
	end
end

local function step(dt: number)
	for character in bodies do
		if not character:IsDescendantOf(Workspace) then
			bodies[character] = nil
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local body = if character then bodyOf(character) else nil
		if not character or not body then
			continue
		end
		local height = groundBelow(character, body.root)
		if height then
			-- The tallest this body has stood is its standing height; jumps are
			-- ignored because they are out of the ray's useful range.
			if height > body.standing and height < 3.6 then
				body.standing = height
			end
		end
		local wanted = if height then math.clamp(body.standing - height, 0, MAX_DROP) else 0
		body.drop += (wanted - body.drop) * (1 - math.exp(-EASE * dt))
		if body.drop >= LEAST_DROP then
			local velocity = body.root.AssemblyLinearVelocity
			local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			body.phase = if speed < 1
				then 0
				else (body.phase + speed * dt * STEP_RADIANS_PER_STUD) % (2 * math.pi)
			bend(body)
		end
	end
end

function CrouchPose.start()
	RunService.PreSimulation:Connect(step)
end

return CrouchPose
