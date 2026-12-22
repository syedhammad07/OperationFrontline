--!strict
-- The third-person view (Settings > Display > View). Roblox's own camera
-- stays in locked first person, which keeps the mouse locked and the body
-- turned to face the aim; this module then moves the finished view back and
-- over the right shoulder. Aiming down sights slides it back into the eyes,
-- so sights and scopes work the same in both views.
--
-- Bullets still leave from the eyes, where the server expects them. aim()
-- turns them towards whatever the crosshair covers from the shoulder.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CameraClearance = require(script.Parent.CameraClearance)
local HitCast = require(game:GetService("ReplicatedStorage").Shared.Combat.HitCast)

local ThirdPerson = {}

local OFFSET = Vector3.new(2, 0.6, 8) -- right, up and back from the eyes
local RETURN_SPEED = 10 -- how fast the camera backs off after a wall, per second
local BODY_HIDDEN_BELOW = 0.35 -- share of the offset at which the body disappears
local AIM_RANGE = 2000
local AIM_CLEARANCE = 3 -- studs past the eyes: nearer things are beside the player, not ahead

local enabled = false
local eye = CFrame.new()
local view = CFrame.new()
local reach = 0 -- share of OFFSET in use, 0..1
local bodyShown = false

-- Roblox hides the body in first person (it sets LocalTransparencyModifier);
-- shown again here, and put back when the view returns to the eyes.
local function showBody(character: Model, shown: boolean)
	if not shown and not bodyShown then
		return
	end
	bodyShown = shown
	local modifier = if shown then 0 else 1
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.LocalTransparencyModifier ~= modifier then
			descendant.LocalTransparencyModifier = modifier
		end
	end
end

function ThirdPerson.setEnabled(value: boolean)
	enabled = value
end

-- True while the camera is behind the character (not while aiming).
function ThirdPerson.active(): boolean
	return enabled and bodyShown
end

-- Moves the finished first-person view to the shoulder. `ads` is 0..1.
function ThirdPerson.apply(firstPerson: CFrame, character: Model, ads: number, dt: number): CFrame
	eye = firstPerson
	view = firstPerson
	local wanted = if enabled then 1 - ads * ads * (3 - 2 * ads) else 0
	if wanted <= 0 then
		reach = 0
		showBody(character, false)
		return firstPerson
	end
	local offset = firstPerson:VectorToWorldSpace(OFFSET)
	local clear = CameraClearance.share(firstPerson.Position, offset)
	-- In at once when something is in the way, out gently once it is not.
	reach = math.min(wanted, clear, reach + (1 - reach) * (1 - math.exp(-RETURN_SPEED * dt)) + 0.01)
	showBody(character, reach >= BODY_HIDDEN_BELOW)
	view = firstPerson + offset * reach
	return view
end

-- Where a shot leaves from and points: the eyes, towards what the crosshair covers.
function ThirdPerson.aim(camera: Camera): CFrame
	if reach <= 0 or camera.CameraType == Enum.CameraType.Scriptable then
		return camera.CFrame
	end
	local look = view.LookVector
	-- Start level with the eyes, so nothing between camera and player counts.
	local start = view.Position + look * ((eye.Position - view.Position):Dot(look) + AIM_CLEARANCE)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances =
		{ Players.LocalPlayer.Character :: any, Workspace:FindFirstChild("ClientEffects") :: any }
	local hit = HitCast.cast(Workspace, start, look * AIM_RANGE, params) -- through windows
	local point = if hit then hit.Position else start + look * AIM_RANGE
	return CFrame.lookAt(eye.Position, point)
end

return ThirdPerson
