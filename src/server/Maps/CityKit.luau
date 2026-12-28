--!strict
-- City detail (docs/CITY_MAPS_DESIGN.md): the pieces the city maps are built
-- from, on top of MapKit's grey-box ones.
--   * Decoration (wires, lattice, sign boards, awnings, laundry, foliage)
--     never collides, never stops a bullet and casts no shadow (decor).
--   * Lit windows carry WindowGlow plus DayColor/NightColor, and sign GUIs
--     SignGlow: MapService switches them on at dusk and night, like lamps.
--   * Every choice is seeded (random), so a map builds the same way in
--     every server and in the tests.

local MapKit = require(script.Parent.MapKit)

local CityKit = {}

export type Random = (number?, number?) -> number
export type Face = "N" | "S" | "E" | "W"
export type SignText = { text: string, sub: string? }
export type SignColors = { bg: Color3, fg: Color3 }

-- How a city's buildings look; every field but the sizes is optional.
export type Style = {
	floorHeight: number,
	windowWidth: number,
	windowHeight: number,
	windowSpacing: number,
	frame: Color3?, -- surround behind each window
	sill: Color3?,
	shutters: { Color3 }?,
	shutterChance: number?,
	bars: Color3?, -- a grille over the window
	barsChance: number?, -- share of windows with one (all when nil)
	balcony: ("Jharokha" | "Rail")?,
	balconyColor: Color3?,
	balconyChance: number?,
	band: Color3?, -- floor bands
	bandFloors: number?, -- bands only up to this floor (all floors when nil)
	shopColors: { Color3 }?, -- roll-up shutters
	openShopChance: number?,
	shopLightChance: number?, -- open shops whose tube light casts real light
	signs: { SignText }?,
	signColors: { SignColors }?,
	signHeight: number?, -- of a shop sign's middle, where something hangs over the usual place
	awningColors: { Color3 }?,
	awningChance: number?,
	awningDepth: number?, -- studs out from the wall (3)
	acChance: number?,
	tankColor: Color3?,
	tankChance: number?,
	parapet: Color3?,
	rebarChance: number?, -- unfinished roofs: steel bars left standing
	litChance: number?, -- share of windows lit at night
	litTints: { Color3 }?, -- colours of the lit ones (NIGHT_TINTS when nil)
	font: Enum.Font?,
}

export type BlockSpec = {
	name: string?,
	min: Vector2, -- footprint corner (x, z) with the smallest values
	max: Vector2,
	base: number?, -- ground height (0)
	floors: number,
	color: Color3,
	material: Enum.Material?,
	fronts: { Face }, -- faces that get windows, shops and balconies
	shops: boolean?, -- shop fronts on the ground floor of every front
	shopFaces: { Face }?, -- only these fronts get shops (all fronts when nil)
	style: Style,
	seed: number,
	upstairs: boolean?, -- stands on an open house (Houses): windows on every floor, no door
}

export type FaceFrame = { start: Vector3, along: Vector3, out: Vector3, length: number }

CityKit.WINDOW_DAY = Color3.fromRGB(58, 72, 82)
CityKit.WIRE = Color3.fromRGB(24, 24, 26)
CityKit.LEAVES = Color3.fromRGB(104, 134, 78)
CityKit.ASPHALT = Color3.fromRGB(104, 104, 110)

-- Warm, not white: Neon blooms, so lit glass uses mid-tone colours.
local NIGHT_TINTS = {
	Color3.fromRGB(214, 150, 80),
	Color3.fromRGB(222, 172, 104),
	Color3.fromRGB(200, 128, 68),
	Color3.fromRGB(150, 170, 200),
}
-- Shelves of stock seen through open shop fronts.
local SHOP_STOCK = {
	Color3.fromRGB(190, 60, 50),
	Color3.fromRGB(220, 180, 70),
	Color3.fromRGB(70, 120, 170),
	Color3.fromRGB(230, 220, 200),
	Color3.fromRGB(90, 140, 80),
}
local CURTAIN = Color3.fromRGB(150, 138, 116)
local BLIND = Color3.fromRGB(96, 102, 104)
local RAIL_SECTION = 8 -- studs
local PANE_SHINE = 0.12 -- glass picks up some of the sky by day
local CARTON = Color3.fromRGB(172, 140, 104)
local PIPE_WIDTH, PIPE_INSET, PIPE_TALLEST = 0.36, 0.3, 44 -- studs
local SHOP_HEIGHT = 8 -- ground-floor shop openings
local SIGN_PIXELS = 40 -- per stud: crisp text at street distance

