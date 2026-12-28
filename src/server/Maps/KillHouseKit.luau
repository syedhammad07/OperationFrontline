--!strict
-- The pieces the Kill House is put together from: training walls with doorways
-- and interior windows, lamps that are always on, crates, targets, lockers and
-- shelves. Coordinates are plain map studs. Everything solid carries the
-- attribute House, which tells StreetFronts and StreetDetail it is no street.

local CityKit = require(script.Parent.CityKit)
local MapKit = require(script.Parent.MapKit)

local KillHouseKit = {}

export type Finish = { read color: Color3, read material: Enum.Material }
export type GapKind = "Door" | "Open" | "Window"
export type Gap = {
	read at: number, -- the middle, along the wall
	read width: number,
	read kind: GapKind,
	read hung: boolean?, -- a doorway with a door in it (MapDoors)
}

local THICK = 0.8
local DOOR_HEAD = 8
local SILL, WINDOW_HEAD = 3.2, 7.6
KillHouseKit.STOREY = 11 -- height of the inside walls
local JAMB = 0.35
-- Lamps overlap in every room; any brighter and faces wash out to white on
-- phones, where Roblox draws light without shading.
local LAMP_LEVEL = 0.7
local LIP = 0.06 -- how far a frame reaches into its opening, so it never shares a face with the wall
local KICK = 0.6
local STEEL = Color3.fromRGB(74, 80, 86)
local DARK = Color3.fromRGB(38, 41, 45)
local GLASS = Color3.fromRGB(176, 206, 216)
local LAMP = Color3.fromRGB(255, 244, 224)
local PLANK = Color3.fromRGB(150, 112, 72)
local BATTEN = Color3.fromRGB(112, 80, 50)

KillHouseKit.BLOCK =
	table.freeze({ color = Color3.fromRGB(142, 146, 148), material = Enum.Material.Concrete })
KillHouseKit.PLY = table.freeze({ color = Color3.fromRGB(178, 142, 98), material = Enum.Material.WoodPlanks })
KillHouseKit.PLATE = table.freeze({ color = Color3.fromRGB(96, 104, 110), material = Enum.Material.Metal })
KillHouseKit.BRICKS = table.freeze({ color = Color3.fromRGB(138, 96, 80), material = Enum.Material.Brick })

local function folder(map: Instance, name: string): Instance
	local found = map:FindFirstChild(name)
	if found then
		return found
	end
	local made = Instance.new("Folder")
	made.Name = name
	made.Parent = map
	return made
end

-- A room bots may visit.
function KillHouseKit.room(map: Instance, position: Vector3)
	local mark = Instance.new("Vector3Value")
	mark.Name = "Room"
	mark.Value = position
	mark.Parent = folder(map, "Rooms")
end

local function pane(map: Instance, a: Vector3, b: Vector3)
	local glass = MapKit.box(folder(map, "Glass"), "Pane", a, b, GLASS, Enum.Material.Glass)
	glass.Transparency = 0.6
	glass.CanCollide = false
	glass.CastShadow = false
	glass:AddTag("Pane") -- Shared/Combat/GlassCast.TAG
end

-- Where MapDoors hangs a door once the ground has been surveyed.
local function hang(map: Instance, middle: Vector3, facing: Vector3, width: number)
	local mark = Instance.new("CFrameValue")
	mark.Name = "Doorway"
	mark.Value = CFrame.lookAt(middle, middle + facing)
	mark:SetAttribute("Width", width)
	mark:SetAttribute("Height", DOOR_HEAD - LIP)
	mark.Parent = folder(map, "Doorways")
end

