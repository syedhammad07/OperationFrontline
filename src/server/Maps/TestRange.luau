--!strict
-- The M1 grey-box test range, built from the data table below at server start
-- so it lives in source control. It is a test bench, not a play map: lanes and
-- props are sized to check each movement rule by eye.
-- Deviation from the GDD (maps live in ServerStorage and load per match): until
-- match flow exists in M3, the range is built straight into Workspace.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local TestRange = {}

type Block = {
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	kind: ("Part" | "Wedge" | "Truss")?,
	rotationY: number?, -- degrees
}

local CONCRETE = Color3.fromRGB(120, 120, 118)
local DARK = Color3.fromRGB(70, 72, 75)
local LANE = Color3.fromRGB(95, 110, 125)
local MARKER = Color3.fromRGB(235, 235, 230)
local MARKER_50 = Color3.fromRGB(200, 60, 50)
local TARGET = Color3.fromRGB(230, 225, 210)

local function block(name: string, size: Vector3, position: Vector3, color: Color3): Block
	return { name = name, size = size, position = position, color = color }
end

local function layout(): { Block }
	local blocks: { Block } = {
		block("Floor", Vector3.new(400, 2, 400), Vector3.new(0, -1, 0), CONCRETE),
		-- Sprint and slide lane along +Z, with a marker every 10 studs (red every 50).
		block("SprintLane", Vector3.new(10, 0.1, 160), Vector3.new(0, 0.05, 90), LANE),
		-- Jump boxes: jump height is 3.5 studs, so 2 and 3 clear and 4 and 5 do not.
		block("Jump2", Vector3.new(6, 2, 6), Vector3.new(-30, 1, 20), DARK),
		block("Jump3", Vector3.new(6, 3, 6), Vector3.new(-30, 1.5, 32), DARK),
		block("Jump4", Vector3.new(6, 4, 6), Vector3.new(-30, 2, 44), DARK),
		block("Jump5", Vector3.new(6, 5, 6), Vector3.new(-30, 2.5, 56), DARK),
		-- Landing tower: climb the truss, drop 20 studs to test the landing dip.
		block("Tower", Vector3.new(12, 20, 12), Vector3.new(30, 10, 30), DARK),
		{
			name = "TowerTruss",
			size = Vector3.new(2, 20, 2),
			position = Vector3.new(30, 10, 23),
			color = MARKER,
			kind = "Truss",
		},
		-- Slope for sliding downhill.
		{
			name = "Ramp",
			size = Vector3.new(10, 6, 24),
			position = Vector3.new(30, 3, 60),
			color = DARK,
			kind = "Wedge",
			rotationY = 180,
		},
		-- Cover: full walls and waist-high walls at mid distances.
		block("WallA", Vector3.new(12, 7, 1), Vector3.new(-20, 3.5, -30), DARK),
		block("WallB", Vector3.new(12, 7, 1), Vector3.new(20, 3.5, -45), DARK),
		block("LowCoverA", Vector3.new(8, 3, 1), Vector3.new(0, 1.5, -20), DARK),
		block("LowCoverB", Vector3.new(8, 3, 1), Vector3.new(-12, 1.5, -60), DARK),
	}

	for z = 10, 160, 10 do
		local color = if z % 50 == 0 then MARKER_50 else MARKER
		table.insert(blocks, block(`Marker{z}`, Vector3.new(10, 0.12, 0.4), Vector3.new(0, 0.06, z), color))
	end
	-- Target boards along -Z at the ranges M2 tests hit registration at.
	for _, distance in { 25, 50, 100, 150, 200 } do
		table.insert(
			blocks,
			block(`Target{distance}`, Vector3.new(4, 6, 0.5), Vector3.new(15, 3, -distance), TARGET)
		)
	end
	return blocks
end

local function makePart(spec: Block): BasePart
	local part: BasePart
	if spec.kind == "Wedge" then
		part = Instance.new("WedgePart")
	elseif spec.kind == "Truss" then
		part = Instance.new("TrussPart")
	else
		part = Instance.new("Part")
	end
	part.Name = spec.name
	part.Anchored = true
	part.Size = spec.size
	part.CFrame = CFrame.new(spec.position) * CFrame.Angles(0, math.rad(spec.rotationY or 0), 0)
	part.Color = spec.color
	part.Material = spec.material or Enum.Material.Concrete
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function setLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
end

function TestRange.build(): Folder
	assert(not Workspace:FindFirstChild("Map"), "a map is already loaded")
	local folder = Instance.new("Folder")
	folder.Name = "Map"
	for _, spec in layout() do
		makePart(spec).Parent = folder
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0 -- no spawn shield on the test range
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 0.5, 0)
	spawn.Color = LANE
	spawn.Parent = folder

	setLighting()
	folder.Parent = Workspace
	return folder
end

return TestRange
