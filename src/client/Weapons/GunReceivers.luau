--!strict
-- The middle of a gun, where most of its character is: a modern rifle's split
-- upper and lower, a stamped receiver with a round dust cover, a tube, a boxy
-- slab, a bolt action in its stock, a lever gun's brass frame, a break action,
-- a bullpup or a PDW shell. Each fills the block the plan gives it.

local GunParts = require(script.Parent.GunParts)

local GunReceivers = {}

local at, shade, has = GunParts.at, GunParts.shade, GunParts.has
local DARK, STEEL, RUBBER = GunParts.DARK, GunParts.STEEL, GunParts.RUBBER
local ACROSS = GunParts.ACROSS
local UPSIDE_DOWN = CFrame.Angles(0, 0, math.pi)

type Builder = GunParts.Builder
type Look = GunParts.Look
type PartSpec = GunParts.PartSpec
type Magazine = PartSpec?

-- Small parts nearly every action has: port, bolt, charging handle, selector,
-- pins. `port` is how far along the port is; the handle is on `handleSide`.
local function action(b: Builder, item: PartSpec, port: number, handleSide: number)
	local s, o = item.size, item.offset
	local side = o.X + s.X * 0.47
	local y = o.Y + s.Y * 0.2
	b.add("PortFrame", Vector3.new(0.02, s.Y * 0.32, s.Z * 0.27), at(side, y, port), DARK, {
		fine = true,
		shape = "Soft",
	})
	b.add("BoltFace", Vector3.new(0.016, s.Y * 0.18, s.Z * 0.21), at(side + 0.006, y, port), STEEL, {
		fine = true,
		group = "Bolt",
		shape = "Soft",
	})
	b.add(
		"ChargingHandle",
		Vector3.new(0.05, 0.05, 0.11),
		at(o.X + handleSide * (s.X * 0.48 + 0.045), o.Y + s.Y * 0.24, port + 0.16) * ACROSS,
		DARK,
		{ fine = true, group = "Bolt", shape = "Knurl" }
	)
	b.add(
		"Selector",
		Vector3.new(0.022, 0.034, 0.11),
		at(o.X - s.X * 0.45, o.Y - s.Y * 0.14, o.Z + s.Z * 0.24) * CFrame.Angles(0.4, 0, 0),
		STEEL,
		{ fine = true, shape = "Soft" }
	)
	for _, z in { -0.3, 0.38 } do
		b.add(
			"Pin",
			Vector3.new(0.036, 0.036, s.X * 0.92),
			at(o.X, o.Y - s.Y * 0.2, o.Z + s.Z * z) * ACROSS,
			STEEL,
			{ fine = true, shape = "Cylinder" }
		)
	end
end

local function topRail(b: Builder, x: number, top: number, z: number, width: number, length: number)
	GunParts.rail(b, at(x, top, z), width, length)
end

-- A flared box the magazine slides into.
local function well(
	b: Builder,
	item: PartSpec,
	magazine: PartSpec,
	color: Color3,
	top: number,
	height: number
)
	b.add(
		"MagazineWell",
		Vector3.new(math.max(item.size.X * 0.94, magazine.size.X + 0.05), height, magazine.size.Z + 0.1),
		at(item.offset.X, top - height / 2, magazine.offset.Z),
		color,
		{ role = "body", shape = "Soft" }
	)
	b.add(
		"WellLip",
		Vector3.new(
			math.max(item.size.X * 0.94, magazine.size.X + 0.05) + 0.02,
			0.035,
			magazine.size.Z + 0.13
		),
		at(item.offset.X, top - height + 0.012, magazine.offset.Z),
		shade(color, -0.25),
		{ role = "body", shape = "Soft", fine = true }
	)
end

