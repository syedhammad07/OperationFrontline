--!strict
-- Parked vehicles: a car, a wreck and a delivery van. The meshes come from
-- assets/Props.rbxm; what their textures only hinted at (lamps, number plates,
-- bumper strips, handles) is real parts here, so it stays sharp up close.
-- Trim is decoration: it never collides, stops a bullet or casts a shadow.

local CityKit = require(script.Parent.CityKit)
local MapKit = require(script.Parent.MapKit)

local Vehicles = {}

local CAR_SIZE = Vector3.new(7.5, 5, 17) -- the grey-box stand-in
-- Muted, because anything brighter blooms white in low sun.
local CAR_PAINTS = table.freeze({
	Color3.fromRGB(112, 40, 36),
	Color3.fromRGB(48, 76, 104),
	Color3.fromRGB(140, 140, 134),
	Color3.fromRGB(54, 58, 62),
	Color3.fromRGB(62, 88, 70),
	Color3.fromRGB(150, 122, 74),
})
local CAR_GLASS = Color3.fromRGB(30, 38, 46)

local DARK = Color3.fromRGB(30, 30, 32)
local CHROME = Color3.fromRGB(168, 172, 176)
local SMOOTH, METAL = Enum.Material.SmoothPlastic, Enum.Material.Metal

-- Trim in the car's own space, front towards -Z. A piece off the middle is
-- there on both sides.
type CarTrim = { name: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material? }
local CAR_TRIM: { CarTrim } = {
	{ name = "Grille", size = Vector3.new(5.6, 0.7, 0.3), at = Vector3.new(0, 2.5, -8.27), color = DARK },
	{
		name = "GrilleBar",
		size = Vector3.new(2.5, 0.08, 0.1),
		at = Vector3.new(0, 2.5, -8.43),
		color = CHROME,
		material = METAL,
	},
	{
		name = "Headlamp",
		size = Vector3.new(1.3, 0.55, 0.3),
		at = Vector3.new(2, 2.5, -8.3),
		color = Color3.fromRGB(214, 216, 208),
		material = Enum.Material.Glass,
	},
	{
		name = "Indicator",
		size = Vector3.new(0.4, 0.55, 0.3),
		at = Vector3.new(2.85, 2.5, -8.2),
		color = Color3.fromRGB(196, 112, 38),
	},
	{
		name = "TailLamp",
		size = Vector3.new(1.5, 0.55, 0.3),
		at = Vector3.new(2.4, 2.75, 8.42),
		color = Color3.fromRGB(140, 28, 26),
	},
	{
		name = "ReverseLamp",
		size = Vector3.new(0.4, 0.4, 0.3),
		at = Vector3.new(1.4, 2.75, 8.44),
		color = Color3.fromRGB(206, 206, 200),
	},
	{
		name = "BumperStrip",
		size = Vector3.new(5.8, 0.3, 0.3),
		at = Vector3.new(0, 1.8, -8.64),
		color = DARK,
	},
	{ name = "BumperStrip", size = Vector3.new(5.8, 0.3, 0.3), at = Vector3.new(0, 1.8, 8.62), color = DARK },
	{ name = "SideStrip", size = Vector3.new(0.12, 0.16, 9.4), at = Vector3.new(3.25, 2.1, 0), color = DARK },
	{
		name = "DoorHandle",
		size = Vector3.new(0.12, 0.14, 0.6),
		at = Vector3.new(3.24, 2.95, 0.9),
		color = CHROME,
		material = METAL,
	},
	{
		name = "DoorHandle",
		size = Vector3.new(0.12, 0.14, 0.6),
		at = Vector3.new(3.24, 2.95, 4.2),
		color = CHROME,
		material = METAL,
	},
}

-- Number plates, front and rear: a letter pair and digits picked by where the
-- car stands, so no two in a street are the same.
local PLATE_SIZE = Vector2.new(1.9, 0.5)
local PLATES = {
	{ at = CFrame.new(0, 1.35, -8.66), bg = Color3.fromRGB(222, 222, 214) },
	{ at = CFrame.new(0, 2.32, 8.62) * CFrame.Angles(0, math.pi, 0), bg = Color3.fromRGB(214, 190, 92) },
}
local PLATE_INK = Color3.fromRGB(28, 28, 30)
local LETTERS = "ABCDEFGHJKLMNPRSTUVWXYZ"

