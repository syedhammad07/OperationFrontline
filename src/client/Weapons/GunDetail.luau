--!strict
-- Turns a gun's simple block plan (PlaceholderModels) into a detailed model:
-- its receiver, barrel, furniture, sights and hands in the style its look asks
-- for, and whatever attachments are fitted. Pure geometry around the gun's own
-- origin (x right, y up, -z forward), so tests can check every gun without
-- Studio. `fine` pieces are only drawn in first person.

local GunExtras = require(script.Parent.GunExtras)
local GunFit = require(script.Parent.GunFit)
local GunFurniture = require(script.Parent.GunFurniture)
local GunHands = require(script.Parent.GunHands)
local GunMagazines = require(script.Parent.GunMagazines)
local GunParts = require(script.Parent.GunParts)
local GunReceivers = require(script.Parent.GunReceivers)
local GunSights = require(script.Parent.GunSights)

local GunDetail = {}

export type Group = GunParts.Group
export type Role = GunParts.Role
export type Piece = GunParts.Piece
export type Fitted = GunParts.Fitted
type Builder = GunParts.Builder
type Look = GunParts.Look
type ModelSpec = GunParts.ModelSpec
type PartSpec = GunParts.PartSpec

local at, find, shade, has = GunParts.at, GunParts.find, GunParts.shade, GunParts.has
local DARK, STEEL, RUBBER, RETICLE = GunParts.DARK, GunParts.STEEL, GunParts.RUBBER, GunParts.RETICLE

local GRIPS: { [string]: Vector3 } = {
	VerticalGrip = Vector3.new(0.1, 0.26, 0.1),
	StubbyGrip = Vector3.new(0.1, 0.16, 0.12),
	FoldingGrip = Vector3.new(0.08, 0.22, 0.09),
	AngledGrip = Vector3.new(0.1, 0.12, 0.34),
	Handstop = Vector3.new(0.08, 0.1, 0.08),
}

-- The end of the barrel, in the gun's own style.
local function muzzleDevice(b: Builder, item: PartSpec, look: Look)
	local width, o = item.size.X, item.offset
	local tip = o.Z - item.size.Z / 2
	local kind = look.muzzle or "Birdcage"
	local function fit(
		name: string,
		shape: GunParts.Shape,
		wide: number,
		high: number,
		long: number,
		z: number
	)
		b.add(name, Vector3.new(wide, high, long), at(o.X, o.Y, tip + z), DARK, { shape = shape })
	end
	if kind == "Bare" then
		return
	elseif kind == "Cone" then
		fit("MuzzleDevice", "Knurl", width * 1.4, width * 1.4, 0.1, 0.13)
		fit("MuzzleStep", "Cylinder", width * 1.7, width * 1.7, 0.05, 0.065)
		fit("MuzzleFlare", "Tube", width * 2.1, width * 2.1, 0.08, 0.01)
	elseif kind == "Slant" then
		b.add(
			"MuzzleDevice",
			Vector3.new(width * 1.4, width * 1.4, 0.18),
			at(o.X, o.Y, tip + 0.06) * CFrame.Angles(0.25, 0, 0),
			DARK,
			{ shape = "Bored" }
		)
		fit("MuzzleNut", "Knurl", width * 1.5, width * 1.5, 0.06, 0.17)
	elseif kind == "Hood" then
		fit("MuzzleDevice", "HoleTube", width * 1.9, width * 1.9, 0.26, 0.09)
	elseif kind == "Brake" then
		fit("MuzzleDevice", "Brake", width * 1.9, width * 1.5, 0.27, 0.08)
	elseif kind == "BigBrake" then
		fit("MuzzleDevice", "Brake", width * 2.4, width * 1.6, 0.38, 0.13)
		fit("MuzzleNut", "Knurl", width * 1.5, width * 1.5, 0.09, 0.36)
	else
		fit("MuzzleDevice", "Birdcage", width * 1.6, width * 1.6, 0.2, 0.05)
		fit("MuzzleNut", "Knurl", width * 1.4, width * 1.4, 0.04, 0.165)
	end
end

