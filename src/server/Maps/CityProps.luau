--!strict
-- City street furniture and landmarks (docs/CITY_MAPS_DESIGN.md): wires,
-- lantern strings, laundry, trees, palms, domes, minarets, arches,
-- rickshaws, stalls and the skyline beyond the boundary. Decoration follows
-- CityKit's rule: it never collides or stops a bullet.

local CityKit = require(script.Parent.CityKit)
local MapKit = require(script.Parent.MapKit)

local CityProps = {}

local detail = CityKit.detail
local pick = CityKit.pick

type Random = CityKit.Random
type Face = CityKit.Face

local function cylinder(
	parent: Instance,
	name: string,
	length: number,
	diameter: number,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local part = MapKit.part(parent, name, Vector3.new(length, diameter, diameter), cframe, color, material)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- A sagging cable between two points (three straight pieces).
function CityProps.wire(parent: Instance, a: Vector3, b: Vector3, sag: number, color: Color3?)
	local segments = 3
	local previous = a
	for step = 1, segments do
		local t = step / segments
		local point = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		local length = (point - previous).Magnitude
		if length > 0.05 then
			detail(
				parent,
				"Wire",
				Vector3.new(0.12, 0.12, length),
				CFrame.lookAt((previous + point) / 2, point),
				color or CityKit.WIRE,
				Enum.Material.SmoothPlastic
			)
		end
		previous = point
	end
end

-- A string of small lamps between two points; they glow at dusk and night
-- (no real lights, so a map can have many).
function CityProps.lanterns(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	count: number,
	sag: number,
	colors: { Color3 },
	rand: Random
)
	CityProps.wire(parent, a, b, sag)
	for index = 1, count do
		local t = index / (count + 1)
		local point = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t) + 0.6, 0)
		local bulb = CityKit.ball(parent, "Lantern", point, 0.9, pick(rand, colors), Enum.Material.Glass)
		CityKit.decor(bulb)
		bulb:SetAttribute("LampGlow", true)
	end
end

-- Washing hung on a line between two points.
function CityProps.laundry(parent: Instance, a: Vector3, b: Vector3, rand: Random)
	CityProps.wire(parent, a, b, 0.6, Color3.fromRGB(200, 200, 196))
	local colors = {
		Color3.fromRGB(196, 60, 52),
		Color3.fromRGB(240, 236, 226),
		Color3.fromRGB(52, 96, 160),
		Color3.fromRGB(230, 180, 60),
		Color3.fromRGB(70, 140, 90),
	}
	local pieces = rand(2, 4)
	local along = CFrame.lookAt(a, b)
	local turn = along - along.Position
	for index = 1, pieces do
		local t = (index - 0.3 + rand() * 0.6) / (pieces + 0.4)
		local point = a:Lerp(b, t) - Vector3.new(0, 0.6 * 4 * t * (1 - t) + 1, 0)
		detail(
			parent,
			"Laundry",
			Vector3.new(0.1, 2 + rand() * 0.8, 1.4 + rand()),
			CFrame.new(point) * turn,
			pick(rand, colors),
			Enum.Material.Leather
		)
	end
end

-- A tree: a solid trunk and two or three leafy crowns (foliage never stops
-- bullets).
function CityProps.tree(
	parent: Instance,
	base: Vector3,
	height: number,
	spread: number,
	rand: Random,
	leaves: Color3?
)
	CityKit.column(parent, "Trunk", base, height, 1.4, Color3.fromRGB(92, 72, 56), Enum.Material.Wood)
	local color = leaves or CityKit.LEAVES
	for index = 1, rand(2, 3) do
		local offset =
			Vector3.new((rand() - 0.5) * spread, height + (index - 1) * 1.5, (rand() - 0.5) * spread)
		local across = spread * (0.9 + rand() * 0.4)
		local crown = CityKit.shaped(
			parent,
			"Foliage",
			"Leaves",
			Vector3.new(across, across * 0.8, across),
			CFrame.new(base + offset) * CFrame.Angles(0, rand() * 6, 0),
			color,
			Enum.Material.LeafyGrass
		)
		crown:AddTag("ViewBlocker") -- the cameras keep out of it (CameraClearance)
	end