local function plateText(base: Vector3): string
	local seed = math.floor(math.abs(base.X * 31 + base.Z * 17))
	local first, second = seed % #LETTERS + 1, math.floor(seed / 7) % #LETTERS + 1
	return `{string.sub(LETTERS, first, first)}{string.sub(LETTERS, second, second)} {1000 + seed * 37 % 9000}`
end

-- Takes the photo texture off a mesh, so that its plain colour shows.
local function strip(part: BasePart)
	for _, child in part:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
end

-- The car mesh in smooth paint: its texture was blurry until fully loaded, and
-- stayed so on weak devices. The wheels keep theirs.
local function paintCar(car: Model, place: CFrame, paint: Color3)
	local parts: { BasePart } = {}
	for _, item in car:GetChildren() do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	table.sort(parts, function(a: BasePart, b: BasePart): boolean
		return a.CFrame.Y < b.CFrame.Y
	end)
	local body, glass = parts[2], parts[3] -- wheels, body, windows
	if not body or not glass then
		return
	end
	strip(body)
	strip(glass)
	body.Material = Enum.Material.SmoothPlastic
	body.Color = paint
	body.Reflectance = 0.06
	body:SetAttribute("Surface", "Metal") -- what a bullet hitting it sounds like
	glass.Material = Enum.Material.Glass
	glass.Color = CAR_GLASS
	glass.Transparency = 0.15
	glass.Reflectance = 0.1
	for _, trim in CAR_TRIM do
		for _, side in if trim.at.X == 0 then { 1 } else { -1, 1 } do
			local at = CFrame.new(trim.at.X * side, trim.at.Y, trim.at.Z)
			CityKit.detail(car, trim.name, trim.size, place * at, trim.color, trim.material or SMOOTH)
		end
	end
	local text: CityKit.SignText = { text = plateText(place.Position) }
	for _, plate in PLATES do
		local board = CityKit.sign(
			car,
			place * plate.at,
			PLATE_SIZE,
			text,
			{ bg = plate.bg, fg = PLATE_INK },
			Enum.Font.GothamBold,
			false
		)
		board.Name = "NumberPlate"
	end
end

-- A parked car, painted `paint` or a colour picked by where it stands. If props
-- are not loaded, a grey-box block of about the same size.
function Vehicles.car(parent: Instance, base: Vector3, yaw: number?, paint: Color3?)
	local car = MapKit.prop(parent, "CarArti", base, yaw)
	if not car then
		MapKit.cover(parent, "Car", base, CAR_SIZE, MapKit.METAL, yaw)
		return
	end
	local pick = math.floor(math.abs(base.X * 7 + base.Z * 13)) % #CAR_PAINTS + 1
	paintCar(car, CFrame.new(base) * CFrame.Angles(0, math.rad(yaw or 0), 0), paint or CAR_PAINTS[pick])
end

-- A wreck, which keeps its own texture.
function Vehicles.wreck(parent: Instance, base: Vector3, yaw: number?)
	MapKit.propCover(parent, "WreckedCar", base, yaw, nil, CAR_SIZE, MapKit.METAL)
end

local VAN_DOOR = Color3.fromRGB(176, 184, 184)
local VAN_SEAM = Color3.fromRGB(120, 128, 130)
local VAN_SEAMS = 4
local VAN_DOOR_THIN = 0.1 -- studs; nothing else on the van is this thin

-- A delivery van. Its texture is clean but for the roller door, a thin part of
-- its own, which gets plain paint and a few seams instead of its blurry picture.
function Vehicles.van(parent: Instance, base: Vector3, yaw: number?)
	local van = MapKit.prop(parent, "BoxVan", base, yaw)
	if not van then
		MapKit.cover(parent, "Van", base, CAR_SIZE, MapKit.METAL, yaw)
		return
	end
	local door: BasePart? = nil
	for _, item in van:GetDescendants() do
		if item:IsA("BasePart") and item.Size.Z < VAN_DOOR_THIN then
			door = item
		end
	end
	if not door then
		return
	end
	for _, child in door:GetChildren() do
		child:Destroy()
	end
	local width, height = door.Size.X, door.Size.Y
	door.Transparency = 0
	door.Color = VAN_DOOR
	door.Material = Enum.Material.SmoothPlastic
	for index = 1, VAN_SEAMS do
		local y = (index / (VAN_SEAMS + 1) - 0.5) * height
		local seam = MapKit.part(
			van,
			"VanSeam",
			Vector3.new(width, 0.08, 0.14),
			door.CFrame * CFrame.new(0, y, 0),
			VAN_SEAM,
			Enum.Material.SmoothPlastic
		)
		CityKit.decor(seam)
	end
end

return Vehicles
