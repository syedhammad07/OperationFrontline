--!strict
-- Big, recognisable things that give a city map its places to remember and
-- meet at (docs/CITY_MAPS_DESIGN.md): evergreens, snow banks, a bus, an ice
-- rink, murals, market huts, painted house tops, a clock tower, shade sails,
-- carpet racks and spice sacks. Everything is made of parts; large pieces are
-- solid cover, the rest is decoration nothing collides with.

local CityKit = require(script.Parent.CityKit)
local CityProps = require(script.Parent.CityProps)
local MapKit = require(script.Parent.MapKit)

local CityLandmarks = {}

type Random = CityKit.Random
type FirOptions = { snow: boolean?, slim: boolean?, lights: Random? }

local SNOW = Color3.fromRGB(222, 228, 238)
local METAL = Enum.Material.Metal
local SMOOTH = Enum.Material.SmoothPlastic
local FABRIC = Enum.Material.Fabric
local detail = CityKit.detail

-- A four-sided spire or pointed roof over a square, from four corner wedges.
function CityLandmarks.pyramid(
	parent: Instance,
	name: string,
	base: Vector3,
	width: number,
	height: number,
	color: Color3,
	material: Enum.Material
)
	for quarter = 0, 3 do
		local wedge = Instance.new("CornerWedgePart")
		wedge.Name = name
		wedge.Anchored = true
		wedge.Size = Vector3.new(width / 2, height, width / 2)
		-- Its peak is over its own +X, -Z corner.
		wedge.CFrame = CFrame.new(base)
			* CFrame.Angles(0, quarter * math.pi / 2, 0)
			* CFrame.new(-width / 4, height / 2, width / 4)
		wedge.Color = color
		wedge.Material = material
		CityKit.decor(wedge)
		wedge.CastShadow = true
		wedge.Parent = parent
	end
end

-- An evergreen: a trunk to hide behind under three tiers of branches. With
-- `lights` it is hung with coloured ones; `slim` makes it a cypress.
function CityLandmarks.fir(
	parent: Instance,
	base: Vector3,
	height: number,
	color: Color3,
	options: FirOptions?
)
	local with: FirOptions = options or {}
	CityKit.column(parent, "Trunk", base, height * 0.3, 1.2, Color3.fromRGB(84, 62, 46), Enum.Material.Wood)
	local wide = height * (if with.slim then 0.28 else 0.62)
	local tiers = if with.slim then { 1 } else { 1, 0.74, 0.46 }
	for index, share in tiers do
		local low = height * (0.16 + (index - 1) * 0.24)
		local high = if index == #tiers then height else low + height * 0.44
		local foot = base + Vector3.new(0, low, 0)
		local width = wide * share
		CityLandmarks.pyramid(parent, "Fir", foot, width, high - low, color, Enum.Material.LeafyGrass)
		if with.snow and index > 1 then
			local top = foot + Vector3.new(0, (high - low) * 0.62, 0)
			CityLandmarks.pyramid(
				parent,
				"FirSnow",
				top,
				width * 0.42,
				(high - low) * 0.42,
				SNOW,
				Enum.Material.Snow
			)
		end
	end
	local rand = with.lights
	if not rand then
		return
	end
	local colors = {
		Color3.fromRGB(255, 90, 70),
		Color3.fromRGB(255, 210, 110),
		Color3.fromRGB(110, 190, 255),
		Color3.fromRGB(130, 230, 130),
	}
	for index = 1, 12 do
		local up = 0.2 + 0.7 * index / 12
		local turn = index * 2.4
		local out = wide * 0.5 * (1.02 - up)
		local spot = base + Vector3.new(math.cos(turn) * out, height * up, math.sin(turn) * out)
		local bulb =
			CityKit.ball(parent, "Lantern", spot, 0.7, CityKit.pick(rand, colors), Enum.Material.Glass)
		CityKit.decor(bulb)
		bulb:SetAttribute("LampGlow", true)
	end
end