end

-- A palm: a leaning trunk and a crown of drooping fronds.
function CityProps.palm(parent: Instance, base: Vector3, height: number, rand: Random)
	local lean = CFrame.Angles(math.rad((rand() - 0.5) * 12), 0, math.rad((rand() - 0.5) * 12))
	cylinder(
		parent,
		"PalmTrunk",
		height,
		1,
		CFrame.new(base) * lean * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(120, 100, 76),
		Enum.Material.Wood
	)
	local crown = (CFrame.new(base) * lean * CFrame.new(0, height, 0)).Position
	for index = 1, 7 do
		local yaw = math.rad(index * (360 / 7) + rand() * 20)
		local tilt = math.rad(if index % 2 == 0 then 12 else -10)
		CityKit.shaped(
			parent,
			"Frond",
			"Frond",
			Vector3.new(2.2, 2.4, 6.2),
			CFrame.new(crown) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, -0.2, -3),
			Color3.fromRGB(108, 146, 76),
			Enum.Material.LeafyGrass
		)
	end
end

-- A dome sitting on `centre` (its widest ring), with a finial.
function CityProps.dome(parent: Instance, centre: Vector3, diameter: number, color: Color3, finial: Color3?)
	local gold = finial or Color3.fromRGB(214, 170, 70)
	CityKit.ball(parent, "Dome", centre, diameter, color, Enum.Material.Marble)
	local tip = centre + Vector3.new(0, diameter / 2, 0)
	CityKit.column(
		parent,
		"Finial",
		tip - Vector3.new(0, 0.4, 0),
		diameter * 0.18,
		0.35,
		gold,
		Enum.Material.Metal
	)
	CityKit.ball(
		parent,
		"FinialBall",
		tip + Vector3.new(0, diameter * 0.12, 0),
		0.8,
		gold,
		Enum.Material.Metal
	)
end

-- A minaret: square plinth, round shaft with two balconies, a small
-- pavilion and a dome on top.
function CityProps.minaret(
	parent: Instance,
	base: Vector3,
	height: number,
	diameter: number,
	color: Color3,
	trim: Color3
)
	local plinth = height * 0.14
	MapKit.part(
		parent,
		"MinaretPlinth",
		Vector3.new(diameter + 2, plinth, diameter + 2),
		CFrame.new(base + Vector3.new(0, plinth / 2, 0)),
		trim
	)
	local shaft = height * 0.68
	CityKit.column(
		parent,
		"MinaretShaft",
		base + Vector3.new(0, plinth, 0),
		shaft,
		diameter,
		color,
		Enum.Material.Brick
	)
	for _, level in { 0.55, 1 } do
		CityKit.column(
			parent,
			"MinaretBalcony",
			base + Vector3.new(0, plinth + shaft * level - 0.8, 0),
			0.8,
			diameter + 2,
			trim,
			Enum.Material.Marble
		)
	end
	local kiosk = height * 0.1
	CityKit.column(
		parent,
		"MinaretKiosk",
		base + Vector3.new(0, plinth + shaft, 0),
		kiosk,
		diameter * 0.85,
		trim,
		Enum.Material.Marble
	)
	CityProps.dome(parent, base + Vector3.new(0, plinth + shaft + kiosk, 0), diameter * 0.95, trim)
end

