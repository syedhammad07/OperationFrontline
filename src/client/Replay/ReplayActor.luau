--!strict
-- A stand-in for a soldier in the killcam: a copy of the model with every
-- script, joint and constraint taken out and every part anchored, placed from
-- recorded poses. Hair, beards and gun parts keep a fixed offset from the
-- body part (or gun) they belong to.

local ReplayLog = require(script.Parent.ReplayLog)

local ReplayActor = {}

type Fixed = { part: BasePart, follows: number, offset: CFrame }

export type Actor = {
	model: Model,
	parts: { BasePart }, -- everything that moves, with frames[i] for parts[i]
	frames: { CFrame },
	body: { [number]: number }, -- pose index -> index in parts
	fixed: { Fixed },
	bodyShown: boolean,
}

local STRIPPED = {
	"LuaSourceContainer",
	"Constraint",
	"JointInstance",
	"Sound",
	"Highlight",
	"ForceField",
	"BillboardGui",
	"BodyMover",
}

-- How a hat sits on the body: by the attachment both sides share.
local function accessoryOffset(handle: BasePart, model: Model): (number?, CFrame)
	for _, mine in handle:GetChildren() do
		if mine:IsA("Attachment") then
			for index, name in ReplayLog.PARTS do
				local part = model:FindFirstChild(name)
				local theirs = part and part:FindFirstChild(mine.Name)
				if theirs and theirs:IsA("Attachment") then
					return index, theirs.CFrame * mine.CFrame:Inverse()
				end
			end
		end
	end
	return nil, CFrame.identity
end

local function duplicate(source: Model): Model?
	local wasArchivable = source.Archivable
	source.Archivable = true
	local ok, copy = pcall(function()
		return source:Clone()
	end)
	source.Archivable = wasArchivable
	return if ok then copy else nil
end

-- Copies a soldier; nil when the model is gone or not a full body.
function ReplayActor.new(source: Model, parent: Instance): Actor?
	local model = duplicate(source)
	if not model then
		return nil
	end
	local fixed: { Fixed } = {}
	-- Read the gun's welds before the joints go.
	local gun = model:FindFirstChild("WorldGun")
	local gunRoot = gun and gun:FindFirstChild("GunRoot")
	if gun then
		for _, part in gun:GetChildren() do
			local weld = part:FindFirstChildOfClass("Weld")
			if part:IsA("BasePart") and part ~= gunRoot and weld then
				table.insert(fixed, { part = part, follows = ReplayLog.GUN, offset = weld.C0 })
			end
		end
	end
	local gear = model:FindFirstChild("Gear")
	for _, part in if gear then gear:GetChildren() else {} do
		local weld = part:FindFirstChildOfClass("Weld")
		local limb = weld and weld.Part0
		local follows = limb and table.find(ReplayLog.PARTS, limb.Name)
		if part:IsA("BasePart") and weld and follows then
			table.insert(fixed, { part = part, follows = follows, offset = weld.C0 })
		end
	end
	for _, accessory in model:GetChildren() do
		local handle = if accessory:IsA("Accessory") then accessory:FindFirstChild("Handle") else nil
		if handle and handle:IsA("BasePart") then
			local follows, offset = accessoryOffset(handle, model)
			if follows then
				table.insert(fixed, { part = handle, follows = follows, offset = offset })
			else
				handle.Transparency = 1
			end
		end
	end
	for _, descendant in model:GetDescendants() do
		for _, class in STRIPPED do
			if descendant:IsA(class) then
				descendant:Destroy()
				break
			end
		end
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide, descendant.CanQuery, descendant.CanTouch = false, false, false
			descendant.LocalTransparencyModifier = 0
		end
	end
	-- The Humanoid stays (uniforms are drawn through it) but does nothing.
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.EvaluateStateMachine = false
		humanoid.BreakJointsOnDeath = false
		humanoid.RequiresNeck = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.Health = humanoid.MaxHealth
	end
	local actor: Actor =
		{ model = model, parts = {}, frames = {}, body = {}, fixed = fixed, bodyShown = true }
	for index, name in ReplayLog.PARTS do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			table.insert(actor.parts, part)
			actor.body[index] = #actor.parts
		end
	end
	for _, entry in fixed do
		table.insert(actor.parts, entry.part)
	end
	if not actor.body[1] then
		model:Destroy()
		return nil
	end
	model.Name = "Replay"
	model.Parent = parent
	return actor
end

-- Places the stand-in part-way between two recorded poses.
function ReplayActor.pose(actor: Actor, before: ReplayLog.Pose, after: ReplayLog.Pose, alpha: number)
	local count = 0
	for index in ReplayLog.PARTS do
		if actor.body[index] then
			count += 1
			actor.frames[count] = before[index]:Lerp(after[index], alpha)
		end
	end
	for _, entry in actor.fixed do
		count += 1
		actor.frames[count] = before[entry.follows]:Lerp(after[entry.follows], alpha) * entry.offset
	end
	workspace:BulkMoveTo(actor.parts, actor.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Shows or hides everything but the gun, for a camera pressed up against them.
function ReplayActor.showBody(actor: Actor, shown: boolean)
	if actor.bodyShown == shown then
		return
	end
	actor.bodyShown = shown
	local gun = actor.model:FindFirstChild("WorldGun")
	for _, descendant in actor.model:GetDescendants() do
		if gun and descendant:IsDescendantOf(gun) then
			continue
		end
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			descendant.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end

function ReplayActor.destroy(actor: Actor)
	actor.model:Destroy()
end

return ReplayActor
