--!strict
-- Two-bone reach: where the elbow goes, and how the upper arm and forearm
-- turn, so a hand lands on a target. Used to put both hands of a soldier on
-- their gun. (Roblox's IKControl stops at the character's ragdoll joint limits,
-- which left the front hand a stud short of the gun.)
--
-- Everything is in one space (the torso's). Each returned frame sits at the
-- top of its bone with -Y pointing down the bone and +Z on the elbow's side,
-- which is how Roblox arms hang at rest.

local ArmReach = {}

local MARGIN = 1e-3 -- never quite straight, so the elbow side stays defined

local function boneFrame(from: Vector3, to: Vector3, elbowSide: Vector3): CFrame
	local up = (from - to).Unit
	local back = (elbowSide - up * elbowSide:Dot(up)).Unit
	return CFrame.fromMatrix(from, up:Cross(back), up, back)
end

-- `pole` is the direction the elbow should bend towards. A target out of
-- reach is reached for with the arm straight.
function ArmReach.solve(
	shoulder: Vector3,
	target: Vector3,
	upperLength: number,
	lowerLength: number,
	pole: Vector3
): (CFrame, CFrame)
	local offset = target - shoulder
	local direction = if offset.Magnitude > MARGIN then offset.Unit else Vector3.new(0, -1, 0)
	local distance = math.clamp(
		offset.Magnitude,
		math.abs(upperLength - lowerLength) + MARGIN,
		upperLength + lowerLength - MARGIN
	)
	local side = pole - direction * pole:Dot(direction)
	if side.Magnitude < MARGIN then
		side = direction:Cross(Vector3.new(1, 0, 0)) -- pole along the arm: any side will do
	end
	side = side.Unit
	local along = (upperLength * upperLength + distance * distance - lowerLength * lowerLength)
		/ (2 * distance)
	local across = math.sqrt(math.max(0, upperLength * upperLength - along * along))
	local elbow = shoulder + direction * along + side * across
	local hand = shoulder + direction * distance
	return boneFrame(shoulder, elbow, side), boneFrame(elbow, hand, side)
end

-- The turn (about Z) that lines a bone up with -Y. Roblox's shoulder joint is
-- on the inner edge of the upper arm, so the line from shoulder to elbow leans
-- across the block; turning by this first makes solve()'s frames exact.
function ArmReach.straighten(bone: Vector3): CFrame
	return CFrame.Angles(0, 0, -math.pi / 2 - math.atan2(bone.Y, bone.X))
end

-- A grip the arm can reach: `target`, or that point slid along `axis` (a unit
-- vector, back towards the body) until it is `reach` from the shoulder.
function ArmReach.slide(shoulder: Vector3, target: Vector3, axis: Vector3, reach: number): Vector3
	local offset = target - shoulder
	local excess = offset:Dot(offset) - reach * reach
	if excess <= 0 then
		return target
	end
	local toward = -offset:Dot(axis)
	local root = toward * toward - excess
	local distance = if root > 0 then toward - math.sqrt(root) else toward
	return target + axis * math.max(0, distance)
end

return ArmReach