-- A wall with a pointed arch through it, standing on `centre` (the middle
-- of its base), turned `yaw` degrees; the opening is `width` wide, upright
-- to `spring` and pointed to `spring + rise`.
function CityProps.archway(
	parent: Instance,
	centre: Vector3,
	yaw: number,
	width: number,
	spring: number,
	rise: number,
	wallWidth: number,
	wallHeight: number,
	depth: number,
	color: Color3,
	material: Enum.Material?
)
	local frame = CFrame.new(centre) * CFrame.Angles(0, math.rad(yaw), 0)
	local side = (wallWidth - width) / 2
	for _, sign in if side > 0 then { -1, 1 } else {} do
		MapKit.part(
			parent,
			"ArchPier",
			Vector3.new(side, wallHeight, depth),
			frame * CFrame.new(sign * (width / 2 + side / 2), wallHeight / 2, 0),
			color,
			material
		)
	end
	local apex = spring + rise
	if wallHeight > apex then
		MapKit.part(
			parent,
			"ArchTop",
			Vector3.new(width, wallHeight - apex, depth),
			frame * CFrame.new(0, apex + (wallHeight - apex) / 2, 0),
			color,
			material
		)
	end
	-- The two spandrels between the springing line and the apex: wedges
	-- whose triangles stand in the wall's plane.
	for _, sign in { -1, 1 } do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "ArchSpandrel"
		wedge.Anchored = true
		wedge.Color = color
		wedge.Material = material or Enum.Material.Brick
		-- A WedgePart is solid along its bottom (-Y) and back (+Z), sloping
		-- from back-top to front-bottom. Turned upside down with its back
		-- at the pier, it fills the corner above the springing line.
		wedge.Size = Vector3.new(depth, rise, width / 2)
		local position = (frame * CFrame.new(sign * width / 4, spring + rise / 2, 0)).Position
		local toPier = frame.RightVector * sign
		local down = -frame.UpVector
		wedge.CFrame = CFrame.fromMatrix(position, down:Cross(toPier), down, toPier)
		wedge.Parent = parent
	end
end

-- A pitched roof over a building's footprint, its ridge along the longer side.
function CityProps.gable(
	parent: Instance,
	min: Vector2,
	max: Vector2,
	top: number,
	rise: number,
	color: Color3,
	material: Enum.Material
)
	local w, d = max.X - min.X, max.Y - min.Y
	local centre = Vector3.new((min.X + max.X) / 2, top + rise / 2, (min.Y + max.Y) / 2)
	local alongX = w >= d
	for _, side in { -1, 1 } do
		-- A WedgePart rises from its front (-Z) to its back (+Z).
		local offset = if alongX then Vector3.new(0, 0, side * d / 4) else Vector3.new(side * w / 4, 0, 0)
		local yaw = if alongX
			then (if side < 0 then 0 else math.pi)
			else (if side < 0 then math.pi / 2 else -math.pi / 2)
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Roof"
		wedge.Anchored = true
		wedge.Size = if alongX then Vector3.new(w, rise, d / 2) else Vector3.new(d, rise, w / 2)
		wedge.CFrame = CFrame.new(centre + offset) * CFrame.Angles(0, yaw, 0)
		wedge.Color = color
		wedge.Material = material
		wedge.TopSurface = Enum.SurfaceType.Smooth
		wedge.Parent = parent
	end
end