-- A wall along x (`alongX`, standing at z = `fixed`) or along z (at x = `fixed`).
function KillHouseKit.wall(
	map: Instance,
	alongX: boolean,
	fixed: number,
	from: number,
	to: number,
	finish: Finish,
	gaps: { Gap }?,
	base: number?,
	height: number?
)
	local y0 = base or 0
	local top = y0 + (height or KillHouseKit.STOREY)
	local function point(along: number, y: number, side: number): Vector3
		return if alongX then Vector3.new(along, y, fixed + side) else Vector3.new(fixed + side, y, along)
	end
	local function piece(name: string, a: number, b: number, low: number, high: number, depth: number): Part?
		if b - a < 0.05 or high - low < 0.05 then
			return nil
		end
		local trim = name ~= "KillWall"
		return MapKit.box(
			map,
			name,
			point(a, low, -depth / 2),
			point(b, high, depth / 2),
			if trim then STEEL else finish.color,
			if trim then Enum.Material.Metal else finish.material
		)
	end
	local function trim(name: string, a: number, b: number, low: number, high: number)
		local part = piece(name, a, b, low, high, THICK + 0.2)
		if part then
			CityKit.decor(part)
		end
	end
	local function solid(a: number, b: number)
		piece("KillWall", a, b, y0, top, THICK)
		if y0 == 0 then
			trim("KickPlate", a, b, 0, KICK)
		end
	end
	local sorted: { Gap } = table.clone(gaps or {})
	table.sort(sorted, function(a: Gap, b: Gap)
		return a.at < b.at
	end)
	local cursor = from
	for _, gap in sorted do
		local a, b = math.max(gap.at - gap.width / 2, from), math.min(gap.at + gap.width / 2, to)
		solid(cursor, a)
		cursor = b
		if gap.kind == "Open" then
			continue
		end
		local head = y0 + (if gap.kind == "Door" then DOOR_HEAD else WINDOW_HEAD)
		piece("KillWall", a, b, head, top, THICK)
		trim("DoorHead", a - JAMB, b + JAMB, head - LIP, head + JAMB)
		local foot = if gap.kind == "Door" then y0 else y0 + SILL
		trim("DoorJamb", a - JAMB, a + LIP, foot, head - LIP)
		trim("DoorJamb", b - LIP, b + JAMB, foot, head - LIP)
		if gap.kind == "Window" then
			piece("KillWall", a, b, y0, foot, THICK)
			trim("WindowSill", a - JAMB, b + JAMB, foot - 0.25, foot + LIP)
			pane(map, point(a, foot, -0.1), point(b, head, 0.1))
		elseif gap.hung then
			hang(
				map,
				point((a + b) / 2, y0, 0),
				if alongX then Vector3.zAxis else Vector3.xAxis,
				b - a - LIP * 2
			)
		end
	end
	solid(cursor, to)
end

-- A strip light that never goes out, at `position`: fixed to a ceiling, or on
-- two rods from one at the height `hungFrom`.
function KillHouseKit.strip(
	map: Instance,
	position: Vector3,
	alongX: boolean,
	range: number,
	brightness: number,
	hungFrom: number?
)
	local size = if alongX then Vector3.new(6, 0.35, 0.9) else Vector3.new(0.9, 0.35, 6)
	CityKit.detail(map, "StripHousing", size, CFrame.new(position), DARK, Enum.Material.Metal)
	local glow = size - Vector3.new(0.3, 0.2, 0.3)
	local tube = CityKit.detail(
		map,
		"StripLight",
		glow,
		CFrame.new(position - Vector3.new(0, 0.15, 0)),
		LAMP,
		Enum.Material.Neon
	)
	local light = Instance.new("PointLight")
	light.Color = LAMP
	light.Range = range
	light.Brightness = brightness * LAMP_LEVEL
	light.Shadows = false
	light.Parent = tube
	if not hungFrom then
		return
	end
	local low = position.Y + size.Y / 2
	for _, end_ in { -2.4, 2.4 } do
		local out = if alongX then Vector3.new(end_, 0, 0) else Vector3.new(0, 0, end_)
		CityKit.detail(
			map,
			"StripRod",
			Vector3.new(0.09, hungFrom - low, 0.09),
			CFrame.new(position.X, (low + hungFrom) / 2, position.Z) + out,
			DARK,
			Enum.Material.Metal
		)
	end
end

-- A wooden crate to hide behind until somebody shoots it to pieces.
function KillHouseKit.crate(map: Instance, base: Vector3, size: number, yaw: number?)
	local crate = Instance.new("Model")
	crate.Name = "WoodCrate"
	crate.Parent = map
	local place = CFrame.new(base + Vector3.new(0, size / 2, 0)) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	MapKit.part(crate, "Crate", Vector3.new(size, size, size), place, PLANK, Enum.Material.WoodPlanks)
	local wide, edge = size + 0.16, 0.42
	for _, up in { -1, 1 } do
		CityKit.detail(
			crate,
			"CrateBatten",
			Vector3.new(wide, edge, wide),
			place * CFrame.new(0, up * (size - edge) / 2, 0),
			BATTEN,
			Enum.Material.Wood
		)
	end
	for _, corner in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
		local out = (size - edge) / 2 + 0.05
		CityKit.detail(
			crate,
			"CrateBatten",
			Vector3.new(edge, size - 2 * edge, edge),
			place * CFrame.new(corner[1] * out, 0, corner[2] * out),
			BATTEN,
			Enum.Material.Wood
		)
	end
end

-- A plywood man to shoot at, on a steel foot.
function KillHouseKit.target(map: Instance, base: Vector3, yaw: number, hostile: boolean)
	local place = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw), 0)
	local color = if hostile then Color3.fromRGB(168, 58, 48) else Color3.fromRGB(62, 104, 138)
	local wood = Enum.Material.SmoothPlastic
	CityKit.detail(map, "TargetFoot", Vector3.new(1.8, 0.2, 1.4), place * CFrame.new(0, 0.1, 0), DARK)
	CityKit.detail(map, "TargetPost", Vector3.new(0.2, 1.6, 0.2), place * CFrame.new(0, 0.9, 0), DARK)
	CityKit.detail(map, "Target", Vector3.new(2, 2.9, 0.18), place * CFrame.new(0, 3.1, 0), color, wood)
	CityKit.detail(map, "TargetHead", Vector3.new(1, 1.1, 0.18), place * CFrame.new(0, 5.1, 0), color, wood)
