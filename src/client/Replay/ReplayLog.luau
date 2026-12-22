--!strict
-- Records what this client saw over the last few seconds, for the killcam:
-- where every soldier's body parts and gun were (RATE times a second) and every
-- shot fired. Nothing is sent anywhere; the replay is this player's own view
-- of the fight, played back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ReplayBuffer = require(ReplicatedStorage.Shared.Replay.ReplayBuffer)
local WorldGuns = require(script.Parent.Parent.Weapons.WorldGuns)

local ReplayLog = {}

local WINDOW_SECONDS = 5
local RATE = 20

-- The parts a pose holds, in order; the gun is stored after them.
ReplayLog.PARTS = table.freeze({
	"HumanoidRootPart",
	"LowerTorso",
	"UpperTorso",
	"Head",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
})
ReplayLog.GUN = #ReplayLog.PARTS + 1 -- index of the gun in a pose

export type Pose = { CFrame }
export type Shot = {
	read at: number,
	read shooter: Model,
	read origin: Vector3,
	read direction: Vector3,
	read weaponId: string,
	read suppressed: boolean,
}

local buffer = ReplayBuffer.new(WINDOW_SECONDS)
local shots: { Shot } = {}
local bodies: { [Model]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local playing = false

local function bodyOf(model: Model): { BasePart }?
	local known = bodies[model]
	if known then
		return known
	end
	local list: { BasePart } = {}
	for _, name in ReplayLog.PARTS do
		local part = model:FindFirstChild(name)
		if not part or not part:IsA("BasePart") then
			return nil -- still loading in, or an unusual rig
		end
		table.insert(list, part)
	end
	bodies[model] = list
	return list
end

local function snapshot(): { [Model]: Pose }
	local poses: { [Model]: Pose } = {}
	for model, gunRoot in WorldGuns.all() do
		local body = bodyOf(model)
		if body then
			local pose = table.create(ReplayLog.GUN) :: Pose
			for index, part in body do
				pose[index] = part.CFrame
			end
			pose[ReplayLog.GUN] = gunRoot.CFrame
			poses[model] = pose
		end
	end
	return poses
end

function ReplayLog.shot(
	shooter: Model,
	origin: Vector3,
	direction: Vector3,
	weaponId: string,
	suppressed: boolean
)
	local t = os.clock()
	table.insert(shots, {
		at = t,
		shooter = shooter,
		origin = origin,
		direction = direction,
		weaponId = weaponId,
		suppressed = suppressed,
	})
	while shots[1] and shots[1].at < t - WINDOW_SECONDS do
		table.remove(shots, 1)
	end
end

-- A copy of the recording so far (poses by model, and shots in time order).
function ReplayLog.copy(): (ReplayBuffer.Buffer<Pose>, { Shot })
	return ReplayBuffer.copy(buffer), table.clone(shots)
end

-- While a replay runs, live shots are neither drawn nor heard over it.
function ReplayLog.setPlaying(value: boolean)
	playing = value
end

function ReplayLog.isPlaying(): boolean
	return playing
end

function ReplayLog.start()
	local due = 0
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		if t >= due then
			due = math.max(due + 1 / RATE, t)
			ReplayBuffer.push(buffer, { at = t, poses = snapshot() })
		end
	end)
end

return ReplayLog