-- An auto-rickshaw (Lahore, Mumbai): solid body for cover, canopy and
-- wheels for show. Its nose points along -Z at yaw 0.
function CityProps.rickshaw(parent: Instance, base: Vector3, yaw: number, color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "Rickshaw"
	model.Parent = parent
	local frame = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw), 0)
	local black = Color3.fromRGB(28, 28, 30)
	MapKit.part(
		model,
		"Body",
		Vector3.new(4.4, 2.6, 6.4),
		frame * CFrame.new(0, 2.1, 0.4),
		color,
		Enum.Material.SmoothPlastic
	)
	MapKit.part(
		model,
		"Nose",
		Vector3.new(2.4, 2.8, 1.8),
		frame * CFrame.new(0, 2.4, -3.6),
		color,
		Enum.Material.SmoothPlastic
	)
	detail(
		model,
		"Canopy",
		Vector3.new(4.6, 0.4, 6.6),
		frame * CFrame.new(0, 5.7, 0.2),
		black,
		Enum.Material.Leather
	)
	detail(
		model,
		"CanopyBack",
		Vector3.new(4.6, 2.4, 0.3),
		frame * CFrame.new(0, 4.4, 3.4),
		black,
		Enum.Material.Leather
	)
	for _, x in { -2.1, 2.1 } do
		detail(
			model,
			"Pillar",
			Vector3.new(0.25, 2.4, 0.25),
			frame * CFrame.new(x, 4.3, -2.7),
			black,
			Enum.Material.Metal
		)
	end
	detail(
		model,
		"Seat",
		Vector3.new(4, 0.9, 2),
		frame * CFrame.new(0, 3.8, 2),
		Color3.fromRGB(150, 40, 36),
		Enum.Material.Leather
	)
	for _, spot in { Vector3.new(0, 0.9, -3.9), Vector3.new(-2.3, 0.9, 2.2), Vector3.new(2.3, 0.9, 2.2) } do
		local wheel =
			cylinder(model, "Wheel", 0.6, 1.8, frame * CFrame.new(spot), black, Enum.Material.SmoothPlastic)
		CityKit.decor(wheel)
	end
	local lamp = CityKit.ball(
		model,
		"Headlamp",
		(frame * CFrame.new(0, 3.2, -4.55)).Position,
		0.7,
		Color3.fromRGB(255, 240, 200),
		Enum.Material.Glass
	)
	CityKit.decor(lamp)
	lamp:SetAttribute("LampGlow", true)
	return model
end

-- A market stall: a solid counter (cover) under a canopy on two poles.
function CityProps.stall(
	parent: Instance,
	base: Vector3,
	yaw: number,
	canopy: Color3,
	goods: { Color3 },
	rand: Random
): Model
	local model = Instance.new("Model")
	model.Name = "Stall"
	model.Parent = parent
	local frame = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw), 0)
	MapKit.part(
		model,
		"Counter",
		Vector3.new(6, 3, 3),
		frame * CFrame.new(0, 1.5, 0),
		MapKit.WOOD,
		Enum.Material.WoodPlanks
	)
	detail(
		model,
		"Cloth",
		Vector3.new(6.2, 0.15, 3.2),
		frame * CFrame.new(0, 3.08, 0),
		canopy,
		Enum.Material.Leather
	)
	for index = 1, 3 do
		CityKit.shaped(
			model,
			"Produce",
			"Goods",
			Vector3.new(1.7, 0.8 + rand() * 0.4, 1.9),
			frame * CFrame.new(-2 + (index - 1) * 2, 3.4, 0),
			pick(rand, goods),
			Enum.Material.Plaster
		)
	end
	for _, x in { -2.9, 2.9 } do
		detail(
			model,
			"Pole",
			Vector3.new(0.3, 7.6, 0.3),
			frame * CFrame.new(x, 3.8, 1.4),
			MapKit.WOOD,
			Enum.Material.Wood
		)
	end
	detail(
		model,
		"Canopy",
		Vector3.new(7, 0.2, 4.6),
		frame * CFrame.new(0, 7.5, 0.2) * CFrame.Angles(math.rad(12), 0, 0),
		canopy,
		Enum.Material.Leather
	)
	return model
end

-- A charpai (rope bed), the seat outside every tea stall: low cover.
function CityProps.charpai(parent: Instance, base: Vector3, yaw: number)
	local frame = CFrame.new(base) * CFrame.Angles(0, math.rad(yaw), 0)
	MapKit.part(
		parent,
		"Charpai",
		Vector3.new(3, 0.5, 6),
		frame * CFrame.new(0, 1.6, 0),
		Color3.fromRGB(196, 170, 120),
		Enum.Material.Leather
	)
	for _, x in { -1.3, 1.3 } do
		detail(
			parent,
			"CharpaiLegs",
			Vector3.new(0.35, 1.4, 5.6),
			frame * CFrame.new(x, 0.7, 0),
			MapKit.WOOD,
			Enum.Material.Wood
		)
	end
