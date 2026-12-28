--!strict
-- Hangs doors in the doorways a map marked for them (KillHouseKit.hang). Done
-- after the ground has been surveyed, so spawns, zones and the tests see open
-- doorways, as bots do: a door never closes a way, it only hides what is
-- behind it. The part made here is the invisible collider; each client draws
-- and swings the leaf itself (Effects/Doors), which looks smooth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local MapDoors = {}

MapDoors.TAG = "Door"
MapDoors.OPEN = "Open" -- attribute: 0 shut, 1 or -1 for the way it stands open
MapDoors.HEALTH = 260
local MARKS = "Doorways"
local THICK, GAP = 0.35, 0.08

-- Returns how many doors were hung.
function MapDoors.hang(map: Instance): number
	local marks = map:FindFirstChild(MARKS)
	if not marks then
		return 0
	end
	local folder = Instance.new("Folder")
	folder.Name = "Doors"
	local count = 0
	for _, mark in marks:GetChildren() do
		if not mark:IsA("CFrameValue") then
			continue
		end
		local width = (mark:GetAttribute("Width") :: number?) or 5
		local height = (mark:GetAttribute("Height") :: number?) or 8
		local door = Instance.new("Part")
		door.Name = "Door"
		door.Anchored = true
		door.Size = Vector3.new(width - GAP * 2, height - GAP, THICK)
		door.CFrame = mark.Value * CFrame.new(0, (height - GAP) / 2, 0)
		door.Material = Enum.Material.Metal
		door.Color = Color3.fromRGB(92, 100, 106)
		door.Transparency = 1
		door:SetAttribute(MapDoors.OPEN, 0)
		door:SetAttribute("Health", MapDoors.HEALTH)
		door:SetAttribute(GlassCast.KIND, "Door")
		door:SetAttribute("House", true)
		local pass = Instance.new("PathfindingModifier")
		pass.PassThrough = true -- bots walk through and the door gives way (DoorService)
		pass.Parent = door
		door:AddTag(MapDoors.TAG)
		door:AddTag(GlassCast.SOLID_TAG)
		door.Parent = folder
		count += 1
	end
	marks:Destroy()
	folder.Parent = map
	return count
end

return MapDoors