end

local LABELS = { Color3.fromRGB(126, 60, 44), Color3.fromRGB(56, 88, 66), Color3.fromRGB(206, 196, 170) }

-- Glass bottles in a row, for target practice.
function KillHouseKit.bottles(map: Instance, from: Vector3, step: Vector3, count: number)
	for index = 0, count - 1 do
		local base = from + step * index
		local color = if index % 2 == 0 then Color3.fromRGB(58, 98, 66) else Color3.fromRGB(110, 72, 40)
		local body = CityKit.column(map, "Bottle", base, 0.9, 0.36, color, Enum.Material.Glass)
		body.Transparency = 0.15
		CityKit.decor(body)
	end
end

-- A steel shelf against a wall, with cartons; `out` points into the room.
function KillHouseKit.shelf(map: Instance, base: Vector3, out: Vector3, width: number)
	local place = CFrame.lookAt(base, base + out)
	for _, side in { -1, 1 } do
		MapKit.part(
			map,
			"ShelfEnd",
			Vector3.new(0.2, 7, 1.8),
			place * CFrame.new(side * width / 2, 3.5, 0),
			STEEL,
			Enum.Material.Metal
		)
	end
	for level = 0, 2 do
		local y = 0.7 + level * 2.4
		local board = CityKit.detail(
			map,
			"ShelfBoard",
			Vector3.new(width, 0.15, 1.8),
			place * CFrame.new(0, y, 0),
			STEEL,
			Enum.Material.Metal
		)
		board.CastShadow = true
		for slot = 0, math.floor(width / 2) - 1 do
			if (slot + level) % 3 ~= 2 then
				local high = 1.1 + (slot + level) % 2 * 0.5
				CityKit.detail(
					map,
					"Box",
					Vector3.new(1.5, high, 1.3),
					place * CFrame.new(-width / 2 + 1.1 + slot * 2, y + 0.08 + high / 2, 0),
					Color3.fromRGB(172, 140, 104),
					Enum.Material.Cardboard
				)
			end
		end
	end
end

-- A row of lockers; `out` points into the room.
function KillHouseKit.lockers(map: Instance, base: Vector3, out: Vector3, count: number, color: Color3)
	local place = CFrame.lookAt(base, base + out)
	local width = count * 2
	MapKit.part(
		map,
		"Lockers",
		Vector3.new(width, 6.6, 1.6),
		place * CFrame.new(0, 3.3, 0),
		color,
		Enum.Material.Metal
	)
	for index = 0, count - 1 do
		local x = -width / 2 + 1 + index * 2
		local face = place * CFrame.new(x, 3.3, -0.83)
		CityKit.detail(
			map,
			"LockerDoor",
			Vector3.new(1.8, 6.2, 0.08),
			face,
			color:Lerp(Color3.new(1, 1, 1), 0.12),
			Enum.Material.Metal
		)
		CityKit.detail(
			map,
			"LockerVent",
			Vector3.new(1.1, 0.5, 0.1),
			face * CFrame.new(0, 2.2, -0.02),
			DARK,
			Enum.Material.Metal
		)
		CityKit.detail(
			map,
			"LockerHandle",
			Vector3.new(0.12, 0.7, 0.16),
			face * CFrame.new(0.6, 0, -0.05),
			DARK,
			Enum.Material.Metal
		)
	end
end

-- A trestle table; long side along x unless turned.
function KillHouseKit.bench(map: Instance, base: Vector3, length: number, yaw: number?)
	local place = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	local size = Vector3.new(length, 0.3, 2.6)
	MapKit.part(map, "BenchTop", size, place * CFrame.new(0, 3, 0), PLANK, Enum.Material.WoodPlanks)
	for _, side in { -1, 1 } do
		MapKit.part(
			map,
			"BenchLeg",
			Vector3.new(0.3, 2.85, 2.2),
			place * CFrame.new(side * (length / 2 - 0.7), 1.42, 0),
			STEEL,
			Enum.Material.Metal
		)
	end
end

-- A painted number or word on a wall.
function KillHouseKit.label(map: Instance, position: Vector3, facing: Vector3, text: string, color: Color3?)
	local place = CFrame.lookAt(position, position + facing)
	CityKit.sign(
		map,
		place,
		Vector2.new(math.max(2.4, #text * 1.05), 1.9),
		{ text = text },
		{ bg = DARK, fg = color or LABELS[3] },
		Enum.Font.GothamBlack,
		false
	)
end

return KillHouseKit