end

-- Dashes along a road from `a` to `b` (both on the road surface).
function CityProps.dashes(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	every: number,
	length: number,
	color: Color3
)
	local distance = (b - a).Magnitude
	local direction = (b - a).Unit
	local travelled = every / 2
	while travelled < distance do
		local point = a + direction * travelled + Vector3.new(0, 0.03, 0)
		detail(
			parent,
			"RoadMark",
			Vector3.new(0.5, 0.06, length),
			CFrame.lookAt(point, point + direction),
			color,
			Enum.Material.SmoothPlastic
		)
		travelled += every
	end
end

-- Cheap city blocks beyond the boundary, so the horizon is a city: two
-- rows a side (the far row taller), with lit window strips facing in.
function CityProps.skyline(
	parent: Instance,
	half: Vector2,
	seed: number,
	colors: { Color3 },
	material: Enum.Material,
	heights: NumberRange,
	skip: { Face }?,
	opening: { face: Face, half: number }? -- leave a gap this wide each side of centre
): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Skyline"
	folder.Parent = parent
	local rand = CityKit.random(seed)
	local skipped: { [string]: boolean } = {}
	for _, face in skip or {} do
		skipped[face] = true
	end
	local sides: { { face: Face, inward: Vector3, along: Vector3, offset: number, extent: number } } = {
		{
			face = "N",
			inward = Vector3.new(0, 0, -1),
			along = Vector3.new(1, 0, 0),
			offset = half.Y,
			extent = half.X,
		},
		{
			face = "S",
			inward = Vector3.new(0, 0, 1),
			along = Vector3.new(1, 0, 0),
			offset = half.Y,
			extent = half.X,
		},
		{
			face = "E",
			inward = Vector3.new(-1, 0, 0),
			along = Vector3.new(0, 0, 1),
			offset = half.X,
			extent = half.Y,
		},
		{
			face = "W",
			inward = Vector3.new(1, 0, 0),
			along = Vector3.new(0, 0, 1),
			offset = half.X,
			extent = half.Y,
		},
	}
	for _, side in sides do
		if skipped[side.face] then
			continue
		end
		local alongX = side.along.X ~= 0
		for row = 1, 2 do
			local gap = 8 + (row - 1) * 34
			local depth = 26
			local cursor = -side.extent - 40
			while cursor < side.extent + 40 do
				local width = 14 + rand() * 18
				local height = heights.Min + rand() * (heights.Max - heights.Min) + (row - 1) * 12
				local centreAlong = cursor + width / 2
				if opening and opening.face == side.face and math.abs(centreAlong) < opening.half then
					cursor += width
					continue
				end
				local centre = side.along * centreAlong - side.inward * (side.offset + gap + depth / 2)
				local mass = MapKit.part(
					folder,
					"Skyline",
					Vector3.new(
						if alongX then width - 1 else depth,
						height,
						if alongX then depth else width - 1
					),
					CFrame.new(centre + Vector3.new(0, height / 2 - 0.5, 0)),
					pick(rand, colors),
					material
				)
				mass.CanQuery = false
				mass.CastShadow = row == 1
				local face = centre + side.inward * (depth / 2 + 0.15)
				for field = 0, 1 do
					-- Two fields one above the other, so at night the floors
					-- are not all the same colour.
					local tall = (height - 6) / 2
					local strip = CityKit.shaped(
						folder,
						"WindowField",
						"SkylineWindows",
						Vector3.new((width - 1) * 0.84, tall * 0.86, 0.3),
						CFrame.lookAt(Vector3.zero, side.inward)
							+ face
							+ Vector3.new(0, 3 + tall * (field + 0.5), 0),
						CityKit.WINDOW_DAY,
						Enum.Material.Glass
					)
					if rand() < 0.7 then
						CityKit.glow(strip, rand)
					end
				end
				cursor += width
			end
		end
	end
	return folder
end

return CityProps