-- Split upper and lower, a flared magazine well, a forward assist, a flat top.
local function modern(b: Builder, item: PartSpec, look: Look, magazine: Magazine)
	local s, o = item.size, item.offset
	local lower = shade(look.body, -0.16)
	b.add("Upper", Vector3.new(s.X * 0.92, s.Y * 0.56, s.Z), at(o.X, o.Y + s.Y * 0.2, o.Z), look.body, {
		role = "body",
		shape = "Bevel",
	})
	b.add(
		"Lower",
		Vector3.new(s.X * 0.8, s.Y * 0.44, s.Z * 0.62),
		at(o.X, o.Y - s.Y * 0.22, o.Z + s.Z * 0.17),
		lower,
		{ role = "body", shape = "Soft" }
	)
	b.add( -- the lug the stock screws into
		"RearLug",
		Vector3.new(s.X * 0.7, s.Y * 0.5, s.Z * 0.1),
		at(o.X, o.Y + s.Y * 0.02, o.Z + s.Z * 0.47),
		lower,
		{ role = "body", shape = "Soft" }
	)
	if magazine then
		local depth = magazine.size.Z + 0.1
		well(b, item, magazine, lower, o.Y - s.Y * 0.02, s.Y * 0.62)
		b.add(
			"WellFront",
			Vector3.new(s.X * 0.7, s.Y * 0.36, 0.16),
			at(o.X, o.Y - s.Y * 0.22, magazine.offset.Z - depth / 2 - 0.07) * UPSIDE_DOWN,
			lower,
			{ role = "body", shape = "Wedge" }
		)
	end
	b.add(
		"ForwardAssist",
		Vector3.new(0.065, 0.065, 0.13),
		at(o.X + s.X * 0.48, o.Y + s.Y * 0.18, o.Z + s.Z * 0.3) * CFrame.Angles(0, -0.5, 0),
		DARK,
		{ fine = true, shape = "Knurl" }
	)
	b.add( -- throws the empty cases forward, clear of the face
		"CaseDeflector",
		Vector3.new(0.04, s.Y * 0.26, 0.08),
		at(o.X + s.X * 0.47, o.Y + s.Y * 0.2, o.Z + s.Z * 0.11),
		look.body,
		{ role = "body", fine = true, shape = "Soft" }
	)
	b.add(
		"PanelLine",
		Vector3.new(s.X * 0.9, 0.014, s.Z * 0.97),
		at(o.X, o.Y - s.Y * 0.06, o.Z),
		RUBBER,
		{ fine = true }
	)
	b.add(
		"BoltCatch",
		Vector3.new(0.025, 0.11, 0.05),
		at(o.X - s.X * 0.43, o.Y - s.Y * 0.1, o.Z - s.Z * 0.02),
		DARK,
		{ fine = true, shape = "Soft" }
	)
	action(b, item, o.Z - s.Z * 0.08, -1)
	topRail(b, o.X, o.Y + s.Y * 0.475, o.Z, s.X * 0.5, s.Z * 0.96)
end