local function barrel(b: Builder, item: PartSpec, look: Look, bare: boolean)
	local s, o = item.size, item.offset
	local color = look.metal or GunParts.BARREL
	local heavy = has(look, "HeavyBarrel") -- thick, with cooling flutes along it
	b.add(item.name, Vector3.new(s.X, s.X, s.Z), CFrame.new(o), color, {
		shape = if heavy then "Fluted" else "Cylinder",
		role = "metal",
	})
	b.add("Bore", Vector3.new(s.X * 0.6, s.X * 0.6, 0.012), at(o.X, o.Y, o.Z - s.Z / 2 - 0.004), RUBBER, {
		shape = "Cylinder",
		fine = true,
	})
	if heavy then
		b.add(
			"BarrelSleeve",
			Vector3.new(s.X * 1.4, s.X * 1.4, s.Z * 0.5),
			at(o.X, o.Y, o.Z + s.Z * 0.24),
			shade(color, -0.2),
			{ shape = "Grooved", role = "metal" }
		)
	end
	if has(look, "UnderLug") then -- the full-length block under a revolver's barrel
		b.add(
			"UnderLug",
			Vector3.new(s.X * 0.8, s.X * 0.7, s.Z * 0.94),
			at(o.X, o.Y - s.X * 0.6, o.Z + s.Z * 0.02),
			color,
			{ role = "metal", shape = "Soft" }
		)
		b.add("BarrelRib", Vector3.new(s.X * 0.4, 0.03, s.Z * 0.96), at(o.X, o.Y + s.X * 0.5, o.Z), color, {
			role = "metal",
			material = "Metal",
		})
	end
	if has(look, "GasTube") then
		b.add(
			"GasTube",
			Vector3.new(0.075, 0.075, s.Z * 0.62),
			at(o.X, o.Y + s.X * 0.5 + 0.055, o.Z + s.Z * 0.17),
			color,
			{
				shape = "Cylinder",
				material = "Metal",
				role = "metal",
			}
		)
		b.add("GasBlock", Vector3.new(0.1, 0.18, 0.11), at(o.X, o.Y + 0.05, o.Z - s.Z * 0.16), DARK, {
			shape = "Soft",
		})
	end
	if has(look, "HeatShield") then
		b.add(
			"HeatShield",
			Vector3.new(s.X * 1.7, s.X * 1.6, s.Z * 0.62),
			at(o.X, o.Y + s.X * 0.12, o.Z + s.Z * 0.14),
			DARK,
			{ shape = "HoleTube" }
		)
	end
	if not bare then
		muzzleDevice(b, item, look)
	end
end

