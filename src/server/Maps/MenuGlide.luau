--!strict
-- How far each home-screen camera (MapKit.menuShot) may glide sideways before
-- it comes near anything the player can see: a wall, an awning, a lamp, a car.
-- Measured once the map is dressed and written on the shot as the attributes
-- GlideLeft and GlideRight, in studs; HomeScreen glides between the two.

local MenuGlide = {}

MenuGlide.REACH = 7 -- studs to each side at most
MenuGlide.FORWARD = 0.3 -- studs forward for each stud to the right
local STEP = 0.5
local CLEARANCE = 2.5 -- between the camera and anything visible

-- Where the camera is after gliding `along` studs (left is negative).
function MenuGlide.at(shot: CFrame, along: number): CFrame
	return shot * CFrame.new(along, 0, -MenuGlide.FORWARD * along)
end

local function clear(parts: { BasePart }, point: Vector3): boolean
	for _, part in parts do
		local offset = part.CFrame:PointToObjectSpace(point)
		local half = part.Size / 2
		local x = math.max(math.abs(offset.X) - half.X, 0)
		local y = math.max(math.abs(offset.Y) - half.Y, 0)
		local z = math.max(math.abs(offset.Z) - half.Z, 0)
		if x * x + y * y + z * z < CLEARANCE * CLEARANCE then
			return false
		end
	end
	return true
end

local function reachOf(parts: { BasePart }, shot: CFrame, side: number): number
	local reach = 0
	while reach < MenuGlide.REACH and clear(parts, MenuGlide.at(shot, side * (reach + STEP)).Position) do
		reach += STEP
	end
	return reach
end

function MenuGlide.measure(model: Instance)
	local folder = model:FindFirstChild("MenuShots")
	if not folder then
		return
	end
	local visible: { BasePart } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Transparency < 1 then
			table.insert(visible, item)
		end
	end
	for _, shot in folder:GetChildren() do
		if shot:IsA("BasePart") then
			local eye = shot.CFrame.Position
			local near: { BasePart } = {}
			for _, part in visible do
				if
					(part.CFrame.Position - eye).Magnitude
					< part.Size.Magnitude / 2 + MenuGlide.REACH * 1.1 + CLEARANCE
				then
					table.insert(near, part)
				end
			end
			shot:SetAttribute("GlideLeft", reachOf(near, shot.CFrame, -1))
			shot:SetAttribute("GlideRight", reachOf(near, shot.CFrame, 1))
		end
	end
end

return MenuGlide