-- A thin stamped box under a round, ribbed dust cover, with a long selector lever.
local function stamped(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Lower", Vector3.new(s.X * 0.86, s.Y * 0.62, s.Z), at(o.X, o.Y - s.Y * 0.14, o.Z), look.body, {
		role = "body",
		shape = "SoftLong",
	})
	b.add(
		"DustCover",
		Vector3.new(s.X * 0.86, s.Y * 0.62, s.Z * 0.72),
		at(o.X, o.Y + s.Y * 0.2, o.Z + s.Z * 0.13),
		shade(look.body, 0.07),
		{ role = "body", shape = "Grooved" }
	)
	b.add(
		"RearSightBlock",
		Vector3.new(s.X * 0.62, s.Y * 0.42, s.Z * 0.24),
		at(o.X, o.Y + s.Y * 0.3, o.Z - s.Z * 0.36),
		look.body,
		{ role = "body", shape = "Bevel" }
	)
	b.add( -- the pressed dimple over the magazine
		"Dimple",
		Vector3.new(s.X * 0.89, s.Y * 0.22, s.Z * 0.13),
		at(o.X, o.Y - s.Y * 0.2, o.Z - s.Z * 0.24),
		shade(look.body, -0.2),
		{ role = "body", fine = true, shape = "Soft" }
	)
	for index = 0, 3 do
		b.add(
			"Rivet",
			Vector3.new(0.032, 0.032, s.X * 0.9),
			at(o.X, o.Y - s.Y * (0.05 + 0.2 * (index % 2)), o.Z - s.Z * (0.44 - 0.07 * (index // 2))) * ACROSS,
			STEEL,
			{ fine = true, shape = "Cylinder" }
		)
	end
	b.add(
		"SelectorLever",
		Vector3.new(0.018, 0.05, s.Z * 0.34),
		at(o.X + s.X * 0.45, o.Y - s.Y * 0.04, o.Z + s.Z * 0.16) * CFrame.Angles(-0.12, 0, 0),
		DARK,
		{ shape = "Soft" }
	)
	action(b, item, o.Z - s.Z * 0.02, 1)
end

-- A round tube with a cocking tube over the barrel, on a small trigger housing.
local function tube(b: Builder, item: PartSpec, look: Look, magazine: Magazine)
	local s, o = item.size, item.offset
	local thick = s.Y * 0.66
	b.add("Upper", Vector3.new(thick, thick, s.Z), at(o.X, o.Y + s.Y * 0.16, o.Z), look.body, {
		role = "body",
		shape = "Cylinder",
	})
	b.add( -- the seam welded under the tube
		"Seam",
		Vector3.new(thick * 0.7, s.Y * 0.36, s.Z * 0.94),
		at(o.X, o.Y - s.Y * 0.04, o.Z),
		shade(look.body, -0.12),
		{ role = "body", shape = "SoftLong" }
	)
	b.add(
		"RearCap",
		Vector3.new(thick * 1.1, thick * 1.1, 0.1),
		at(o.X, o.Y + s.Y * 0.16, o.Z + s.Z / 2 - 0.04),
		DARK,
		{ shape = "Knurl" }
	)
	b.add(
		"FrontCap",
		Vector3.new(thick * 1.06, thick * 1.06, 0.06),
		at(o.X, o.Y + s.Y * 0.16, o.Z - s.Z / 2 + 0.03),
		DARK,
		{ shape = "Ring", fine = true }
	)
	b.add(
		"Lower",
		Vector3.new(s.X * 0.72, s.Y * 0.42, s.Z * 0.48),
		at(o.X, o.Y - s.Y * 0.28, o.Z + s.Z * 0.2),
		look.furniture,
		{ role = "furniture", shape = "Soft" }
	)
	if magazine then
		well(b, item, magazine, look.body, o.Y - s.Y * 0.05, s.Y * 0.5)
	end
	b.add(
		"CockingTube",
		Vector3.new(0.09, 0.09, s.Z * 0.62),
		at(o.X, o.Y + s.Y * 0.4, o.Z - s.Z * 0.62),
		look.body,
		{ role = "body", shape = "Bored" }
	)
	b.add(
		"CockingHandle",
		Vector3.new(0.05, 0.05, 0.14),
		at(o.X - 0.09, o.Y + s.Y * 0.44, o.Z - s.Z * 0.66) * ACROSS,
		DARK,
		{ shape = "Knurl", group = "Bolt" }
	)
	action(b, item, o.Z - s.Z * 0.05, 1)
end

-- A tall flat-sided box with cut corners and pressed panels.
local function slab(b: Builder, item: PartSpec, look: Look, magazine: Magazine)
	local s, o = item.size, item.offset
	b.add(
		"Upper",
		Vector3.new(s.X * 0.88, s.Y * 0.98, s.Z * 0.86),
		at(o.X, o.Y, o.Z + s.Z * 0.07),
		look.body,
		{ role = "body", shape = "SoftLong" }
	)
	b.add(
		"Side",
		Vector3.new(s.X, s.Y * 0.5, s.Z * 0.7),
		at(o.X, o.Y + s.Y * 0.08, o.Z + s.Z * 0.02),
		shade(look.body, -0.12),
		{ role = "body", shape = "Soft" }
	)
	b.add(
		"Nose",
		Vector3.new(s.X * 0.8, s.Y * 0.88, s.Z * 0.2),
		at(o.X, o.Y + s.Y * 0.02, o.Z - s.Z * 0.42) * UPSIDE_DOWN,
		look.body,
		{ role = "body", shape = "Wedge" }
	)
	if magazine then
		well(b, item, magazine, shade(look.body, -0.12), o.Y - s.Y * 0.34, s.Y * 0.46)
	end
	b.add(
		"SidePanel",
		Vector3.new(s.X * 0.93, s.Y * 0.24, s.Z * 0.36),
		at(o.X, o.Y - s.Y * 0.32, o.Z + s.Z * 0.24),
		shade(look.body, -0.3),
		{ role = "body", fine = true, shape = "Soft" }
	)
	for _, z in { -0.26, -0.18, -0.1 } do
		b.add(
			"SidePress",
			Vector3.new(s.X * 1.02, s.Y * 0.3, 0.03),
			at(o.X, o.Y + s.Y * 0.06, o.Z + s.Z * z) * CFrame.Angles(0.35, 0, 0),
			RUBBER,
			{ fine = true, shape = "Soft" }
		)
	end
	action(b, item, o.Z + s.Z * 0.06, -1)
	topRail(b, o.X, o.Y + s.Y * 0.485, o.Z + s.Z * 0.04, s.X * 0.46, s.Z * 0.84)
end

-- A round bolt action lying in the stock.
local function boltAction(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local metal = look.metal or GunParts.BARREL
	local bedding = if look.wood then "Wood" else "Plastic"
	b.add("Upper", Vector3.new(s.X * 0.9, s.Y * 0.62, s.Z * 0.8), at(o.X, o.Y + s.Y * 0.18, o.Z), metal, {
		role = "body",
		shape = "Cylinder",
	})
	b.add(
		"RecoilRing",
		Vector3.new(s.X * 0.98, s.Y * 0.68, 0.09),
		at(o.X, o.Y + s.Y * 0.18, o.Z - s.Z * 0.39),
		DARK,
		{ shape = "Ring" }
	)
	b.add(
		"Bedding",
		Vector3.new(s.X * 1.06, s.Y * 0.52, s.Z * 1.06),
		at(o.X, o.Y - s.Y * 0.22, o.Z),
		look.furniture,
		{ role = "furniture", material = bedding, shape = "Bevel" }
	)
	b.add(
		"BeddingTaper",
		Vector3.new(s.X * 0.8, s.Y * 0.24, s.Z * 0.9),
		at(o.X, o.Y - s.Y * 0.48, o.Z - s.Z * 0.04),
		look.furniture,
		{ role = "furniture", material = bedding, shape = "SoftLong" }
	)
	for _, z in { -0.36, 0.34 } do
		b.add(
			"BeddingBolt",
			Vector3.new(0.05, 0.05, s.X * 1.09),
			at(o.X, o.Y - s.Y * 0.22, o.Z + s.Z * z) * ACROSS,
			STEEL,
			{ fine = true, shape = "Cylinder" }
		)
	end
	b.add(
		"Shroud",
		Vector3.new(s.X * 0.62, s.Y * 0.44, 0.17),
		at(o.X, o.Y + s.Y * 0.18, o.Z + s.Z * 0.46),
		DARK,
		{ shape = "Knurl", group = "Bolt" }
	)
	action(b, item, o.Z - s.Z * 0.02, 1)
	topRail(b, o.X, o.Y + s.Y * 0.47, o.Z, s.X * 0.42, s.Z * 0.7)
end

-- A smooth metal frame with a loading gate, an outside hammer and a loop lever.
local function lever(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Upper", Vector3.new(s.X * 0.8, s.Y, s.Z * 0.94), CFrame.new(o), look.body, {
		role = "body",
		shape = "Bevel",
	})
	b.add("Side", Vector3.new(s.X * 0.92, s.Y * 0.68, s.Z * 0.76), CFrame.new(o), shade(look.body, 0.08), {
		role = "body",
		shape = "Soft",
	})
	b.add(
		"Tang",
		Vector3.new(s.X * 0.62, s.Y * 0.42, s.Z * 0.34),
		at(o.X, o.Y - s.Y * 0.1, o.Z + s.Z * 0.56) * CFrame.Angles(0.24, 0, 0),
		look.body,
		{ role = "body", shape = "Soft" }
	)
	b.add( -- the carrier block under the frame
		"Carrier",
		Vector3.new(s.X * 0.5, s.Y * 0.2, s.Z * 0.5),
		at(o.X, o.Y - s.Y * 0.5, o.Z - s.Z * 0.08),
		DARK,
		{ shape = "Soft" }
	)
	b.add(
		"LoadingGate",
		Vector3.new(0.018, s.Y * 0.26, s.Z * 0.26),
		at(o.X + s.X * 0.465, o.Y - s.Y * 0.12, o.Z - s.Z * 0.06),
		STEEL,
		{ fine = true, shape = "Soft" }
	)
	b.add(
		"Hammer",
		Vector3.new(0.05, 0.13, 0.055),
		at(o.X, o.Y + s.Y * 0.5, o.Z + s.Z * 0.42) * CFrame.Angles(0.5, 0, 0),
		DARK,
		{ shape = "Soft" }
	)
	b.add(
		"HammerSpur",
		Vector3.new(0.045, 0.045, 0.06),
		at(o.X, o.Y + s.Y * 0.5 + 0.06, o.Z + s.Z * 0.42 + 0.06) * ACROSS,
		DARK,
		{ fine = true, shape = "Knurl" }
	)
	action(b, item, o.Z - s.Z * 0.1, 0)
end

-- A short silver frame, scrolled side plates, a top lever and two hammers.
local function breakAction(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Upper", Vector3.new(s.X * 0.9, s.Y * 0.9, s.Z), CFrame.new(o), look.body, {
		role = "body",
		shape = "Bevel",
	})
	b.add(
		"Belly",
		Vector3.new(s.X * 0.8, s.Y * 0.5, s.Z * 0.7),
		at(o.X, o.Y - s.Y * 0.36, o.Z - s.Z * 0.1),
		look.body,
		{ role = "body", shape = "Cylinder" }
	)
	b.add(
		"HingePin",
		Vector3.new(0.07, 0.07, s.X * 0.96),
		at(o.X, o.Y - s.Y * 0.32, o.Z - s.Z * 0.38) * ACROSS,
		STEEL,
		{ fine = true, shape = "Knurl" }
	)
	for _, side in { -1, 1 } do
		b.add(
			"SidePlate",
			Vector3.new(0.024, s.Y * 0.6, s.Z * 0.74),
			at(o.X + side * s.X * 0.45, o.Y + s.Y * 0.02, o.Z + s.Z * 0.08),
			shade(look.body, 0.25),
			{ fine = true, shape = "Soft" }
		)
		b.add(
			"PlateScrew",
			Vector3.new(0.04, 0.04, 0.03),
			at(o.X + side * (s.X * 0.45 + 0.012), o.Y + s.Y * 0.06, o.Z + s.Z * 0.28) * ACROSS,
			DARK,
			{ fine = true, shape = "Cylinder" }
		)
		b.add(
			"Hammer",
			Vector3.new(0.04, 0.13, 0.055),
			at(o.X + side * 0.055, o.Y + s.Y * 0.52, o.Z + s.Z * 0.36) * CFrame.Angles(0.55, 0, 0),
			DARK,
			{ shape = "Soft" }
		)
	end
	b.add(
		"TopLever",
		Vector3.new(0.055, 0.03, 0.21),
		at(o.X, o.Y + s.Y * 0.47, o.Z + s.Z * 0.12) * CFrame.Angles(0, 0.25, 0),
		STEEL,
		{ fine = true, shape = "Soft" }
	)
end

-- A smooth moulded shell from the barrel to the shoulder, with a hand hole.
local function pdw(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Upper",
		Vector3.new(s.X * 0.9, s.Y * 0.64, s.Z * 1.5),
		at(o.X, o.Y + s.Y * 0.16, o.Z + s.Z * 0.2),
		look.body,
		{ role = "body", material = "Plastic", shape = "SoftLong" }
	)
	b.add(
		"Shell",
		Vector3.new(s.X, s.Y * 0.38, s.Z * 1.3),
		at(o.X, o.Y + s.Y * 0.1, o.Z + s.Z * 0.2),
		shade(look.body, 0.06),
		{ role = "body", material = "Plastic", shape = "Bevel" }
	)
	b.add( -- the hand hole in front of the grip
		"FrontLoop",
		Vector3.new(s.X * 0.72, s.Y * 1.02, s.Z * 0.48),
		at(o.X, o.Y - s.Y * 0.56, o.Z - s.Z * 0.26),
		look.furniture,
		{ role = "furniture", shape = "Guard" }
	)
	b.add(
		"Heel",
		Vector3.new(s.X * 0.82, s.Y * 0.86, s.Z * 0.42),
		at(o.X, o.Y - s.Y * 0.42, o.Z + s.Z * 0.74),
		look.body,
		{ role = "body", material = "Plastic", shape = "Soft" }
	)
	b.add(
		"HeelPanel",
		Vector3.new(s.X * 0.86, s.Y * 0.4, s.Z * 0.24),
		at(o.X, o.Y - s.Y * 0.42, o.Z + s.Z * 0.74),
		look.furniture,
		{ role = "furniture", fine = true, shape = "GripPlate" }
	)
	b.add(
		"ShellSeam",
		Vector3.new(s.X * 1.01, 0.012, s.Z * 1.26),
		at(o.X, o.Y + s.Y * 0.1, o.Z + s.Z * 0.2),
		RUBBER,
		{ fine = true }
	)
	for _, z in { -0.3, 0.1, 0.62 } do
		b.add(
			"ShellScrew",
			Vector3.new(0.045, 0.045, s.X * 1.02),
			at(o.X, o.Y + s.Y * 0.04, o.Z + s.Z * z) * ACROSS,
			STEEL,
			{ fine = true, shape = "Cylinder" }
		)
	end
	action(b, item, o.Z - s.Z * 0.18, -1)
end

-- A long rifle with its action behind the grip.
local function bullpup(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local dark = look.furniture
	b.add("Upper", Vector3.new(s.X * 0.9, s.Y * 0.5, s.Z), at(o.X, o.Y + s.Y * 0.24, o.Z), look.body, {
		role = "body",
		material = "Plastic",
		shape = "Bevel",
	})
	b.add(
		"RearBody",
		Vector3.new(s.X, s.Y * 0.95, s.Z * 0.42),
		at(o.X, o.Y - s.Y * 0.06, o.Z + s.Z * 0.29),
		look.body,
		{ role = "body", material = "Plastic", shape = "Soft" }
	)
	b.add(
		"RearSlope",
		Vector3.new(s.X * 0.94, s.Y * 0.46, s.Z * 0.24),
		at(o.X, o.Y - s.Y * 0.28, o.Z - s.Z * 0.02) * UPSIDE_DOWN * CFrame.Angles(0, math.pi, 0),
		look.body,
		{ role = "body", material = "Plastic", shape = "Wedge" }
	)
	b.add(
		"FrontBody",
		Vector3.new(s.X * 0.96, s.Y * 0.46, s.Z * 0.38),
		at(o.X, o.Y - s.Y * 0.08, o.Z - s.Z * 0.31),
		dark,
		{ role = "furniture", shape = "SlotGuard" }
	)
	b.add(
		"Spine",
		Vector3.new(s.X * 0.5, s.Y * 0.1, s.Z * 0.9),
		at(o.X, o.Y + s.Y * 0.5, o.Z),
		dark,
		{ role = "furniture", shape = "SoftLong" }
	)
	b.add(
		"CheekPad",
		Vector3.new(s.X * 0.8, s.Y * 0.14, s.Z * 0.26),
		at(o.X, o.Y + s.Y * 0.5, o.Z + s.Z * 0.33),
		RUBBER,
		{ shape = "Soft" }
	)
	b.add(
		"ButtPad",
		Vector3.new(s.X * 0.94, s.Y * 1.05, 0.08),
		at(o.X, o.Y - s.Y * 0.05, o.Z + s.Z / 2 + 0.03),
		RUBBER,
		{ shape = "Pad" }
	)
	b.add(
		"BodySeam",
		Vector3.new(s.X * 1.01, 0.012, s.Z * 0.4),
		at(o.X, o.Y + s.Y * 0.02, o.Z + s.Z * 0.29),
		RUBBER,
		{ fine = true }
	)
	action(b, item, o.Z + s.Z * 0.24, -1)
	topRail(b, o.X, o.Y + s.Y * 0.54, o.Z - s.Z * 0.12, s.X * 0.46, s.Z * 0.56)
end

-- Spare shells in a holder on the left side.
local function shellHolder(b: Builder, item: PartSpec)
	local s, o = item.size, item.offset
	b.add("ShellHolder", Vector3.new(0.035, s.Y * 0.62, s.Z * 0.52), at(o.X - s.X * 0.5, o.Y, o.Z), DARK, {
		shape = "Soft",
	})
	for index = 0, 4 do
		local z = o.Z - s.Z * 0.2 + index * s.Z * 0.1
		local upright = at(o.X - s.X * 0.5 - 0.05, 0, z) * CFrame.Angles(math.pi / 2, 0, 0)
		b.add(
			"Shell",
			Vector3.new(0.085, 0.085, s.Y * 0.6),
			at(0, o.Y + 0.02, 0) * upright,
			Color3.fromRGB(176, 44, 36),
			{ shape = "Cylinder", material = "Plastic", fine = index % 2 == 1 }
		)
		b.add(
			"ShellBase",
			Vector3.new(0.09, 0.09, 0.05),
			at(0, o.Y - s.Y * 0.28, 0) * upright,
			GunParts.BRASS,
			{ shape = "Cylinder", fine = true }
		)
	end
end

local DRAWERS: { [string]: (b: Builder, item: PartSpec, look: Look, magazine: Magazine) -> () } = {
	Modern = modern,
	Stamped = stamped,
	Tube = tube,
	Slab = slab,
	Action = boltAction,
	Lever = lever,
	Break = breakAction,
	Pdw = pdw,
	Bullpup = bullpup,
}

function GunReceivers.draw(b: Builder, item: PartSpec, look: Look, magazine: Magazine)
	local kind: string = if look.receiver then look.receiver else "Modern"
	DRAWERS[kind](b, item, look, magazine)
	if magazine and look.receiver ~= "Pdw" then
		b.add(
			"MagazineRelease",
			Vector3.new(0.045, 0.045, 0.03),
			at(
				item.offset.X + item.size.X * 0.44,
				item.offset.Y - item.size.Y * 0.2,
				magazine.offset.Z + magazine.size.Z / 2 + 0.08
			) * ACROSS,
			STEEL,
			{ fine = true, shape = "Knurl" }
		)
	end
	if has(look, "Shells") then
		shellHolder(b, item)
	end
end

return GunReceivers