local function slide(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Slide", s, CFrame.new(o), look.body, { role = "body", group = "Bolt", shape = "Slide" })
	b.add(
		"Chamber",
		Vector3.new(s.X * 0.62, s.Y * 0.5, s.Z * 0.2),
		at(s.X * 0.1, o.Y + s.Y * 0.2, o.Z - s.Z * 0.09),
		STEEL,
		{
			fine = true,
			group = "Bolt",
			shape = "Soft",
		}
	)
	if has(look, "SlidePorts") then
		for index = 0, 2 do
			b.add(
				"SlidePort",
				Vector3.new(s.X * 1.04, s.Y * 0.3, 0.05),
				at(o.X, o.Y + s.Y * 0.12, o.Z - s.Z * 0.42 + index * 0.085),
				RUBBER,
				{ group = "Bolt", fine = index == 1 }
			)
		end
	end
	b.add("Bore", Vector3.new(0.08, 0.08, 0.02), at(o.X, o.Y + 0.02, o.Z - s.Z / 2 - 0.004), RUBBER, {
		shape = "Cylinder",
		fine = true,
	})
end

local function pistolFrame(b: Builder, item: PartSpec, look: Look, cylinder: PartSpec?)
	local s, o = item.size, item.offset
	local steel = cylinder ~= nil or look.wood == true -- old pistols have no plastic in them
	local color = if steel then look.body else look.furniture
	b.add("Frame", s, CFrame.new(o), color, {
		role = "body",
		material = if steel then "Metal" else "Plastic",
		shape = "Soft",
	})
	if cylinder then -- the strap over a revolver's cylinder
		local c = cylinder
		b.add(
			"TopStrap",
			Vector3.new(0.09, 0.035, c.size.Z + 0.12),
			at(0, c.offset.Y + c.size.Y / 2 + 0.02, c.offset.Z),
			color,
			{
				role = "body",
				material = "Metal",
			}
		)
		b.add(
			"FrameBottom",
			Vector3.new(0.1, 0.05, c.size.Z + 0.1),
			at(0, c.offset.Y - c.size.Y / 2 - 0.02, c.offset.Z),
			color,
			{
				role = "body",
				material = "Metal",
			}
		)
	else
		GunParts.rail(
			b,
			at(o.X, o.Y - s.Y / 2 + 0.006, o.Z - s.Z * 0.3) * CFrame.Angles(0, 0, math.pi),
			s.X * 0.7,
			s.Z * 0.34
		)
		b.add(
			"SlideCatch",
			Vector3.new(0.02, 0.04, 0.16),
			at(o.X - s.X * 0.5, o.Y + s.Y * 0.3, o.Z + 0.06),
			DARK,
			{
				fine = true,
				shape = "Soft",
			}
		)
		b.add(
			"MagazineRelease",
			Vector3.new(0.045, 0.045, 0.03),
			at(o.X - s.X * 0.49, o.Y - s.Y * 0.35, o.Z + 0.13) * GunParts.ACROSS,
			STEEL,
			{ fine = true, shape = "Knurl" }
		)
	end
	local z = if cylinder then o.Z - 0.05 else o.Z - 0.02
	GunFurniture.triggerGuard(b, o.Y - s.Y / 2, z, color)
end

local function revolverCylinder(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Cylinder", s, CFrame.new(o), shade(look.body, -0.3), { shape = "Drum", role = "metal" })
	b.add(
		"Hammer",
		Vector3.new(0.045, 0.11, 0.045),
		at(0, o.Y + 0.1, o.Z + 0.3) * CFrame.Angles(0.5, 0, 0),
		STEEL,
		{ group = "Bolt", shape = "Soft" }
	)
end

local function boltHandle(b: Builder, item: PartSpec)
	local lean = CFrame.new(item.offset) * CFrame.Angles(0, 0, -0.45)
	b.add("BoltHandle", Vector3.new(0.045, 0.045, 0.22), lean * GunParts.ACROSS, STEEL, {
		group = "Bolt",
		shape = "Cylinder",
		material = "Metal",
	})
	b.add(
		"BoltKnob",
		Vector3.new(0.085, 0.085, 0.085),
		lean * at(0.13, 0, 0),
		DARK,
		{ group = "Bolt", shape = "Ball" }
	)
end

-- A loop under the wrist of a lever gun.
local function leverLoop(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local options: GunParts.Options = { role = "metal", material = "Metal" }
	local color = look.metal or DARK
	b.add("Lever", Vector3.new(s.X, 0.035, s.Z), at(o.X, o.Y - s.Y / 2, o.Z), color, options)
	for _, z in { -0.5, 0.5 } do
		b.add("LeverSide", Vector3.new(s.X, s.Y, 0.035), at(o.X, o.Y, o.Z + s.Z * z), color, options)
	end
	b.add(
		"LeverGuard",
		Vector3.new(s.X, 0.03, s.Z * 0.6),
		at(o.X, o.Y - s.Y * 0.2, o.Z - s.Z * 0.76),
		color,
		options
	)
end

local function foldedBipod(b: Builder, item: PartSpec)
	local o = item.offset
	b.add("BipodMount", Vector3.new(0.18, 0.12, 0.12), at(0, o.Y + 0.07, o.Z), DARK, { shape = "Soft" })
	for _, x in { -0.08, 0.08 } do
		b.add("BipodLeg", Vector3.new(0.035, 0.035, 0.55), at(x, o.Y, o.Z + 0.25), STEEL, {
			shape = "Cylinder",
			material = "Metal",
		})
		b.add(
			"BipodFoot",
			Vector3.new(0.05, 0.05, 0.06),
			at(x, o.Y, o.Z + 0.53),
			RUBBER,
			{ fine = true, shape = "Soft" }
		)
	end
end

local function carryHandle(b: Builder, main: PartSpec)
	local top = main.offset.Y + main.size.Y / 2
	local z = main.offset.Z - main.size.Z * 0.42
	b.add("CarryHandle", Vector3.new(0.07, 0.06, 0.42), at(-0.2, top + 0.06, z), RUBBER, { shape = "Bevel" })
	for _, side in { -0.18, 0.18 } do
		b.add("CarryPost", Vector3.new(0.16, 0.045, 0.045), at(-0.12, top + 0.02, z + side), DARK)
	end
end

local function muzzleFitting(b: Builder, tip: Vector3, fitted: Fitted): boolean
	local function fit(
		name: string,
		shape: GunParts.Shape,
		wide: number,
		high: number,
		long: number,
		ahead: number
	)
		b.add(name, Vector3.new(wide, high, long), at(tip.X, tip.Y, tip.Z - ahead), DARK, { shape = shape })
	end
	-- A can with a knurled collar at the back and grip rings around its middle.
	local function suppressor(diameter: number, long: number, ahead: number)
		fit("Suppressor", "Bored", diameter, diameter, long, ahead)
		fit("SuppressorCollar", "Knurl", diameter * 1.08, diameter * 1.08, 0.07, ahead - long / 2 + 0.05)
		fit("SuppressorBand", "Grooved", diameter * 1.05, diameter * 1.05, long * 0.3, ahead - long * 0.12)
	end
	if fitted.HeavySuppressor then
		suppressor(0.18, 0.62, 0.22)
	elseif fitted.Suppressor then
		suppressor(0.145, 0.5, 0.18)
	elseif fitted.IntegralSuppressor then
		suppressor(0.155, 0.7, 0)
	elseif fitted.Choke then
		fit("Choke", "Knurl", 0.155, 0.155, 0.15, 0.03)
	elseif fitted.LinearComp then
		fit("MuzzleFitting", "Tube", 0.15, 0.15, 0.22, 0.05)
	elseif fitted.FlashHider then
		fit("MuzzleFitting", "Birdcage", 0.14, 0.14, 0.24, 0.06)
	elseif fitted.Compensator then
		fit("MuzzleFitting", "Brake", 0.14, 0.16, 0.2, 0.05)
	elseif fitted.MuzzleBrake then
		fit("MuzzleFitting", "Brake", 0.21, 0.14, 0.26, 0.07)
	else
		return false
	end
	return true
end

local function underbarrel(b: Builder, z: number, bottom: number, fitted: Fitted)
	for id, size in GRIPS do
		if not fitted[id] then
			continue
		end
		local middle = at(0, bottom - size.Y / 2, z)
		local options: GunParts.Options = { role = "furniture", material = "Plastic" }
		if id == "AngledGrip" or id == "Handstop" then
			options.shape = "Wedge"
			middle *= CFrame.Angles(0, 0, math.pi)
		elseif id == "FoldingGrip" then
			options.shape = "Grip"
		else -- a round post with grip rings
			options.shape = "Grooved"
			size = Vector3.new(size.X, size.Z, size.Y)
			middle *= CFrame.Angles(math.pi / 2, 0, 0)
		end
		b.add("Foregrip", size, middle, DARK, options)
		b.add(
			"ForegripClamp",
			Vector3.new(0.13, 0.05, 0.15),
			at(0, bottom - 0.01, z),
			DARK,
			{ shape = "Soft" }
		)
	end
	if fitted.Laser then
		b.add(
			"LaserBox",
			Vector3.new(0.075, 0.085, 0.24),
			at(0.135, bottom + 0.08, z),
			DARK,
			{ shape = "Soft" }
		)
		b.add("LaserLens", Vector3.new(0.025, 0.025, 0.01), at(0.135, bottom + 0.08, z - 0.122), RETICLE, {
			material = "Neon",
			fine = true,
		})
	end
	if fitted.Bipod then
		for _, x in { -0.09, 0.09 } do
			b.add("BipodLeg", Vector3.new(0.03, 0.03, 0.5), at(x, bottom - 0.03, z - 0.2), DARK, {
				shape = "Cylinder",
				material = "Metal",
			})
		end
	end
end

-- The line the eye looks along when aiming.
local function sightLine(spec: ModelSpec): number
	return -spec.adsHold.Position.Y
end

local function sights(b: Builder, spec: ModelSpec, main: PartSpec, fitted: Fitted)
	local line = sightLine(spec)
	local top = main.offset.Y + main.size.Y / 2
	local optic, attachment = GunSights.optic(spec.look, fitted)
	local z = main.offset.Z + math.min(main.size.Z * 0.1, 0.1)
	if optic == "Scope" then
		local own = find(spec, "Scope")
		local length = if attachment then GunSights.lengthOf(attachment) elseif own then own.size.Z else 0.6
		local scopeZ = if own then own.offset.Z else z - 0.05
		GunSights.scope(b, math.max(line, top + 0.12), scopeZ, length, top)
	elseif optic then
		GunSights.open(b, optic, line, top, z)
	else
		local tube = find(spec, "Barrel", "RightBarrel", "Slide") :: PartSpec
		GunSights.irons(
			b,
			line,
			{ z = main.offset.Z + main.size.Z / 2 - 0.08, base = top },
			{ z = tube.offset.Z - tube.size.Z / 2 + 0.14, base = tube.offset.Y + tube.size.Y / 2 },
			has(spec.look, "FrontTower")
		)
	end
end

-- Draws one part of the plan.
local function drawPart(b: Builder, spec: ModelSpec, item: PartSpec, fitted: Fitted, bare: boolean)
	local look, name = spec.look, item.name
	if name == "Receiver" or name == "Body" then
		GunReceivers.draw(b, item, look, find(spec, "Magazine", "CurvedMagazine", "BoxMagazine"))
	elseif name == "Barrel" or name == "LeftBarrel" or name == "RightBarrel" then
		barrel(b, item, look, bare)
	elseif name == "Tube" then
		local s, o = item.size, item.offset
		local color = look.metal or GunParts.BARREL
		b.add("Tube", Vector3.new(s.X, s.X, s.Z), CFrame.new(o), color, {
			shape = "Cylinder",
			role = "metal",
			material = "Metal",
		})
		b.add(
			"TubeCap",
			Vector3.new(s.X * 1.15, s.X * 1.15, 0.05),
			at(o.X, o.Y, o.Z - s.Z / 2),
			DARK,
			{ shape = "Cylinder" }
		)
	elseif name == "Handguard" or name == "Forend" then
		GunFurniture.handguard(b, item, look)
	elseif name == "Pump" then
		GunFurniture.handguard(b, item, look, "Pump")
	elseif string.find(name, "Magazine") then
		GunMagazines.draw(b, item, look, fitted)
	elseif name == "Grip" then
		GunFurniture.grip(b, item, look, find(spec, "Receiver", "Body") ~= nil)
	elseif name == "Stock" then
		GunFurniture.stock(b, item, look, fitted)
	elseif name == "Slide" then
		slide(b, item, look)
	elseif name == "Frame" then
		pistolFrame(b, item, look, find(spec, "Cylinder"))
	elseif name == "Cylinder" then
		revolverCylinder(b, item, look)
	elseif name == "Bolt" then
		boltHandle(b, item)
	elseif name == "Lever" then
		leverLoop(b, item, look)
	elseif name == "Bipod" then
		foldedBipod(b, item)
	elseif name == "RightHand" then
		GunHands.right(b, item)
	elseif name == "LeftHand" then
		local under = find(spec, "Handguard", "Pump", "Forend", "Receiver", "Body", "Grip")
		GunHands.left(b, item, if under then under.size.X else 0.2)
	elseif name ~= "Scope" then -- drawn with the sights
		error(`unknown gun part {name}`)
	end
end

-- Whether aiming with this gun looks through a magnifying scope.
function GunDetail.isScoped(spec: ModelSpec, fitted: Fitted): boolean
	return GunSights.optic(spec.look, fitted) == "Scope"
end

-- Every piece of the gun, with or without the first-person arms.
-- The gun's plan with its attachments' changes: where its muzzle, hands and
-- magazine are now. `build` applies this itself; give it the plain plan.
function GunDetail.refit(spec: ModelSpec, fitted: Fitted): ModelSpec
	return GunFit.apply(spec, fitted)
end

-- Spare shells on the stock of a gun loaded one at a time.
local function spareShells(b: Builder, spec: ModelSpec, fitted: Fitted)
	local count = if fitted.FastMag then 6 elseif fitted.QuickPull then 3 else 0
	local holder = find(spec, "Stock", "Receiver", "Body")
	if count == 0 or not holder then
		return
	end
	local s, o = holder.size, holder.offset
	local x, y = o.X + s.X / 2, o.Y + s.Y * 0.08
	b.add(
		"ShellSleeve",
		Vector3.new(0.03, 0.11, 0.07 * count + 0.04),
		at(x, y, o.Z),
		RUBBER,
		{ shape = "Soft" }
	)
	for index = 1, count do
		local z = o.Z + (index - (count + 1) / 2) * 0.07
		local upright = at(x + 0.03, y, z) * CFrame.Angles(math.pi / 2, 0, 0)
		b.add("SpareShell", Vector3.new(0.055, 0.055, 0.2), upright, GunParts.SHELL, { shape = "Cylinder" })
		b.add(
			"SpareShellBase",
			Vector3.new(0.06, 0.06, 0.05),
			at(x + 0.03, y - 0.09, z) * CFrame.Angles(math.pi / 2, 0, 0),
			GunParts.BRASS,
			{ shape = "Cylinder" }
		)
	end
end

local function hasUnderbarrel(fitted: Fitted): boolean
	for id in fitted do
		if GRIPS[id] or id == "Laser" or id == "Bipod" then
			return true
		end
	end
	return false
end

function GunDetail.build(_id: string, plain: ModelSpec, fitted: Fitted): { Piece }
	local spec = GunFit.apply(plain, fitted)
	local b = GunParts.builder()
	local main = find(spec, "Receiver", "Body", "Slide", "Frame") :: PartSpec
	local bare = muzzleFitting(b, spec.muzzle, fitted)
	for _, item in spec.parts do
		drawPart(b, spec, item, fitted, bare)
	end
	if has(spec.look, "CarryHandle") then
		carryHandle(b, main)
	end
	sights(b, spec, main, fitted)
	GunExtras.draw(b, spec, {
		main = main,
		line = sightLine(spec),
		ownSights = select(2, GunSights.optic(spec.look, fitted)) == nil,
		bareMuzzle = bare,
		underbarrel = hasUnderbarrel(fitted),
	})
	if not GunParts.magazine(spec) then
		spareShells(b, spec, fitted)
	end
	local under = find(spec, "Handguard", "Pump", "Forend")
	if under then
		underbarrel(b, under.offset.Z - under.size.Z * 0.2, under.offset.Y - under.size.Y / 2, fitted)
	else
		underbarrel(b, main.offset.Z - main.size.Z * 0.4, main.offset.Y - main.size.Y / 2, fitted)
	end
	return b.list
end

local function signature(piece: Piece): string
	return `{piece.name}|{piece.size}|{piece.cframe}|{piece.shape}`
end

-- Only the pieces one attachment puts on this gun (or changes), for pictures
-- of it on its own. Empty when the gun looks no different with it.
function GunDetail.added(id: string, spec: ModelSpec, attachment: string): { Piece }
	local before: { [string]: boolean } = {}
	for _, piece in GunDetail.build(id, spec, {}) do
		before[signature(piece)] = true
	end
	local out: { Piece } = {}
	for _, piece in GunDetail.build(id, spec, { [attachment] = true }) do
		if not piece.arm and not before[signature(piece)] then
			table.insert(out, piece)
		end
	end
	return out
end

-- Only the sight this gun aims through with these attachments.
function GunDetail.sight(plain: ModelSpec, fitted: Fitted): { Piece }
	local spec = GunFit.apply(plain, fitted)
	local b = GunParts.builder()
	sights(b, spec, find(spec, "Receiver", "Body", "Slide", "Frame") :: PartSpec, fitted)
	return b.list
end

return GunDetail