-- A Lehmer generator: the same seed gives the same sequence everywhere.
-- Called with two integers it returns one between them (inclusive);
-- without, a number in [0, 1).
function CityKit.random(seed: number): Random
	local state = math.floor(math.abs(seed)) % 2147483646 + 1
	return function(low: number?, high: number?): number
		state = (state * 48271) % 2147483647
		local unit = (state - 1) / 2147483646
		if low and high then
			return low + math.floor(unit * (high - low + 1))
		end
		return unit
	end
end

function CityKit.pick<T>(rand: Random, list: { T }): T
	return list[rand(1, #list)]
end

local pick = CityKit.pick

-- Never collides, never stops a bullet, casts no shadow.
function CityKit.decor(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

function CityKit.detail(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?
): Part
	local part = MapKit.part(parent, name, size, cframe, color, material)
	CityKit.decor(part)
	return part
end

local detail = CityKit.detail

-- The same, with one of MapKit's shapes.
function CityKit.shaped(
	parent: Instance,
	shape: MapKit.Shape,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?
): BasePart
	local part = MapKit.shaped(parent, shape, name, size, cframe, color, material)
	CityKit.decor(part)
	return part
end

local shaped = CityKit.shaped

-- An iron railing `length` studs long: uprights between two rails, in sections
-- so the uprights stay the same distance apart. `middle` is its centre, with X
-- along it.
function CityKit.railing(
	parent: Instance,
	name: string,
	middle: CFrame,
	length: number,
	height: number,
	thickness: number,
	color: Color3
)
	local sections = math.max(1, math.floor(length / RAIL_SECTION + 0.5))
	local width = length / sections
	for index = 1, sections do
		shaped(
			parent,
			"Railing",
			name,
			Vector3.new(width, height, thickness),
			middle * CFrame.new((index - 0.5) * width - length / 2, 0, 0),
			color,
			Enum.Material.Metal
		)
	end
end

-- Drawn curtains and blinds behind some panes, so a wall of windows does not
-- repeat. The choice comes from where the window is, not from the map's random
-- numbers.
function CityKit.paneColor(position: Vector3): Color3
	local mix = math.floor(math.abs(position.X * 7.3 + position.Y * 3.1 + position.Z * 5.9)) % 7
	if mix == 0 then
		return CURTAIN
	elseif mix == 3 then
		return BLIND
	end
	return CityKit.WINDOW_DAY
end

-- The glazing bars that suit a window of this size.
function CityKit.windowShape(width: number, height: number): MapKit.Shape
	if height > width * 1.45 then
		return "WindowTall"
	elseif width > height * 1.15 then
		return "WindowWide"
	end
	return "WindowGrid"
end

-- A shut front door: the panelled frame, and the leaf that fills its panels.
function CityKit.door(parent: Instance, name: string, size: Vector2, at: CFrame, color: Color3)
	shaped(parent, "Door", name, Vector3.new(size.X, size.Y, 0.4), at, color, Enum.Material.Wood)
	detail(
		parent,
		`{name}Leaf`,
		Vector3.new(size.X - 0.2, size.Y - 0.2, 0.24),
		at,
		color:Lerp(Color3.new(), 0.18),
		Enum.Material.Wood
	)
end

-- A pane with a frame and glazing bars standing in front of it.
function CityKit.glazing(
	parent: Instance,
	prefix: string,
	width: number,
	height: number,
	at: CFrame, -- the middle of the window on the wall, Front to the street
	frame: Color3?
): BasePart
	local pane = detail(
		parent,
		`{prefix}Window`,
		Vector3.new(width + 0.3, height + 0.3, 0.2),
		at * CFrame.new(0, 0, -0.08),
		CityKit.paneColor(at.Position),
		Enum.Material.Glass
	)
	pane.Reflectance = PANE_SHINE
	if frame then
		shaped(
			parent,
			CityKit.windowShape(width, height),
			`{prefix}{if prefix == "" then "Window" else ""}Frame`,
			Vector3.new(width + 0.8, height + 0.8, 0.5),
			at * CFrame.new(0, 0, -0.22),
			frame
		)
	end
	return pane
end

-- A window pane that lights up at night (tint chosen from the seed).
function CityKit.glow(part: BasePart, rand: Random, tints: { Color3 }?)
	part:SetAttribute("WindowGlow", true)
	part:SetAttribute("DayColor", part.Color)
	part:SetAttribute("NightColor", pick(rand, tints or NIGHT_TINTS))
end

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

-- An upright cylinder standing on `base`.
function CityKit.column(
	parent: Instance,
	name: string,
	base: Vector3,
	height: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	return cylinder(
		parent,
		name,
		height,
		diameter,
		CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material
	)
end

function CityKit.ball(
	parent: Instance,
	name: string,
	centre: Vector3,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local part = MapKit.part(
		parent,
		name,
		Vector3.new(diameter, diameter, diameter),
		CFrame.new(centre),
		color,
		material
	)
	part.Shape = Enum.PartType.Ball
	return part
end

-- Faces ---------------------------------------------------------------------

local function faceFrame(spec: BlockSpec, face: Face): FaceFrame
	local x0, z0, x1, z1 = spec.min.X, spec.min.Y, spec.max.X, spec.max.Y
	local y = spec.base or 0
	if face == "S" then
		return {
			start = Vector3.new(x0, y, z0),
			along = Vector3.new(1, 0, 0),
			out = Vector3.new(0, 0, -1),
			length = x1 - x0,
		}
	elseif face == "N" then
		return {
			start = Vector3.new(x1, y, z1),
			along = Vector3.new(-1, 0, 0),
			out = Vector3.new(0, 0, 1),
			length = x1 - x0,
		}
	elseif face == "W" then
		return {
			start = Vector3.new(x0, y, z1),
			along = Vector3.new(0, 0, -1),
			out = Vector3.new(-1, 0, 0),
			length = z1 - z0,
		}
	end
	return {
		start = Vector3.new(x1, y, z0),
		along = Vector3.new(0, 0, 1),
		out = Vector3.new(1, 0, 0),
		length = z1 - z0,
	}
end

-- Any wall face: it starts at `start` (ground level), runs `length` studs
-- along `along`, and its street side faces `out`.
function CityKit.face(start: Vector3, along: Vector3, out: Vector3, length: number): FaceFrame
	return { start = start, along = along, out = out, length = length }
end

-- A frame on a face: `along` studs from its start, `up` above its base,
-- `out` studs in front of it. Local X runs along the face; the part's
-- Front (-Z) faces the street.
local function onFace(f: FaceFrame, along: number, up: number, out: number): CFrame
	local position = f.start + f.along * along + Vector3.new(0, up, 0) + f.out * out
	return CFrame.lookAt(position, position + f.out)
end

-- Signs -----------------------------------------------------------------------

-- A sign board whose text (a SurfaceGui, not parts) faces the board's Front.
-- It glows at dusk and night unless `glow` is false.
function CityKit.sign(
	parent: Instance,
	cframe: CFrame,
	size: Vector2,
	text: SignText,
	colors: SignColors,
	font: Enum.Font?,
	glow: boolean?
): Part
	local board = detail(
		parent,
		"Sign",
		Vector3.new(size.X, size.Y, 0.3),
		cframe,
		colors.bg,
		Enum.Material.SmoothPlastic
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = SIGN_PIXELS
	gui.LightInfluence = 1
	if glow ~= false then
		gui:SetAttribute("SignGlow", true)
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	label.Font = font or Enum.Font.GothamBold
	label.TextColor3 = colors.fg
	label.Text = if text.sub then `{text.text}\n{text.sub}` else text.text
	label.Parent = gui
	gui.Parent = board
	return board
end

-- Facade pieces ---------------------------------------------------------------

local function window(parent: Instance, f: FaceFrame, at: number, sill: number, style: Style, rand: Random)
	local w, h = style.windowWidth, style.windowHeight
	local middle = sill + h / 2
	local pane = CityKit.glazing(parent, "", w, h, onFace(f, at, middle, 0), style.frame)
	if rand() < (style.litChance or 0.4) then
		CityKit.glow(pane, rand, style.litTints)
	end
	if style.sill then
		detail(parent, "Sill", Vector3.new(w + 1, 0.4, 0.9), onFace(f, at, sill - 0.2, 0.45), style.sill)
	end
	if style.bars and rand() < (style.barsChance or 1) then
		shaped(
			parent,
			"Grille",
			"Grille",
			Vector3.new(w + 0.2, h + 0.2, 0.12),
			onFace(f, at, middle, 0.6),
			style.bars,
			Enum.Material.Metal
		)
	end
	local shutters = style.shutters
	if shutters and rand() < (style.shutterChance or 0.5) then
		local color = pick(rand, shutters)
		for _, side in { -1, 1 } do
			shaped(
				parent,
				"Louvre",
				"Shutter",
				Vector3.new(w / 2, h + 0.4, 0.3),
				onFace(f, at + side * (w * 0.75 + 0.4), middle, 0.2),
				color,
				Enum.Material.Wood
			)
		end
	end
	if style.acChance and rand() < style.acChance then
		shaped(
			parent,
			"AirCon",
			"AirCon",
			Vector3.new(2.2, 1.4, 1.3),
			onFace(f, at + w / 2 + 1.6, sill - 0.2, 0.65),
			Color3.fromRGB(214, 212, 206),
			Enum.Material.Metal
		)
	end
end

-- A wooden jharokha (Lahore) or mashrabiya (Cairo): a closed timber
-- balcony on a corbel, its screen lit from inside at night.
function CityKit.jharokha(
	parent: Instance,
	f: FaceFrame,
	at: number,
	sill: number,
	style: Style,
	rand: Random
)
	local w = style.windowWidth + 2
	local h = style.windowHeight + 1.6
	local depth = 2.2
	local wood = style.balconyColor or MapKit.WOOD
	local dark = wood:Lerp(Color3.new(0, 0, 0), 0.35)
	detail(
		parent,
		"JharokhaBase",
		Vector3.new(w + 0.6, 2, depth + 0.4),
		onFace(f, at, sill - 1, (depth + 0.4) / 2),
		dark,
		Enum.Material.Wood
	)
	detail(
		parent,
		"Jharokha",
		Vector3.new(w, h, depth),
		onFace(f, at, sill + h / 2, depth / 2),
		wood,
		Enum.Material.Wood
	)
	local screen = detail(
		parent,
		"JharokhaScreen",
		Vector3.new(w - 1.2, h - 1.6, 0.2),
		onFace(f, at, sill + h / 2, depth + 0.05),
		dark,
		Enum.Material.Glass
	)
	if rand() < (style.litChance or 0.4) + 0.2 then
		CityKit.glow(screen, rand)
	end
	detail(
		parent,
		"JharokhaRoof",
		Vector3.new(w + 1.4, 0.7, depth + 1.2),
		onFace(f, at, sill + h + 0.35, (depth + 1.2) / 2),
		dark,
		Enum.Material.Wood
	)
end

-- A shallow balcony with an iron railing (Havana, Prague, Montreal, Rio).
local function railBalcony(
	parent: Instance,
	f: FaceFrame,
	at: number,
	sill: number,
	style: Style,
	rand: Random
)
	local w = style.windowWidth + 2.4
	local iron = style.balconyColor or Color3.fromRGB(34, 34, 36)
	window(parent, f, at, sill + 0.4, style, rand)
	detail(
		parent,
		"BalconySlab",
		Vector3.new(w, 0.5, 2.4),
		onFace(f, at, sill - 0.25, 1.2),
		style.sill or MapKit.CONCRETE
	)
	shaped(
		parent,
		"Railing",
		"BalconyRail",
		Vector3.new(w, 3, 0.18),
		onFace(f, at, sill + 1.5, 2.35),
		iron,
		Enum.Material.Metal
	)
	detail(
		parent,
		"BalconyTop",
		Vector3.new(w, 0.2, 0.3),
		onFace(f, at, sill + 3, 2.35),
		iron,
		Enum.Material.Metal
	)
end

-- An awning sloping down and out from its top edge on the wall.
function CityKit.awning(
	parent: Instance,
	cframeAtWall: CFrame, -- on the wall at the awning's top edge, Front facing out
	width: number,
	depth: number,
	color: Color3,
	trim: Color3?
)
	local slope = math.rad(18)
	local centre = cframeAtWall * CFrame.new(0, -depth / 2 * math.sin(slope), -depth / 2 * math.cos(slope))
	detail(
		parent,
		"Awning",
		Vector3.new(width, 0.25, depth),
		centre * CFrame.Angles(-slope, 0, 0),
		color,
		Enum.Material.Leather
	)
	if trim then
		detail(
			parent,
			"AwningTrim",
			Vector3.new(width, 0.7, 0.12),
			cframeAtWall * CFrame.new(0, -depth * math.sin(slope) - 0.3, -depth * math.cos(slope)),
			trim,
			Enum.Material.Leather
		)
	end
end

local function shopBay(parent: Instance, f: FaceFrame, at: number, width: number, style: Style, rand: Random)
	local inner = width - 1
	if rand() < (style.openShopChance or 0.45) then
		-- An open shop: a dark interior, a shelf of stock, a tube light that
		-- comes on at dusk, and a counter you can take cover behind.
		detail(
			parent,
			"ShopInterior",
			Vector3.new(inner, SHOP_HEIGHT - 1, 0.2),
			onFace(f, at, (SHOP_HEIGHT - 1) / 2, 0.1),
			Color3.fromRGB(74, 62, 52),
			Enum.Material.WoodPlanks
		)
		-- Boxes of different heights on one shelf, plain cartons between two colours.
		local first = rand(1, #SHOP_STOCK)
		local shelf = inner - 1.4
		for box, height in { 3, 2.6, 2.8 } do
			shaped(
				parent,
				"Stock",
				"ShopStock",
				Vector3.new(shelf / 3 - 0.1, height, 0.5),
				onFace(f, at + (box - 2) * shelf / 3, 2.9 + height / 2, 0.4),
				if box == 2 then CARTON else SHOP_STOCK[(first + box - 2) % #SHOP_STOCK + 1],
				Enum.Material.Cardboard
			)
		end
		local tube = detail(
			parent,
			"TubeLight",
			Vector3.new(math.min(inner - 2, 4), 0.25, 0.25),
			onFace(f, at, SHOP_HEIGHT - 1.4, 0.4),
			Color3.fromRGB(220, 236, 255),
			Enum.Material.Glass
		)
		tube:SetAttribute("LampGlow", true)
		if style.shopLightChance and rand() < style.shopLightChance then
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 226, 180)
			light.Range = 14
			light.Brightness = 1.4
			light.Shadows = false
			light:SetAttribute("PropLight", true)
			light.Parent = tube
		end
		MapKit.part(
			parent,
			"Counter",
			Vector3.new(inner - 1, 2.8, 1),
			onFace(f, at, 1.4, 0.6),
			pick(rand, style.shopColors or { MapKit.WOOD }),
			Enum.Material.WoodPlanks
		)
	else
		shaped(
			parent,
			"RollShutter",
			"RollShutter",
			Vector3.new(inner, SHOP_HEIGHT - 1, 0.4),
			onFace(f, at, (SHOP_HEIGHT - 1) / 2, 0.16),
			pick(rand, style.shopColors or { MapKit.METAL }):Lerp(Color3.new(1, 1, 1), 0.18),
			Enum.Material.Metal
		)
	end
	local signs = style.signs
	if signs and #signs > 0 then
		CityKit.sign(
			parent,
			onFace(f, at, style.signHeight or SHOP_HEIGHT + 2.7, 0.75),
			Vector2.new(inner, 1.9),
			pick(rand, signs),
			pick(
				rand,
				style.signColors
					or { { bg = Color3.fromRGB(240, 236, 220), fg = Color3.fromRGB(30, 30, 30) } }
			),
			style.font
		)
	end
	local awnings = style.awningColors
	if awnings and rand() < (style.awningChance or 0.5) then
		CityKit.awning(
			parent,
			onFace(f, at, SHOP_HEIGHT + 1.5, 0.3),
			inner,
			style.awningDepth or 3,
			pick(rand, awnings),
			pick(rand, awnings)
		)
	end
end

-- A downpipe at the end of a front, from the roof to the pavement.
local function drainpipe(parent: Instance, f: FaceFrame, spec: BlockSpec)
	local height = math.min(spec.floors * spec.style.floorHeight, PIPE_TALLEST)
	local pipe = CityKit.column(
		parent,
		"Drainpipe",
		onFace(f, PIPE_INSET, 0, PIPE_WIDTH / 2 + 0.05).Position,
		height,
		PIPE_WIDTH,
		spec.color:Lerp(CityKit.WIRE, 0.55),
		Enum.Material.Metal
	)
	CityKit.decor(pipe)
end

-- Windows, balconies, bands and shop fronts on one face of a block.
local function dressFace(parent: Instance, spec: BlockSpec, face: Face, rand: Random, main: boolean)
	local f = faceFrame(spec, face)
	local style = spec.style
	local fh = style.floorHeight
	if style.band then
		for floor = 1, math.min(spec.floors - 1, style.bandFloors or spec.floors) do
			shaped(
				parent,
				"Cornice",
				"Band",
				Vector3.new(f.length + 0.6, 0.8, 1.2),
				onFace(f, f.length / 2, floor * fh, 0),
				style.band
			)
		end
	end
	if spec.shops and (spec.shopFaces == nil or table.find(spec.shopFaces, face) ~= nil) then
		local bays = math.max(1, math.floor(f.length / 9))
		local width = f.length / bays
		for bay = 1, bays do
			shopBay(parent, f, (bay - 0.5) * width, width, style, rand)
		end
	elseif main and not spec.upstairs then
		local doorAt = rand(2, math.max(2, math.floor(f.length) - 2))
		local color = pick(rand, style.shutters or { MapKit.WOOD })
		CityKit.door(parent, "Door", Vector2.new(3.4, 7), onFace(f, doorAt, 3.5, 0.18), color)
	end
	if f.length < style.windowWidth + 1.2 then
		return -- a sliver between two houses: a window would hang over its edges
	end
	if main then
		drainpipe(parent, f, spec)
	end
	local count = math.max(1, math.floor((f.length - 2) / style.windowSpacing))
	local spacing = f.length / count
	for floor = if spec.upstairs then 1 else 2, spec.floors do
		local sill = (floor - 1) * fh + (fh - style.windowHeight) / 2 - 0.4
		for slot = 1, count do
			local at = (slot - 0.5) * spacing
			if style.balcony and rand() < (style.balconyChance or 0) then
				if style.balcony == "Jharokha" then
					CityKit.jharokha(parent, f, at, sill, style, rand)
				else
					railBalcony(parent, f, at, sill, style, rand)
				end
			else
				window(parent, f, at, sill, style, rand)
			end
		end
	end
end

-- A solid city building with dressed street fronts and a roofline. Most of
-- a city map is these; the ones players can go into are Houses.
function CityKit.block(parent: Instance, spec: BlockSpec): Model
	local model = Instance.new("Model")
	model.Name = spec.name or "Block"
	model.Parent = parent
	local rand = CityKit.random(spec.seed)
	local style = spec.style
	local base = spec.base or 0
	local top = base + spec.floors * style.floorHeight
	local x0, z0, x1, z1 = spec.min.X, spec.min.Y, spec.max.X, spec.max.Y
	MapKit.box(model, "Mass", Vector3.new(x0, base, z0), Vector3.new(x1, top, z1), spec.color, spec.material)
	MapKit.box(
		model,
		"Parapet",
		Vector3.new(x0 - 0.3, top, z0 - 0.3),
		Vector3.new(x1 + 0.3, top + 1.4, z1 + 0.3),
		style.parapet or spec.color,
		spec.material
	)
	for index, face in spec.fronts do
		dressFace(model, spec, face, rand, index == 1)
	end
	if style.tankChance and rand() < style.tankChance then
		local spot = Vector3.new(
			x0 + (x1 - x0) * (0.25 + rand() * 0.5),
			top + 1.4,
			z0 + (z1 - z0) * (0.25 + rand() * 0.5)
		)
		CityKit.tank(
			model,
			spot,
			2.4 + rand() * 1.2,
			3 + rand() * 1.5,
			style.tankColor or Color3.fromRGB(30, 30, 32)
		)
	end
	if rand() < 0.35 then
		detail(
			model,
			"Aerial",
			Vector3.new(0.2, 5, 0.2),
			CFrame.new(x0 + 2 + rand() * (x1 - x0 - 4), top + 3.9, z0 + 2 + rand() * (z1 - z0 - 4)),
			CityKit.WIRE,
			Enum.Material.Metal
		)
	end
	if style.rebarChance and rand() < style.rebarChance then
		for _, corner in { Vector3.new(x0 + 0.6, 0, z0 + 0.6), Vector3.new(x1 - 0.6, 0, z1 - 0.6) } do
			local height = 2 + rand() * 2.5
			detail(
				model,
				"Rebar",
				Vector3.new(0.25, height, 0.25),
				CFrame.new(corner + Vector3.new(0, top + 1.4 + height / 2, 0)),
				Color3.fromRGB(110, 60, 40),
				Enum.Material.CorrodedMetal
			)
		end
	end
	return model
end

-- Street furniture --------------------------------------------------------------

-- A cylindrical water tank standing on `base` (black plastic in South Asia,
-- blue in Brazil), with its lid.
function CityKit.tank(parent: Instance, base: Vector3, diameter: number, height: number, color: Color3)
	CityKit.column(parent, "WaterTank", base, height, diameter, color, Enum.Material.SmoothPlastic)
	CityKit.column(
		parent,
		"TankLid",
		base + Vector3.new(0, height, 0),
		0.4,
		diameter * 0.45,
		color,
		Enum.Material.SmoothPlastic
	)
end

return CityKit
