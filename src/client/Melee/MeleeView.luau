--!strict
-- The knife, stick or bottle in the player's own hand, in first person: one
-- gloved fist around it and the forearm behind, moved by MeleeMotion. The
-- forearm runs from the wrist to a fixed elbow off the screen, so the arm
-- bends with the swing instead of turning as one stiff piece.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GunHands = require(script.Parent.Parent.Weapons.GunHands)
local GunModel = require(script.Parent.Parent.Weapons.GunModel)
local GunParts = require(script.Parent.Parent.Weapons.GunParts)
local MeleeModels = require(ReplicatedStorage.Shared.Combat.MeleeModels)
local MeleeMotion = require(ReplicatedStorage.Shared.Combat.MeleeMotion)
local Spring = require(ReplicatedStorage.Shared.Math.Spring)

local MeleeView = {}

export type Frame = {
	id: string,
	raised: number, -- 0 below the screen → 1 held up
	pose: MeleeMotion.Pose,
	thrown: boolean, -- the item has left the hand
	bobPhase: number,
	bobAmount: number,
	dip: number,
	sprinting: boolean,
	hidden: boolean,
}

local HOLD = Vector3.new(0.5, -0.5, -1.25) -- the fist, from the camera
local ELBOW = Vector3.new(0.95, -1.5, 0.35) -- the elbow, likewise
local WRIST = Vector3.new(0.05, -0.08, 0.2) -- as GunHands draws it
local DRAWN_ELBOW = Vector3.new(0.42, -0.75, 1.5)
local LEAN = CFrame.Angles(math.rad(-14), 0, 0) -- of the fist GunHands draws
local ELBOW_FOLLOWS = 0.35 -- share of the hand's travel the elbow makes too
local LOWERED = Vector3.new(0.1, -1, 0.35)
local SCALE = 1.05
-- How each is held at rest: pitch, yaw, roll.
local RESTS: { [string]: CFrame } = {
	CombatKnife = CFrame.Angles(-0.55, 0.12, 0.16),
	WoodenStick = CFrame.Angles(-0.55, 0.05, 0.02),
	GlassBottle = CFrame.Angles(-0.25, 0.08, 0.14),
}
local FOREARM: { [string]: boolean } =
	{ Wrist = true, Strap = true, Cuff = true, Sleeve = true, SleeveUpper = true, SleeveFold = true }
local SWAY_SPRING = { frequency = 5, damping = 0.6 }
local SWAY_PER_RADIAN, MAX_SWAY = 0.035, 0.14
local BOB_SIDE, BOB_DOWN = 0.035, 0.03
local RUN_SPRING = { frequency = 4, damping = 0.9 }

type Item = { part: BasePart, rest: CFrame, kind: string } -- "Fist", "Forearm" or "Item"
type Entry = { id: string, model: Model, items: { Item }, parts: { BasePart }, frames: { CFrame } }

local entries: { [string]: Entry } = {}
local current: Entry? = nil
local swayYaw, swayPitch, run = Spring.rest(0), Spring.rest(0), Spring.rest(0)
local lastYaw: number? = nil
local lastPitch: number? = nil

local function build(id: string): Entry
	local model = Instance.new("Model")
	model.Name = `MeleeView_{id}`
	local items: { Item } = {}
	local builder = GunParts.builder()
	local spec: any = { name = "RightHand", size = Vector3.zero, offset = Vector3.zero }
	GunHands.right(builder, spec)
	local forearm = CFrame.lookAt(WRIST, DRAWN_ELBOW)
	for _, built in GunModel.fromPieces(builder.list) do
		local name = built.part.Name
		if name == "RightTrigger" then
			built.part:Destroy() -- no trigger here: that finger is round the grip
		elseif FOREARM[name] then
			table.insert(
				items,
				{ part = built.part, rest = forearm:Inverse() * built.rest, kind = "Forearm" }
			)
		else
			table.insert(items, { part = built.part, rest = LEAN:Inverse() * built.rest, kind = "Fist" })
		end
	end
	for _, built in MeleeModels.build(id, SCALE) do
		table.insert(items, { part = built.part, rest = built.rest, kind = "Item" })
	end
	local parts: { BasePart } = {}
	for _, item in items do
		item.part.Anchored = true
		item.part.Parent = model
		table.insert(parts, item.part)
	end
	return {
		id = id,
		model = model,
		items = items,
		parts = parts,
		frames = table.create(#parts, CFrame.identity),
	}
end

local function sway(view: CFrame, dt: number): CFrame
	local pitch, yaw = view:ToEulerAnglesYXZ()
	local function rate(now: number, before: number?): number
		if not before then
			return 0
		end
		local turned = (now - before + math.pi) % (2 * math.pi) - math.pi
		return math.clamp(-turned / dt * SWAY_PER_RADIAN, -MAX_SWAY, MAX_SWAY)
	end
	swayYaw = Spring.step(swayYaw, rate(yaw, lastYaw), SWAY_SPRING, dt)
	swayPitch = Spring.step(swayPitch, rate(pitch, lastPitch), SWAY_SPRING, dt)
	lastYaw, lastPitch = yaw, pitch
	return CFrame.Angles(swayPitch.position, swayYaw.position, swayYaw.position * 0.5)
end

function MeleeView.hide()
	if current then
		current.model.Parent = nil
		current = nil
	end
	lastYaw, lastPitch = nil, nil
end

function MeleeView.update(dt: number, frame: Frame)
	local camera = Workspace.CurrentCamera
	if not camera or dt <= 0 then
		return
	end
	local entry = entries[frame.id]
	if not entry then
		entry = build(frame.id)
		entries[frame.id] = entry
	end
	if current ~= entry then
		MeleeView.hide()
		current = entry
	end
	local parent: Instance? = if frame.hidden then nil else camera
	if entry.model.Parent ~= parent then
		entry.model.Parent = parent
	end
	run = Spring.step(run, if frame.sprinting then 1 else 0, RUN_SPRING, dt)
	local turn = sway(camera.CFrame, dt)
	if not parent then
		return
	end
	local pose = frame.pose
	local lowered = (1 - math.clamp(frame.raised, 0, 1)) ^ 2
	local side, down = math.sin(frame.bobPhase), math.abs(math.sin(frame.bobPhase))
	local moved = Vector3.new(pose.x, pose.y, pose.z)
		+ LOWERED * lowered
		+ Vector3.new(
			side * BOB_SIDE * frame.bobAmount - 0.08 * run.position,
			-down * BOB_DOWN * frame.bobAmount + frame.dip * 0.5 - 0.12 * run.position,
			0
		)
	local base = camera.CFrame * turn
	local wrist = (RESTS[frame.id] or CFrame.identity)
		* CFrame.Angles(0.35 * run.position, 0, 0)
		* CFrame.Angles(pose.pitch, pose.yaw, pose.roll)
	local fist = base * CFrame.new(HOLD + moved) * wrist
	local heel = fist * (LEAN:Inverse() * WRIST)
	local forearm = CFrame.lookAt(heel, base * (ELBOW + moved * ELBOW_FOLLOWS))
	for index, item in entry.items do
		if item.kind == "Item" then
			item.part.LocalTransparencyModifier = if frame.thrown then 1 else 0
		end
		entry.frames[index] = (if item.kind == "Forearm" then forearm else fist) * item.rest
	end
	Workspace:BulkMoveTo(entry.parts, entry.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return MeleeView
