--!strict
-- What every gun-drawing module shares: the shape of a piece, the builder that
-- collects them, the plan and look a gun is drawn from, and the colours of the
-- small parts. Pure (no Instances), so tests can check every gun without Studio.

local GunParts = {}

-- A cylinder's length runs along z. A wedge slopes from its front bottom edge
-- (-z) up to its back top edge (+z).
-- The rest are solids cut in Studio (assets/GunShapes.rbxm, made by
-- scripts/GunShapes.luau) and stretched to fill the piece's size.
export type Shape =
	"Block"
	| "Cylinder"
	| "Ball"
	| "Wedge"
	| "Bevel"
	| "Soft"
	| "SoftLong"
	| "Round"
	| "Tube"
	| "Ring"
	| "Grooved"
	| "Knurl"
	| "Fluted"
	| "Rail4"
	| "Rail8"
	| "Rail14"
	| "SlotGuard"
	| "HoleTube"
	| "Forend"
	| "Grip"
	| "GripPlate"
	| "Guard"
	| "Trigger"
	| "Magazine"
	| "CurvedMagazine"
	| "StockSolid"
	| "StockSlide"
	| "StockFrame"
	| "StockThumb"
	| "Pad"
	| "Birdcage"
	| "Brake"
	| "Bored"
	| "Slide"
	| "Drum"
	| "Window"
export type Group = "Gun" | "Magazine" | "Bolt" | "Pump" | "Support" -- what moves together
export type Role = "body" | "furniture" | "metal"
export type Piece = {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: string,
	shape: Shape,
	group: Group,
	role: Role?, -- which skin colour it takes; nil keeps its own
	fine: boolean, -- only drawn in first person
	arm: boolean,
	transparency: number,
}

export type PartSpec = { name: string, size: Vector3, offset: Vector3 }
export type Receiver =
	"Modern"
	| "Stamped"
	| "Tube"
	| "Slab"
	| "Action"
	| "Lever"
	| "Break"
	| "Pdw"
	| "Bullpup"
export type Handguard = "Slim" | "Quad" | "Ribbed" | "Wood" | "Shroud"
export type Stock = "Collapsible" | "Fixed" | "Skeleton" | "Wire" | "Chassis" | "Thumbhole" | "Wood" | "Stub"
export type Optic = "RedDot" | "Reflex" | "Holo" | "Prism" | "Scope"
export type Muzzle = "Birdcage" | "Slant" | "Cone" | "Brake" | "BigBrake" | "Hood" | "Bare"
-- What makes a gun look like itself.
export type Look = {
	body: Color3,
	furniture: Color3,
	metal: Color3?,
	receiver: Receiver?,
	handguard: Handguard?,
	stock: Stock?,
	optic: Optic?, -- fitted from the factory; an attachment replaces it
	muzzle: Muzzle?,
	wood: boolean?, -- the furniture is wooden
	extras: { [string]: boolean }?, -- GasTube, FrontTower, HeatShield, Shells...: see GunExtras too
}
export type ModelSpec = {
	hold: CFrame, -- position relative to the camera when at rest
	adsHold: CFrame, -- position when aiming: the sight line sits on the screen centre
	muzzle: Vector3, -- barrel tip, relative to the weapon (for flash and tracers)
	look: Look,
	parts: { PartSpec },
}
export type Fitted = { [string]: boolean } -- attachment ids on the gun

export type Options = {
	shape: Shape?,
	group: Group?,
	role: Role?,
	material: string?,
	fine: boolean?,
	arm: boolean?,
	transparency: number?,
}
export type Builder = {
	list: { Piece },
	add: (name: string, size: Vector3, at: CFrame, color: Color3, options: Options?) -> (),
}

GunParts.DARK = Color3.fromRGB(42, 43, 46)
GunParts.STEEL = Color3.fromRGB(150, 153, 158)
GunParts.RUBBER = Color3.fromRGB(36, 36, 37)
GunParts.BRASS = Color3.fromRGB(196, 152, 72)
GunParts.SHELL = Color3.fromRGB(150, 40, 34)
GunParts.TAPE = Color3.fromRGB(158, 144, 108)
GunParts.GLASS = Color3.fromRGB(70, 110, 130)
GunParts.RETICLE = Color3.fromRGB(255, 60, 50)
GunParts.BARREL = Color3.fromRGB(66, 67, 70)

-- How wide the hole through a hollow shape is, as a share of its size.
GunParts.OPENING = { Tube = 0.82, Ring = 0.77, Window = 0.76 } :: { [string]: number }
local TOOTH_STUDS = 0.085 -- the spacing of a rail's teeth
local RAIL_HEIGHT = 0.042

local function materialOf(o: Options, color: Color3): string
	if o.material then
		return o.material
	elseif color == GunParts.RUBBER then
		return "Rubber"
	end
	return if o.role == "furniture" then "Plastic" else "Metal"
end

function GunParts.builder(): Builder
	local list: { Piece } = {}
	return {
		list = list,
		add = function(name: string, size: Vector3, at: CFrame, color: Color3, options: Options?)
			local o: Options = options or {}
			table.insert(
				list,
				{
					name = name,
					size = size,
					cframe = at,
					color = color,
					material = materialOf(o, color),
					shape = o.shape or "Block",
					group = o.group or "Gun",
					role = o.role,
					fine = o.fine == true,
					arm = o.arm == true,
					transparency = o.transparency or 0,
				} :: Piece
			)
		end,
	}
end

function GunParts.at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

-- An accessory rail standing on `base` (its foot, facing up along the frame's y).
function GunParts.rail(b: Builder, base: CFrame, width: number, length: number, options: Options?)
	local teeth = length / TOOTH_STUDS
	local shape: Shape = if teeth < 6 then "Rail4" elseif teeth < 11 then "Rail8" else "Rail14"
	local o: Options = if options then table.clone(options) else {}
	o.shape = shape
	b.add(
		"Rail",
		Vector3.new(width, RAIL_HEIGHT, length),
		base * CFrame.new(0, RAIL_HEIGHT / 2, 0),
		GunParts.DARK,
		o
	)
end

-- Lays something whose length runs along z across the gun instead.
GunParts.ACROSS = CFrame.Angles(0, math.pi / 2, 0)

-- The first part of the plan with one of these names.
function GunParts.find(spec: ModelSpec, ...: string): PartSpec?
	for _, name in { ... } do
		for _, item in spec.parts do
			if item.name == name then
				return item
			end
		end
	end
	return nil
end

-- "Pump", "Bolt" or "Lever" for guns worked by hand after each shot.
function GunParts.action(spec: ModelSpec): string?
	local worked = GunParts.find(spec, "Pump", "Bolt", "Lever")
	return if worked then worked.name else nil
end

-- Revolvers and break actions keep their empty cases until they are opened.
function GunParts.keepsCases(spec: ModelSpec): boolean
	return spec.look.receiver == "Break" or GunParts.find(spec, "Cylinder") ~= nil
end

-- The gun's magazine, whatever kind it is.
function GunParts.magazine(spec: ModelSpec): PartSpec?
	for _, item in spec.parts do
		if string.find(item.name, "Magazine") then
			return item
		end
	end
	return nil
end

function GunParts.has(look: Look, extra: string): boolean
	local extras = look.extras
	return extras ~= nil and extras[extra] == true
end

-- A little lighter or darker, for panels and edges.
function GunParts.shade(color: Color3, amount: number): Color3
	return color:Lerp(if amount > 0 then Color3.new(1, 1, 1) else Color3.new(), math.abs(amount))
end

return GunParts
