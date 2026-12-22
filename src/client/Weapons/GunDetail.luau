--!strict
-- Turns a gun's simple block plan (PlaceholderModels) into a detailed model:
-- its receiver, barrel, furniture, sights and hands in the style its look asks
-- for, and whatever attachments are fitted. Pure geometry around the gun's own
-- origin (x right, y up, -z forward), so tests can check every gun without
-- Studio. `fine` pieces are only drawn in first person.

local GunFurniture = require(script.Parent.GunFurniture)
local GunHands = require(script.Parent.GunHands)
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

-- Guns that are pumped, bolted or levered by hand after each shot.
local ACTIONS: { [string]: string } = { Breaker12 = "Pump", Halberd338 = "Bolt", Drover44 = "Lever" }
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
	local function ring(name: string, diameter: number, length: number, z: number)
		b.add(name, Vector3.new(diameter, diameter, length), at(o.X, o.Y, tip + z), DARK, {
			shape = "Cylinder",
			material = "Metal",
		})
	end
	if kind == "Bare" then
		return
	elseif kind == "Cone" then
		ring("MuzzleDevice", width * 1.25, 0.1, 0.12)
		ring("MuzzleFlare", width * 2, 0.09, 0.03)
	elseif kind == "Slant" then
		b.add(
			"MuzzleDevice",
			Vector3.new(width * 1.35, width * 1.35, 0.17),
			at(o.X, o.Y, tip + 0.06) * CFrame.Angles(0.3, 0, 0),
			DARK,
			{
				shape = "Cylinder",
				material = "Metal",
			}
		)
	elseif kind == "Hood" then
		ring("MuzzleDevice", width * 1.9, 0.24, 0.1)
	elseif kind == "Brake" or kind == "BigBrake" then
		local size = if kind == "BigBrake" then 2.3 else 1.8
		local length = if kind == "BigBrake" then 0.34 else 0.24
		b.add(
			"MuzzleDevice",
			Vector3.new(width * size, width * 1.35, length),
			at(o.X, o.Y, tip + length / 2 - 0.04),
			DARK,
			{
				material = "Metal",
			}
		)
		for index = 0, 2 do
			b.add(
				"BrakePort",
				Vector3.new(width * size * 1.03, width * 0.7, length * 0.14),
				at(o.X, o.Y, tip - 0.04 + length * (0.22 + index * 0.26)),
				RUBBER,
				{ fine = index == 1 }
			)
		end
	else
		ring("MuzzleDevice", width * 1.5, 0.16, 0.06)
		for _, z in { 0.02, 0.06, 0.1 } do
			b.add(
				"MuzzleSlot",
				Vector3.new(width * 1.54, width * 0.3, 0.022),
				at(o.X, o.Y, tip + z),
				RUBBER,
				{ fine = true }
			)
		end
	end
end