-- Ploughed snow heaped into a ridge. Its length runs along x, or along z when
-- `alongZ`.
function CityLandmarks.snowBank(
	parent: Instance,
	base: Vector3,
	length: number,
	width: number,
	height: number,
	alongZ: boolean?
)
	local turn = if alongZ then math.pi / 2 else 0
	for _, side in { 0, math.pi } do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "SnowBank"
		wedge.Anchored = true
		wedge.Size = Vector3.new(length, height, width / 2)
		-- A WedgePart rises from its front (-Z) to its back (+Z).
		wedge.CFrame = CFrame.new(base)
			* CFrame.Angles(0, turn + side, 0)
			* CFrame.new(0, height / 2, -width / 4)
		wedge.Color = SNOW
		wedge.Material = Enum.Material.Snow
		wedge.Parent = parent
	end
end

-- A city bus standing along x, `facing` 1 (east) or -1. Solid: long cover.
function CityLandmarks.bus(parent: Instance, base: Vector3, facing: number, stripe: Color3, route: string)
	local model = Instance.new("Model")
	model.Name = "Bus"
	model.Parent = parent
	local frame = CFrame.new(base) * CFrame.Angles(0, if facing > 0 then 0 else math.pi, 0)
	local function piece(name: string, size: Vector3, at: Vector3, color: Color3, material: Enum.Material)
		return detail(model, name, size, frame * CFrame.new(at), color, material)
	end
	local white = Color3.fromRGB(224, 226, 228)
	local glass = Color3.fromRGB(30, 38, 46)
	MapKit.part(model, "BusBody", Vector3.new(26, 7.6, 7), frame * CFrame.new(0, 5, 0), white, SMOOTH)
	MapKit.part(
		model,
		"BusSkirt",
		Vector3.new(25.6, 1, 6.6),
		frame * CFrame.new(0, 0.7, 0),
		Color3.fromRGB(38, 40, 44),
		SMOOTH
	)
	for _, side in { -1, 1 } do
		piece("BusStripe", Vector3.new(26.1, 1.7, 0.1), Vector3.new(0, 2.3, side * 3.52), stripe, SMOOTH)
		piece(
			"BusWindows",
			Vector3.new(23, 2.7, 0.1),
			Vector3.new(-0.4, 5.9, side * 3.52),
			glass,
			Enum.Material.Glass
		)
		for _, x in { -7.5, 8 } do
			local wheel = piece(
				"BusWheel",
				Vector3.new(0.5, 2.8, 2.8),
				Vector3.new(x, 1.4, side * 3.4),
				Color3.fromRGB(26, 26, 28),
				SMOOTH
			)
			wheel.Shape = Enum.PartType.Cylinder
			wheel.CFrame = frame * CFrame.new(x, 1.4, side * 3.4) * CFrame.Angles(0, math.pi / 2, 0)
		end
		for _, x in { 11, 0.5 } do
			if side == 1 then
				piece(
					"BusDoor",
					Vector3.new(2.8, 6, 0.14),
					Vector3.new(x, 4.4, 3.54),
					glass,
					Enum.Material.Glass
				)
			end
		end
	end
	piece("Windscreen", Vector3.new(0.1, 3.6, 6.2), Vector3.new(13.04, 5.3, 0), glass, Enum.Material.Glass)
	for _, z in { -2.6, 2.6 } do
		local lamp = piece(
			"Headlight",
			Vector3.new(0.14, 0.7, 1),
			Vector3.new(13.06, 2.2, z),
			Color3.fromRGB(255, 240, 200),
			Enum.Material.Glass
		)
		lamp:SetAttribute("LampGlow", true)
	end
	piece("BusSnow", Vector3.new(25.4, 0.5, 6.6), Vector3.new(0, 9, 0), SNOW, Enum.Material.Snow)
	CityKit.sign(
		model,
		frame * CFrame.new(13.2, 8, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		Vector2.new(5.4, 1.1),
		{ text = route },
		{ bg = Color3.fromRGB(20, 20, 22), fg = Color3.fromRGB(255, 180, 60) },
		Enum.Font.GothamBold
	)
end

-- An outdoor ice rink over the rectangle, its boards open in the middle of all
-- four sides, with a goal at each end and strings of bulbs over it.
function CityLandmarks.rink(parent: Instance, min: Vector2, max: Vector2, y: number, rand: Random)
	local cx, cz = (min.X + max.X) / 2, (min.Y + max.Y) / 2
	local red, blue = Color3.fromRGB(190, 50, 46), Color3.fromRGB(50, 90, 170)
	MapKit.box(
		parent,
		"Ice",
		Vector3.new(min.X, y - 0.2, min.Y),
		Vector3.new(max.X, y + 0.06, max.Y),
		Color3.fromRGB(186, 212, 226),
		Enum.Material.Ice
	)
	local function line(x: number, color: Color3)
		detail(
			parent,
			"IceLine",
			Vector3.new(0.5, 0.05, max.Y - min.Y - 0.8),
			CFrame.new(x, y + 0.08, cz),
			color,
			SMOOTH
		)
	end
	line(cx, red)
	line(cx - (max.X - min.X) * 0.18, blue)
	line(cx + (max.X - min.X) * 0.18, blue)
	local function board(x0: number, z0: number, x1: number, z1: number)
		MapKit.box(
			parent,
			"RinkBoard",
			Vector3.new(x0, y, z0),
			Vector3.new(x1, y + 3.2, z1),
			Color3.fromRGB(226, 228, 230),
			SMOOTH
		)
		local size = Vector3.new(math.max(x1 - x0, 0.56), 0.5, math.max(z1 - z0, 0.56))
		detail(
			parent,
			"KickStrip",
			size,
			CFrame.new((x0 + x1) / 2, y + 0.4, (z0 + z1) / 2),
			Color3.fromRGB(230, 190, 60),
			SMOOTH
		)
	end
	for _, z in { min.Y, max.Y - 0.5 } do
		board(min.X, z, cx - 3.5, z + 0.5)
		board(cx + 3.5, z, max.X, z + 0.5)
	end
	for _, x in { min.X, max.X - 0.5 } do
		board(x, min.Y + 0.5, x + 0.5, cz - 3)
		board(x, cz + 3, x + 0.5, max.Y - 0.5)
	end
	for _, side in { -1, 1 } do
		local x = cx + side * ((max.X - min.X) / 2 - 6)
		for _, z in { -2, 2 } do
			detail(parent, "GoalPost", Vector3.new(0.3, 2.8, 0.3), CFrame.new(x, y + 1.4, cz + z), red, METAL)
		end
		detail(parent, "GoalBar", Vector3.new(0.3, 0.3, 4.3), CFrame.new(x, y + 2.8, cz), red, METAL)
		local net = detail(
			parent,
			"GoalNet",
			Vector3.new(0.1, 2.7, 4),
			CFrame.new(x + side * 1.2, y + 1.4, cz),
			Color3.fromRGB(230, 230, 230),
			FABRIC
		)
		net.Transparency = 0.45
	end
	local bulbs = { Color3.fromRGB(255, 220, 150), Color3.fromRGB(255, 190, 110) }
	for _, x in { min.X, max.X } do
		for _, z in { min.Y, max.Y } do
			detail(
				parent,
				"RinkPole",
				Vector3.new(0.4, 13, 0.4),
				CFrame.new(x, y + 6.5, z),
				Color3.fromRGB(44, 46, 50),
				METAL
			)
		end
	end
	local top = y + 12.8
	for _, z in { min.Y, max.Y } do
		CityProps.lanterns(
			parent,
			Vector3.new(min.X, top, z),
			Vector3.new(max.X, top, z),
			9,
			1.6,
			bulbs,
			rand
		)
	end
	CityProps.lanterns(
		parent,
		Vector3.new(min.X, top, min.Y),
		Vector3.new(max.X, top, max.Y),
		9,
		1.8,
		bulbs,
		rand
	)
end

-- A painted wall: bold shapes over a coloured ground. `face` looks out of the
-- wall (its -Z), centred on the picture.
function CityLandmarks.mural(parent: Instance, face: CFrame, size: Vector2, palette: { Color3 }, rand: Random)
	local function shape(
		w: number,
		h: number,
		x: number,
		y: number,
		tilt: number,
		depth: number,
		color: Color3
	)
		return detail(
			parent,
			"Mural",
			Vector3.new(w, h, 0.06),
			face * CFrame.new(x, y, -depth) * CFrame.Angles(0, 0, tilt),
			color,
			SMOOTH
		)
	end
	local w, h = size.X, size.Y
	shape(w, h, 0, 0, 0, 0.04, palette[1])
	-- Hills across the bottom, a sun, and rays of colour.
	for index = 1, 3 do
		local x = (index - 2) * w * 0.3 + (rand() - 0.5) * w * 0.1
		local side = math.min(w * 0.3, h * 0.34)
		shape(side, side, x, -h * 0.22, math.pi / 4, 0.06 + index * 0.02, palette[index % (#palette - 1) + 2])
	end
	shape(w, h * 0.22, 0, -h * 0.39, 0, 0.16, palette[#palette])
	local sun = shape(0.08, h * 0.36, (rand() - 0.5) * w * 0.4, h * 0.2, 0, 0.1, palette[2])
	sun.Size = Vector3.new(0.08, math.min(w, h) * 0.4, math.min(w, h) * 0.4)
	sun.Shape = Enum.PartType.Cylinder
	sun.CFrame = sun.CFrame * CFrame.Angles(0, math.pi / 2, 0)
end

-- A wooden winter-market hut, its counter towards `facing` (1 or -1 along x).
function CityLandmarks.hut(
	parent: Instance,
	base: Vector3,
	facing: number,
	text: CityKit.SignText,
	colors: CityKit.SignColors
)
	local wood = Color3.fromRGB(128, 88, 56)
	local x, y, z = base.X, base.Y, base.Z
	MapKit.box(
		parent,
		"MarketHut",
		Vector3.new(x - 3, y, z - 4),
		Vector3.new(x + 3, y + 7, z + 4),
		wood,
		Enum.Material.WoodPlanks
	)
	local front = x + facing * 3
	detail(
		parent,
		"HutOpening",
		Vector3.new(0.1, 3, 6.4),
		CFrame.new(front + facing * 0.06, y + 4.4, z),
		Color3.fromRGB(46, 32, 24),
		SMOOTH
	)
	detail(
		parent,
		"HutCounter",
		Vector3.new(1.2, 0.3, 7),
		CFrame.new(front + facing * 0.6, y + 2.9, z),
		Color3.fromRGB(170, 126, 84),
		Enum.Material.Wood
	)
	for index, color in
		{ Color3.fromRGB(190, 60, 50), Color3.fromRGB(220, 170, 70), Color3.fromRGB(80, 120, 80) }
	do
		detail(
			parent,
			"HutGoods",
			Vector3.new(0.7, 0.8, 1.4),
			CFrame.new(front + facing * 0.6, y + 3.45, z - 4 + index * 2),
			color,
			SMOOTH
		)
	end
	local glow = detail(
		parent,
		"HutLight",
		Vector3.new(0.2, 0.3, 5),
		CFrame.new(front + facing * 0.2, y + 5.7, z),
		Color3.fromRGB(255, 206, 140),
		Enum.Material.Glass
	)
	glow:SetAttribute("LampGlow", true)
	CityProps.gable(
		parent,
		Vector2.new(x - 3.8, z - 4.6),
		Vector2.new(x + 3.8, z + 4.6),
		y + 7,
		2.8,
		SNOW,
		Enum.Material.Snow
	)
	local spot = Vector3.new(front + facing * 0.5, y + 6.6, z)
	CityKit.sign(
		parent,
		CFrame.lookAt(spot, spot + Vector3.new(facing, 0, 0)),
		Vector2.new(6, 1.2),
		text,
		colors,
		Enum.Font.Garamond
	)
end

-- What stands on top of a Montreal row house's front: a coloured cornice, and
-- on some a slate mansard with a dormer or a pointed corner turret. `out` is
-- the way the front looks along z.
function CityLandmarks.houseTop(
	parent: Instance,
	min: Vector2,
	max: Vector2,
	top: number,
	out: number,
	trim: Color3,
	kind: number
)
	local width, cx, cz = max.X - min.X, (min.X + max.X) / 2, (min.Y + max.Y) / 2
	local front = if out > 0 then max.Y else min.Y
	detail(
		parent,
		"RoofSnow",
		Vector3.new(width - 0.2, 0.6, max.Y - min.Y - 0.2),
		CFrame.new(cx, top + 0.2, cz),
		SNOW,
		Enum.Material.Snow
	)
	detail(
		parent,
		"Cornice",
		Vector3.new(width - 0.1, 1.5, 1.1),
		CFrame.new(cx, top - 1.1, front + out * 0.5),
		trim,
		Enum.Material.Wood
	)
	detail(
		parent,
		"CorniceCap",
		Vector3.new(width - 0.1, 0.4, 1.6),
		CFrame.new(cx, top - 0.2, front + out * 0.6),
		trim:Lerp(Color3.new(1, 1, 1), 0.35),
		Enum.Material.Wood
	)
	if kind == 1 then
		-- A WedgePart rises from its front (-Z): that is the street side.
		local wedge = Instance.new("WedgePart")
		wedge.Name = "Mansard"
		wedge.Anchored = true
		wedge.Size = Vector3.new(width - 0.4, 4.6, 3)
		wedge.CFrame = CFrame.new(cx, top + 2.3, front - out * 1.6)
			* CFrame.Angles(0, if out > 0 then math.pi else 0, 0)
		wedge.Color = Color3.fromRGB(70, 74, 84)
		wedge.Material = Enum.Material.Slate
		CityKit.decor(wedge)
		wedge.Parent = parent
		detail(
			parent,
			"Dormer",
			Vector3.new(3, 3.4, 2.4),
			CFrame.new(cx, top + 1.9, front - out * 1.5),
			trim,
			Enum.Material.Wood
		)
		local window = detail(
			parent,
			"DormerWindow",
			Vector3.new(1.8, 2.2, 0.1),
			CFrame.new(cx, top + 1.8, front - out * 0.26),
			Color3.fromRGB(255, 214, 150),
			Enum.Material.Glass
		)
		window:SetAttribute("LampGlow", true)
		detail(
			parent,
			"DormerSnow",
			Vector3.new(3.6, 0.4, 3),
			CFrame.new(cx, top + 3.8, front - out * 1.5),
			SNOW,
			Enum.Material.Snow
		)
	elseif kind == 2 then
		local spot = Vector3.new(cx, top, front - out * 1.6)
		detail(
			parent,
			"Turret",
			Vector3.new(4.4, 3.6, 4.4),
			CFrame.new(spot + Vector3.new(0, 1.8, 0)),
			trim,
			Enum.Material.Wood
		)
		CityLandmarks.pyramid(
			parent,
			"TurretRoof",
			spot + Vector3.new(0, 3.6, 0),
			5.4,
			6,
			Color3.fromRGB(96, 150, 134),
			METAL
		)
	end
end

-- The clock tower on a market square (Aleppo's Bab al-Faraj has a famous one):
-- a stone base, a tall shaft banded in dark stone, four clocks and a dome.
function CityLandmarks.clockTower(parent: Instance, base: Vector3, stone: Color3)
	local model = Instance.new("Model")
	model.Name = "ClockTower"
	model.Parent = parent
	local pale = stone:Lerp(Color3.new(1, 1, 1), 0.25)
	local dark = Color3.fromRGB(74, 66, 60)
	local lime = Enum.Material.Limestone
	local function solid(name: string, w: number, y0: number, y1: number, color: Color3)
		MapKit.box(
			model,
			name,
			base + Vector3.new(-w / 2, y0, -w / 2),
			base + Vector3.new(w / 2, y1, w / 2),
			color,
			lime
		)
	end
	local function band(w: number, y: number, h: number, color: Color3)
		detail(model, "TowerBand", Vector3.new(w, h, w), CFrame.new(base + Vector3.new(0, y, 0)), color, lime)
	end
	solid("TowerBase", 12, 0, 9, stone)
	band(12.8, 9.2, 0.8, pale)
	solid("TowerShaft", 7.4, 9, 32, pale)
	for index = 0, 4 do
		band(7.6, 12 + index * 3, 0.7, dark)
	end
	band(9.4, 32.3, 0.9, stone)
	band(8.4, 37.2, 0.8, stone)
	for _, x in { -3, 3 } do
		for _, z in { -3, 3 } do
			detail(
				model,
				"TowerColumn",
				Vector3.new(1, 4.2, 1),
				CFrame.new(base + Vector3.new(x, 34.8, z)),
				pale,
				lime
			)
		end
	end
	CityProps.dome(
		model,
		base + Vector3.new(0, 37.5, 0),
		7,
		Color3.fromRGB(110, 150, 138),
		Color3.fromRGB(220, 190, 110)
	)
	for quarter = 0, 3 do
		local face = CFrame.new(base + Vector3.new(0, 28.6, 0)) * CFrame.Angles(0, quarter * math.pi / 2, 0)
		local function disc(size: number, out: number, color: Color3): Part
			local part = detail(
				model,
				"ClockFace",
				Vector3.new(0.2, size, size),
				face * CFrame.new(3.7 + out, 0, 0),
				color,
				Enum.Material.Glass
			)
			part.Shape = Enum.PartType.Cylinder
			return part
		end
		disc(5.4, 0.05, Color3.fromRGB(150, 120, 60))
		disc(4.7, 0.1, Color3.fromRGB(250, 244, 224)):SetAttribute("LampGlow", true)
		detail(model, "ClockHand", Vector3.new(0.1, 1.9, 0.3), face * CFrame.new(3.95, 0.8, 0), dark, METAL)
		detail(model, "ClockHand", Vector3.new(0.1, 0.3, 1.4), face * CFrame.new(3.95, 0, 0.6), dark, METAL)
		-- A pointed doorway in the base.
		local door = CFrame.new(base) * CFrame.Angles(0, quarter * math.pi / 2, 0)
		detail(
			model,
			"TowerDoor",
			Vector3.new(0.2, 6, 3.6),
			door * CFrame.new(6.04, 3, 0),
			dark,
			Enum.Material.Wood
		)
		detail(
			model,
			"TowerArch",
			Vector3.new(0.16, 2.6, 2.6),
			door * CFrame.new(6.04, 6, 0) * CFrame.Angles(math.pi / 4, 0, 0),
			dark,
			Enum.Material.Wood
		)
	end
end

-- Strips of cloth stretched over a street from wall to wall.
function CityLandmarks.sail(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	width: number,
	color: Color3,
	second: Color3
)
	local middle = (a + b) / 2 - Vector3.new(0, 1.1, 0)
	for index, ends in { { a, middle }, { middle, b } } do
		local from, to = ends[1], ends[2]
		detail(
			parent,
			"ShadeSail",
			Vector3.new(width, 0.12, (to - from).Magnitude + 0.1),
			CFrame.lookAt((from + to) / 2, to),
			if index == 1 then color else second,
			FABRIC
		)
	end
end

-- Carpets hung over a rail, both sides showing: cover on the market square.
-- The rail runs along z, or along x when `alongX`.
function CityLandmarks.carpets(parent: Instance, base: Vector3, colors: { Color3 }, alongX: boolean?)
	local frame = CFrame.new(base) * CFrame.Angles(0, if alongX then math.pi / 2 else 0, 0)
	local wood = Color3.fromRGB(104, 74, 50)
	for index, color in colors do
		local z = (index - (#colors + 1) / 2) * 4.2
		MapKit.part(parent, "Carpet", Vector3.new(0.8, 5.8, 4), frame * CFrame.new(0, 3.1, z), color, FABRIC)
		local border = colors[index % #colors + 1]:Lerp(Color3.fromRGB(240, 226, 190), 0.55)
		for _, side in { -1, 1 } do
			detail(
				parent,
				"CarpetField",
				Vector3.new(0.08, 4.8, 3),
				frame * CFrame.new(side * 0.42, 3.1, z),
				border,
				FABRIC
			)
			detail(
				parent,
				"CarpetFigure",
				Vector3.new(0.08, 2, 2),
				frame * CFrame.new(side * 0.47, 3.1, z) * CFrame.Angles(math.pi / 4, 0, 0),
				color,
				FABRIC
			)
		end
	end
	local long = #colors * 4.2 + 0.6
	detail(
		parent,
		"CarpetRail",
		Vector3.new(0.5, 0.4, long),
		frame * CFrame.new(0, 6.2, 0),
		wood,
		Enum.Material.Wood
	)
	for _, side in { -1, 1 } do
		detail(
			parent,
			"CarpetPost",
			Vector3.new(0.5, 6.4, 0.5),
			frame * CFrame.new(0, 3.2, side * long / 2),
			wood,
			Enum.Material.Wood
		)
	end
end

-- Open sacks of spices on a low table.
function CityLandmarks.spices(parent: Instance, base: Vector3, alongX: boolean?)
	local frame = CFrame.new(base) * CFrame.Angles(0, if alongX then math.pi / 2 else 0, 0)
	local size = Vector3.new(3, 1.4, 7)
	MapKit.part(
		parent,
		"SpiceTable",
		size,
		frame * CFrame.new(0, 0.7, 0),
		Color3.fromRGB(120, 86, 56),
		Enum.Material.WoodPlanks
	)
	local spices = {
		Color3.fromRGB(200, 70, 30),
		Color3.fromRGB(232, 176, 40),
		Color3.fromRGB(120, 130, 60),
		Color3.fromRGB(140, 60, 40),
	}
	for index, color in spices do
		local at = frame.Position + frame:VectorToWorldSpace(Vector3.new(0, 1.4, (index - 2.5) * 1.7))
		local sack = CityKit.column(parent, "SpiceSack", at, 1.2, 1.6, Color3.fromRGB(206, 186, 146), FABRIC)
		CityKit.decor(sack)
		CityLandmarks.pyramid(
			parent,
			"Spice",
			at + Vector3.new(0, 1.15, 0),
			1.3,
			0.9,
			color,
			Enum.Material.Sand
		)
	end
end

-- A builder's fence pasted with posters, standing along z: tall enough to hide
-- a team's start from windows and roofs far down the street.
function CityLandmarks.hoarding(parent: Instance, base: Vector3, length: number, colors: { Color3 })
	local height = 9.5
	MapKit.part(
		parent,
		"Hoarding",
		Vector3.new(0.6, height, length),
		CFrame.new(base + Vector3.new(0, height / 2, 0)),
		Color3.fromRGB(150, 118, 82),
		Enum.Material.WoodPlanks
	)
	local count = math.max(1, math.floor(length / 3.4))
	for index = 1, count do
		local z = (index - (count + 1) / 2) * length / count
		local color = colors[(index - 1) % #colors + 1]
		local mark = colors[index % #colors + 1]
		for _, side in { -1, 1 } do
			local at = base + Vector3.new(side * 0.33, 4.8, z)
			detail(parent, "Poster", Vector3.new(0.06, 4.4, 2.8), CFrame.new(at), color, SMOOTH)
			detail(
				parent,
				"PosterMark",
				Vector3.new(0.06, 1.3, 1.3),
				CFrame.new(at + Vector3.new(side * 0.04, 0.5, 0)) * CFrame.Angles(math.pi / 4, 0, 0),
				mark,
				SMOOTH
			)
		end
	end
end

return CityLandmarks
