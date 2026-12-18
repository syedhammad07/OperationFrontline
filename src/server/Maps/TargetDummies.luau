--!strict
-- R15 practice dummies for the test range: three standing in front of the
-- 25, 50 and 100-stud boards, and one strafing at sprint speed at 50 studs so
-- lag compensation is exercised. Built from a blank HumanoidDescription (the
-- default grey R15 body), so no outside assets. They respawn after a kill.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TargetRegistry = require(script.Parent.Parent.Services.TargetRegistry)

local TargetDummies = {}

type Spec = { name: string, position: Vector3, strafe: number? }

-- Along -Z at x = 5, beside the target boards (x = 15) built by TestRange.
local SPECS: { Spec } = {
	{ name = "Dummy25", position = Vector3.new(5, 3, -25) },
	{ name = "Dummy50", position = Vector3.new(5, 3, -50) },
	{ name = "Dummy100", position = Vector3.new(5, 3, -100) },
	{ name = "StrafingDummy50", position = Vector3.new(-10, 3, -50), strafe = 12 },
}
local STRAFE_SPEED = 22 -- studs/s, the GDD sprint speed
local RESPAWN_SECONDS = 3

local function facingShooter(position: Vector3): CFrame
	return CFrame.lookAt(position, Vector3.new(position.X, position.Y, 0))
end

local function build(spec: Spec, folder: Folder): Model
	local model = Players:CreateHumanoidModelFromDescriptionAsync(
		Instance.new("HumanoidDescription"),
		Enum.HumanoidRigType.R15
	)
	model.Name = spec.name
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	root.Anchored = true -- moved by script, never by physics
	model:PivotTo(facingShooter(spec.position))
	model.Parent = folder
	return model
end

local trySpawn: (Spec, Folder) -> ()

local function spawnDummy(spec: Spec, folder: Folder)
	local model = build(spec, folder)
	local target = TargetRegistry.register(model, nil)
	if not target then
		return
	end
	local strafe = spec.strafe
	local moveConnection: RBXScriptConnection? = nil
	if strafe then
		local startedAt = os.clock()
		moveConnection = RunService.Heartbeat:Connect(function()
			-- Triangle wave: constant speed from one end to the other.
			local period = 4 * strafe / STRAFE_SPEED
			local phase = ((os.clock() - startedAt) % period) / period
			local offset = strafe * (if phase < 0.5 then 4 * phase - 1 else 3 - 4 * phase)
			model:PivotTo(facingShooter(spec.position + Vector3.new(offset, 0, 0)))
		end)
	end
	target.humanoid.Died:Connect(function()
		if moveConnection then
			moveConnection:Disconnect()
		end
		task.delay(RESPAWN_SECONDS, function()
			model:Destroy()
			trySpawn(spec, folder)
		end)
	end)
end

-- Building a dummy calls a Roblox web API that can fail; retry instead of
-- losing that dummy for the rest of the session (review L4).
function trySpawn(spec: Spec, folder: Folder)
	local ok, message = pcall(spawnDummy, spec, folder)
	if not ok then
		warn(`[TargetDummies] spawn failed, retrying in {RESPAWN_SECONDS} s: {message}`)
		task.delay(RESPAWN_SECONDS, trySpawn, spec, folder)
	end
end

function TargetDummies.build()
	local folder = Instance.new("Folder")
	folder.Name = "Dummies"
	folder.Parent = Workspace
	for _, spec in SPECS do
		task.spawn(trySpawn, spec, folder)
	end
end

return TargetDummies
