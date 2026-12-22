--!strict
-- What happens to a body. Roblox's default breaks every joint on death, so
-- soldiers burst into loose blocks that dropped through the floor. Here the
-- ball sockets stay, and only the constraints that hold the pose are let go,
-- so a soldier folds up and lies where they fell.

local TargetRegistry = require(script.Parent.TargetRegistry)

local Ragdoll = {}

local FALL_PUSH = 6 -- studs/s, so a body tips over instead of standing dead

local function release(model: Model, root: BasePart)
	for _, joint in model:GetDescendants() do
		if joint:IsA("AnimationConstraint") then
			local limb = joint.Parent
			-- The root joint has no ball socket: letting it go would drop the hips.
			if limb and limb:FindFirstChildOfClass("BallSocketConstraint") then
				joint.Enabled = false
			end
		end
	end
	if root:IsDescendantOf(game) then
		root.AssemblyLinearVelocity -= root.CFrame.LookVector * FALL_PUSH
	end
end

function Ragdoll.start()
	local function watch(target: TargetRegistry.Target)
		target.humanoid.BreakJointsOnDeath = false
		target.humanoid.Died:Connect(function()
			release(target.model, target.root)
		end)
	end
	TargetRegistry.onRegistered(watch)
	for _, target in TargetRegistry.all() do
		watch(target)
	end
end

return Ragdoll