local function barrel(b: Builder, item: PartSpec, look: Look, bare: boolean)
	local s, o = item.size, item.offset
	local color = look.metal or GunParts.BARREL
	b.add(item.name, Vector3.new(s.X, s.X, s.Z), CFrame.new(o), color, {
		shape = "Cylinder",
		role = "metal",
		material = "Metal",
	})
	b.add("Bore", Vector3.new(s.X * 0.6, s.X * 0.6, 0.012), at(o.X, o.Y, o.Z - s.Z / 2 - 0.004), RUBBER, {
		shape = "Cylinder",
		fine = true,
	})
	if has(look, "HeavyBarrel") then -- cooling flutes along a thick barrel
		b.add(
			"BarrelSleeve",
			Vector3.new(s.X * 1.4, s.X * 1.4, s.Z * 0.5),
			at(o.X, o.Y, o.Z + s.Z * 0.24),
			shade(color, -0.2),
			{
				shape = "Cylinder",
				role = "metal",
				material = "Metal",
			}
		)
		for index = 0, 3 do
			local turn = CFrame.new(o) * CFrame.Angles(0, 0, index * math.pi / 2 + math.pi / 4)
			b.add(
				"Flute",
				Vector3.new(0.022, 0.012, s.Z * 0.4),
				turn * at(0, s.X / 2, -s.Z * 0.22),
				RUBBER,
				{ fine = true }
			)
		end
	end
	if has(look, "UnderLug") then -- the full-length block under a revolver's barrel
		b.add(
			"UnderLug",
			Vector3.new(s.X * 0.8, s.X * 0.7, s.Z * 0.94),
			at(o.X, o.Y - s.X * 0.6, o.Z + s.Z * 0.02),
			color,
			{
				role = "metal",
				material = "Metal",
			}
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
		b.add("GasBlock", Vector3.new(0.1, 0.18, 0.11), at(o.X, o.Y + 0.05, o.Z - s.Z * 0.16), DARK)
	end
	if has(look, "HeatShield") then
		b.add(
			"HeatShield",
			Vector3.new(s.X * 1.6, s.X * 1.1, s.Z * 0.62),
			at(o.X, o.Y + s.X * 0.22, o.Z + s.Z * 0.14),
			DARK
		)
		for index = 0, 4 do
			b.add(
				"ShieldSlot",
				Vector3.new(s.X * 1.64, s.X * 0.35, 0.05),
				at(o.X, o.Y + s.X * 0.35, o.Z - s.Z * 0.1 + index * s.Z * 0.12),
				RUBBER,
				{ fine = true }
			)
		end
	end
	if not bare then
		muzzleDevice(b, item, look)
	end
end

local function slide(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local options: GunParts.Options = { role = "body", group = "Bolt", material = "Metal" }
	b.add("Slide", Vector3.new(s.X, s.Y * 0.86, s.Z), at(o.X, o.Y - s.Y * 0.07, o.Z), look.body, options)
	b.add(
		"SlideTop",
		Vector3.new(s.X * 0.66, s.Y * 0.2, s.Z * 0.98),
		at(o.X, o.Y + s.Y * 0.42, o.Z),
		shade(look.body, 0.1),
		options
	)
	for index = 0, 5 do
		b.add(
			"Serration",
			Vector3.new(s.X * 1.03, s.Y * 0.62, 0.012),
			at(o.X, o.Y, o.Z + s.Z / 2 - 0.05 - index * 0.03),
			RUBBER,
			{ fine = true, group = "Bolt" }
		)
	end
	b.add("Port", Vector3.new(0.012, s.Y * 0.4, 0.17), at(s.X / 2, o.Y + s.Y * 0.2, o.Z - 0.08), STEEL, {
		fine = true,
		group = "Bolt",
		material = "Metal",
	})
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
	local color = if cylinder then look.body else look.furniture
	b.add("Frame", s, CFrame.new(o), color, { role = "body", material = if cylinder then "Metal" else nil })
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
		b.add(
			"FrameRail",
			Vector3.new(s.X * 0.7, 0.03, s.Z * 0.34),
			at(o.X, o.Y - s.Y / 2 - 0.01, o.Z - s.Z * 0.3),
			DARK
		)
	end
	local z = if cylinder then o.Z - 0.05 else o.Z - 0.02
	local y = o.Y - s.Y / 2
	b.add("GuardBottom", Vector3.new(0.045, 0.02, 0.24), at(0, y - 0.13, z), color)
	b.add("GuardFront", Vector3.new(0.045, 0.13, 0.02), at(0, y - 0.065, z - 0.12), color)
	b.add(
		"Trigger",
		Vector3.new(0.025, 0.09, 0.022),
		at(0, y - 0.05, z + 0.02) * CFrame.Angles(0.24, 0, 0),
		STEEL,
		{
			fine = true,
			material = "Metal",
		}
	)
end

local function revolverCylinder(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Cylinder", s, CFrame.new(o), shade(look.body, 0.08), {
		shape = "Cylinder",
		role = "metal",
		material = "Metal",
	})
	for index = 0, 5 do
		local turn = CFrame.new(o) * CFrame.Angles(0, 0, index * math.pi / 3)
		b.add(
			"Flute",
			Vector3.new(0.045, 0.022, s.Z * 0.66),
			turn * at(0, s.Y / 2, -s.Z * 0.12),
			DARK,
			{ fine = true }
		)
	end
	b.add(
		"Hammer",
		Vector3.new(0.045, 0.11, 0.045),
		at(0, o.Y + 0.1, o.Z + 0.3) * CFrame.Angles(0.5, 0, 0),
		STEEL,
		{
			group = "Bolt",
			material = "Metal",
		}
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
	b.add("BipodMount", Vector3.new(0.16, 0.12, 0.1), at(0, o.Y + 0.07, o.Z), DARK)
	for _, x in { -0.08, 0.08 } do
		b.add("BipodLeg", Vector3.new(0.035, 0.035, 0.55), at(x, o.Y, o.Z + 0.25), STEEL, {
			shape = "Cylinder",
			material = "Metal",
		})
		b.add("BipodFoot", Vector3.new(0.05, 0.05, 0.06), at(x, o.Y, o.Z + 0.53), RUBBER, { fine = true })
	end
end

local function carryHandle(b: Builder, main: PartSpec)
	local top = main.offset.Y + main.size.Y / 2
	local z = main.offset.Z - main.size.Z * 0.42
	b.add("CarryHandle", Vector3.new(0.07, 0.06, 0.42), at(-0.2, top + 0.06, z), DARK)
	for _, side in { -0.18, 0.18 } do
		b.add("CarryPost", Vector3.new(0.16, 0.045, 0.045), at(-0.12, top + 0.02, z + side), DARK)
	end
end

local function muzzleFitting(b: Builder, tip: Vector3, fitted: Fitted): boolean
	local function can(name: string, diameter: number, length: number, forward: number)
		b.add(name, Vector3.new(diameter, diameter, length), at(tip.X, tip.Y, tip.Z - forward), DARK, {
			shape = "Cylinder",
			material = "Metal",
		})
	end
	if fitted.HeavySuppressor then
		can("Suppressor", 0.17, 0.62, 0.22)
	elseif fitted.Suppressor then
		can("Suppressor", 0.14, 0.5, 0.18)
	elseif fitted.IntegralSuppressor then
		can("Suppressor", 0.15, 0.7, 0)
	elseif fitted.Choke then
		can("Choke", 0.15, 0.14, 0.03)
	elseif fitted.LinearComp or fitted.FlashHider then
		can("MuzzleFitting", 0.13, 0.2, 0.05)
	elseif fitted.Compensator or fitted.MuzzleBrake then
		b.add(
			"MuzzleFitting",
			Vector3.new(0.17, 0.13, 0.2),
			at(tip.X, tip.Y, tip.Z - 0.05),
			DARK,
			{ material = "Metal" }
		)
	else
		return false
	end
	return true
end

local function underbarrel(b: Builder, z: number, bottom: number, fitted: Fitted)
	for id, size in GRIPS do
		if fitted[id] then
			b.add("Foregrip", size, at(0, bottom - size.Y / 2, z), DARK, { role = "furniture" })
		end
	end
	if fitted.Laser then
		b.add("LaserBox", Vector3.new(0.07, 0.07, 0.22), at(0.13, bottom + 0.08, z), DARK)
		b.add("LaserLens", Vector3.new(0.025, 0.025, 0.01), at(0.13, bottom + 0.08, z - 0.113), RETICLE, {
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
		GunFurniture.magazine(b, item, look, fitted)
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

-- "Pump", "Bolt" or "Lever" for guns worked by hand after each shot.
function GunDetail.action(id: string): string?
	return ACTIONS[id]
end

-- Every piece of the gun, with or without the first-person arms.
function GunDetail.build(_id: string, spec: ModelSpec, fitted: Fitted): { Piece }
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
	local under = find(spec, "Handguard", "Pump", "Forend")
	if under then
		underbarrel(b, under.offset.Z - under.size.Z * 0.2, under.offset.Y - under.size.Y / 2, fitted)
	else
		underbarrel(b, main.offset.Z - main.size.Z * 0.4, main.offset.Y - main.size.Y / 2, fitted)
	end
	return b.list
end

return GunDetail
