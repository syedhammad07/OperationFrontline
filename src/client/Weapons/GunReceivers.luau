--!strict
-- The middle of a gun, where most of its character is: a modern rifle's split
-- upper and lower, a stamped receiver with a round dust cover, a tube, a boxy
-- slab, a bolt action in its stock, a lever gun's brass frame, a break action,
-- a bullpup or a PDW shell. Each fills the block the plan gives it.

local GunParts = require(script.Parent.GunParts)

local GunReceivers = {}

local at, shade, has = GunParts.at, GunParts.shade, GunParts.has
local DARK, STEEL = GunParts.DARK, GunParts.STEEL
local ACROSS = GunParts.ACROSS

type Builder = GunParts.Builder
type Look = GunParts.Look
type PartSpec = GunParts.PartSpec
type Magazine = PartSpec?

-- Small parts nearly every action has: port, bolt, charging handle, selector, pins.
local function action(b: Builder, item: PartSpec, port: number, handleSide: number)
	local s, o = item.size, item.offset
	local side = o.X + s.X * 0.48
	b.add(
		"Port",
		Vector3.new(0.012, s.Y * 0.22, s.Z * 0.22),
		at(side, o.Y + s.Y * 0.2, port),
		DARK,
		{ fine = true }
	)
	b.add("BoltFace", Vector3.new(0.016, s.Y * 0.15, s.Z * 0.18), at(side, o.Y + s.Y * 0.2, port), STEEL, {
		fine = true,
		group = "Bolt",
		material = "Metal",
	})
	b.add(
		"ChargingHandle",
		Vector3.new(0.1, 0.04, 0.05),
		at(o.X + handleSide * (s.X * 0.48 + 0.04), o.Y + s.Y * 0.24, port + 0.16),
		DARK,
		{ fine = true, group = "Bolt" }
	)
	b.add(
		"Selector",
		Vector3.new(0.014, 0.028, 0.1),
		at(o.X - s.X * 0.45, o.Y - s.Y * 0.14, o.Z + s.Z * 0.24) * CFrame.Angles(0.4, 0, 0),
		STEEL,
		{ fine = true, material = "Metal" }
	)
	for _, z in { -0.3, 0.38 } do
		b.add(
			"Pin",
			Vector3.new(0.032, 0.032, s.X * 0.9),
			at(o.X, o.Y - s.Y * 0.2, o.Z + s.Z * z) * ACROSS,
			STEEL,
			{ fine = true, shape = "Cylinder", material = "Metal" }
		)
	end
end

local function topRail(b: Builder, x: number, top: number, z: number, width: number, length: number)
	b.add("TopRail", Vector3.new(width, 0.024, length), at(x, top + 0.012, z), DARK)
	local count = math.min(math.floor(length / 0.1), 14)
	for index = 1, count do
		b.add(
			"RailTooth",
			Vector3.new(width * 1.18, 0.018, 0.048),
			at(x, top + 0.031, z - length / 2 + (index - 0.5) * length / count),
			DARK,
			{ fine = true }
		)
	end
end

-- Split upper and lower, a flared magazine well, a forward assist, a flat top.
local function modern(b: Builder, item: PartSpec, look: Look, magazine: Magazine)
	local s, o = item.size, item.offset
	local lower = shade(look.body, -0.18)
	local front = o.Z - s.Z / 2
	b.add("Upper", Vector3.new(s.X * 0.92, s.Y * 0.46, s.Z), at(o.X, o.Y + s.Y * 0.18, o.Z), look.body, {
		role = "body",
	})
	b.add(
		"UpperCrown",
		Vector3.new(s.X * 0.58, s.Y * 0.1, s.Z * 0.98),
		at(o.X, o.Y + s.Y * 0.45, o.Z),
		shade(look.body, 0.06),
		{ role = "body" }
	)
	b.add(
		"Lower",
		Vector3.new(s.X * 0.8, s.Y * 0.4, s.Z * 0.6),
		at(o.X, o.Y - s.Y * 0.22, o.Z + s.Z * 0.18),
		lower,
		{ role = "body" }
	)
	if magazine then
		local depth = magazine.size.Z + 0.1
		b.add(
			"MagazineWell",
			Vector3.new(math.max(s.X * 0.96, magazine.size.X + 0.05), s.Y * 0.62, depth),
			at(o.X, o.Y - s.Y * 0.33, magazine.offset.Z),
			lower,
			{ role = "body" }
		)
		b.add(
			"WellFront",
			Vector3.new(s.X * 0.7, s.Y * 0.4, 0.16),
			at(o.X, o.Y - s.Y * 0.24, magazine.offset.Z - depth / 2 - 0.08),
			lower,
			{ role = "body", shape = "Wedge" }
		)
	end
	b.add(
		"ForwardAssist",
		Vector3.new(0.06, 0.06, 0.12),
		at(o.X + s.X * 0.48, o.Y + s.Y * 0.18, o.Z + s.Z * 0.3) * CFrame.Angles(0, -0.5, 0),
		DARK,
		{ fine = true, shape = "Cylinder" }
	)
	b.add(
		"PanelLine",
		Vector3.new(s.X * 0.93, 0.012, s.Z * 0.98),
		at(o.X, o.Y - s.Y * 0.05, o.Z),
		DARK,
		{ fine = true }
	)
	action(b, item, front + s.Z * 0.42, -1)
	topRail(b, o.X, o.Y + s.Y / 2, o.Z, s.X * 0.42, s.Z * 0.92)
end

-- A thin stamped box under a round, ribbed dust cover, with a long selector lever.
local function stamped(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Lower", Vector3.new(s.X * 0.84, s.Y * 0.62, s.Z), at(o.X, o.Y - s.Y * 0.14, o.Z), look.body, {
		role = "body",
	})
	b.add(
		"DustCover",
		Vector3.new(s.X * 0.86, s.Y * 0.62, s.Z * 0.72),
		at(o.X, o.Y + s.Y * 0.2, o.Z + s.Z * 0.13),
		shade(look.body, 0.07),
		{ role = "body", shape = "Cylinder" }
	)
	b.add(
		"RearSightBlock",
		Vector3.new(s.X * 0.6, s.Y * 0.4, s.Z * 0.24),
		at(o.X, o.Y + s.Y * 0.3, o.Z - s.Z * 0.36),
		look.body,
		{ role = "body" }
	)
	for index = 0, 5 do
		b.add(
			"CoverRib",
			Vector3.new(s.X * 0.9, s.Y * 0.65, 0.022),
			at(o.X, o.Y + s.Y * 0.2, o.Z - s.Z * 0.15 + index * s.Z * 0.11),
			shade(look.body, -0.25),
			{ fine = true, shape = "Cylinder" }
		)
	end
	for index = 0, 3 do
		b.add(
			"Rivet",
			Vector3.new(0.028, 0.028, s.X * 0.88),
			at(o.X, o.Y - s.Y * (0.05 + 0.2 * (index % 2)), o.Z - s.Z * (0.44 - 0.07 * (index // 2))) * ACROSS,
			STEEL,
			{ fine = true, shape = "Cylinder", material = "Metal" }
		)
	end
	b.add(
		"SelectorLever",
		Vector3.new(0.014, 0.045, s.Z * 0.34),
		at(o.X + s.X * 0.44, o.Y - s.Y * 0.04, o.Z + s.Z * 0.16) * CFrame.Angles(-0.12, 0, 0),
		DARK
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
	b.add(
		"RearCap",
		Vector3.new(thick * 1.1, thick * 1.1, 0.09),
		at(o.X, o.Y + s.Y * 0.16, o.Z + s.Z / 2 - 0.04),
		DARK,
		{ shape = "Cylinder" }
	)
	b.add(
		"Lower",
		Vector3.new(s.X * 0.7, s.Y * 0.42, s.Z * 0.48),
		at(o.X, o.Y - s.Y * 0.28, o.Z + s.Z * 0.2),
		look.furniture,
		{ role = "furniture" }
	)
	if magazine then
		b.add(
			"MagazineWell",
			Vector3.new(s.X * 0.76, s.Y * 0.5, magazine.size.Z + 0.08),
			at(o.X, o.Y - s.Y * 0.3, magazine.offset.Z),
			look.body,
			{ role = "body" }
		)
	end
	b.add(
		"CockingTube",
		Vector3.new(0.09, 0.09, s.Z * 0.62),
		at(o.X, o.Y + s.Y * 0.4, o.Z - s.Z * 0.62),
		look.body,
		{ role = "body", shape = "Cylinder" }
	)
	b.add(
		"CockingHandle",
		Vector3.new(0.045, 0.045, 0.13),
		at(o.X - 0.09, o.Y + s.Y * 0.44, o.Z - s.Z * 0.66) * ACROSS,
		DARK,
		{ shape = "Cylinder", group = "Bolt" }
	)
	action(b, item, o.Z - s.Z * 0.05, 1)
end

-- A tall flat-sided box with cut corners and pressed panels.
local function slab(b: Builder, item: PartSpec, look: Look, magazine: Magazine)
	local s, o = item.size, item.offset
	b.add(
		"Upper",
		Vector3.new(s.X * 0.86, s.Y * 0.98, s.Z * 0.86),
		at(o.X, o.Y, o.Z + s.Z * 0.07),
		look.body,
		{
			role = "body",
		}
	)
	b.add(
		"Side",
		Vector3.new(s.X, s.Y * 0.56, s.Z * 0.7),
		at(o.X, o.Y + s.Y * 0.06, o.Z + s.Z * 0.02),
		shade(look.body, -0.12),
		{ role = "body" }
	)
	b.add(
		"Nose",
		Vector3.new(s.X * 0.84, s.Y * 0.92, s.Z * 0.2),
		at(o.X, o.Y + s.Y * 0.02, o.Z - s.Z * 0.42) * CFrame.Angles(0, 0, math.pi),
		look.body,
		{ role = "body", shape = "Wedge" }
	)
	if magazine then
		b.add(
			"MagazineWell",
			Vector3.new(magazine.size.X + 0.07, s.Y * 0.44, magazine.size.Z + 0.09),
			at(o.X, o.Y - s.Y * 0.56, magazine.offset.Z),
			shade(look.body, -0.12),
			{ role = "body" }
		)
	end
	for index = 0, 2 do
		b.add(
			"SidePress",
			Vector3.new(s.X * 1.02, s.Y * 0.07, s.Z * 0.3),
			at(o.X, o.Y - s.Y * (0.02 + index * 0.1), o.Z + s.Z * 0.12),
			DARK,
			{ fine = true }
		)
	end
	action(b, item, o.Z - s.Z * 0.12, -1)
	topRail(b, o.X, o.Y + s.Y / 2, o.Z, s.X * 0.4, s.Z * 0.8)
end

-- A round bolt action lying in the stock.
local function boltAction(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local metal = look.metal or GunParts.BARREL
	b.add("Upper", Vector3.new(s.X * 0.9, s.Y * 0.62, s.Z * 0.8), at(o.X, o.Y + s.Y * 0.18, o.Z), metal, {
		role = "body",
		shape = "Cylinder",
		material = "Metal",
	})
	b.add(
		"Bedding",
		Vector3.new(s.X * 1.04, s.Y * 0.5, s.Z * 1.06),
		at(o.X, o.Y - s.Y * 0.22, o.Z),
		look.furniture,
		{ role = "furniture", material = if look.wood then "Wood" else "SmoothPlastic" }
	)
	b.add(
		"BeddingTaper",
		Vector3.new(s.X * 0.8, s.Y * 0.2, s.Z * 0.9),
		at(o.X, o.Y - s.Y * 0.5, o.Z - s.Z * 0.04),
		look.furniture,
		{ role = "furniture", material = if look.wood then "Wood" else "SmoothPlastic" }
	)
	b.add(
		"Shroud",
		Vector3.new(s.X * 0.62, s.Y * 0.42, 0.16),
		at(o.X, o.Y + s.Y * 0.18, o.Z + s.Z * 0.46),
		DARK,
		{ shape = "Cylinder", group = "Bolt" }
	)
	action(b, item, o.Z - s.Z * 0.02, 1)
	topRail(b, o.X, o.Y + s.Y / 2, o.Z, s.X * 0.4, s.Z * 0.7)
end

-- A smooth metal frame with a loading gate, an outside hammer and a loop lever.
local function lever(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Upper", Vector3.new(s.X * 0.8, s.Y, s.Z * 0.9), CFrame.new(o), look.body, {
		role = "body",
		material = "Metal",
	})
	b.add("Side", Vector3.new(s.X * 0.94, s.Y * 0.74, s.Z * 0.72), CFrame.new(o), shade(look.body, 0.08), {
		role = "body",
		material = "Metal",
	})
	b.add(
		"Tang",
		Vector3.new(s.X * 0.6, s.Y * 0.4, s.Z * 0.34),
		at(o.X, o.Y - s.Y * 0.1, o.Z + s.Z * 0.56) * CFrame.Angles(0.24, 0, 0),
		look.body,
		{ role = "body", material = "Metal" }
	)
	b.add(
		"LoadingGate",
		Vector3.new(0.014, s.Y * 0.24, s.Z * 0.24),
		at(o.X + s.X * 0.48, o.Y - s.Y * 0.12, o.Z - s.Z * 0.06),
		STEEL,
		{ fine = true, material = "Metal" }
	)
	b.add(
		"Hammer",
		Vector3.new(0.05, 0.12, 0.05),
		at(o.X, o.Y + s.Y * 0.5, o.Z + s.Z * 0.42) * CFrame.Angles(0.5, 0, 0),
		DARK
	)
	action(b, item, o.Z - s.Z * 0.1, 0)
end

-- A short silver frame, scrolled side plates, a top lever and two hammers.
local function breakAction(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("Upper", Vector3.new(s.X * 0.9, s.Y * 0.9, s.Z), CFrame.new(o), look.body, {
		role = "body",
		material = "Metal",
	})
	b.add(
		"Belly",
		Vector3.new(s.X * 0.8, s.Y * 0.5, s.Z * 0.7),
		at(o.X, o.Y - s.Y * 0.36, o.Z - s.Z * 0.1),
		look.body,
		{ role = "body", material = "Metal", shape = "Cylinder" }
	)
	for _, side in { -1, 1 } do
		b.add(
			"SidePlate",
			Vector3.new(0.02, s.Y * 0.6, s.Z * 0.72),
			at(o.X + side * s.X * 0.46, o.Y + s.Y * 0.02, o.Z + s.Z * 0.08),
			shade(look.body, 0.25),
			{ fine = true, material = "Metal" }
		)
		b.add(
			"Hammer",
			Vector3.new(0.04, 0.12, 0.05),
			at(o.X + side * 0.055, o.Y + s.Y * 0.52, o.Z + s.Z * 0.36) * CFrame.Angles(0.55, 0, 0),
			DARK
		)
	end
	b.add(
		"TopLever",
		Vector3.new(0.05, 0.025, 0.2),
		at(o.X, o.Y + s.Y * 0.47, o.Z + s.Z * 0.12) * CFrame.Angles(0, 0.25, 0),
		STEEL,
		{ fine = true, material = "Metal" }
	)
end

-- A smooth moulded shell from the barrel to the shoulder, with a hand hole.
local function pdw(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Upper",
		Vector3.new(s.X * 0.9, s.Y * 0.62, s.Z * 1.5),
		at(o.X, o.Y + s.Y * 0.16, o.Z + s.Z * 0.2),
		look.body,
		{
			role = "body",
		}
	)
	b.add(
		"Shell",
		Vector3.new(s.X, s.Y * 0.36, s.Z * 1.3),
		at(o.X, o.Y + s.Y * 0.1, o.Z + s.Z * 0.2),
		shade(look.body, 0.06),
		{ role = "body" }
	)
	b.add(
		"FrontLoop",
		Vector3.new(s.X * 0.7, s.Y * 0.95, 0.13),
		at(o.X, o.Y - s.Y * 0.55, o.Z - s.Z * 0.5) * CFrame.Angles(-0.25, 0, 0),
		look.furniture,
		{ role = "furniture" }
	)
	b.add(
		"FrontLoopFoot",
		Vector3.new(s.X * 0.66, 0.1, s.Z * 0.4),
		at(o.X, o.Y - s.Y * 1.02, o.Z - s.Z * 0.24),
		look.furniture,
		{ role = "furniture" }
	)
	b.add(
		"Heel",
		Vector3.new(s.X * 0.8, s.Y * 0.8, s.Z * 0.42),
		at(o.X, o.Y - s.Y * 0.44, o.Z + s.Z * 0.74),
		look.body,
		{ role = "body" }
	)
	action(b, item, o.Z - s.Z * 0.18, -1)
end

-- A long rifle with its action behind the grip.
local function bullpup(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local dark = look.furniture
	b.add("Upper", Vector3.new(s.X * 0.9, s.Y * 0.5, s.Z), at(o.X, o.Y + s.Y * 0.24, o.Z), look.body, {
		role = "body",
	})
	b.add(
		"RearBody",
		Vector3.new(s.X, s.Y * 0.95, s.Z * 0.42),
		at(o.X, o.Y - s.Y * 0.06, o.Z + s.Z * 0.29),
		look.body,
		{ role = "body" }
	)
	b.add(
		"RearSlope",
		Vector3.new(s.X * 0.96, s.Y * 0.46, s.Z * 0.24),
		at(o.X, o.Y - s.Y * 0.28, o.Z - s.Z * 0.02)
			* CFrame.Angles(0, 0, math.pi)
			* CFrame.Angles(0, math.pi, 0),
		look.body,
		{ role = "body", shape = "Wedge" }
	)
	b.add(
		"FrontBody",
		Vector3.new(s.X * 0.94, s.Y * 0.42, s.Z * 0.36),
		at(o.X, o.Y - s.Y * 0.1, o.Z - s.Z * 0.3),
		dark,
		{ role = "furniture" }
	)
	b.add(
		"Spine",
		Vector3.new(s.X * 0.5, s.Y * 0.1, s.Z * 0.9),
		at(o.X, o.Y + s.Y * 0.5, o.Z),
		dark,
		{ role = "furniture" }
	)
	b.add(
		"ButtPad",
		Vector3.new(s.X * 0.94, s.Y * 1.05, 0.07),
		at(o.X, o.Y - s.Y * 0.05, o.Z + s.Z / 2 + 0.03),
		GunParts.RUBBER
	)
	for index = 0, 3 do
		b.add(
			"Vent",
			Vector3.new(s.X * 0.96, s.Y * 0.1, 0.06),
			at(o.X, o.Y - s.Y * 0.06, o.Z - s.Z * 0.42 + index * 0.11),
			DARK,
			{ fine = true }
		)
	end
	action(b, item, o.Z + s.Z * 0.24, -1)
	topRail(b, o.X, o.Y + s.Y * 0.54, o.Z - s.Z * 0.12, s.X * 0.4, s.Z * 0.56)
end

function GunReceivers.draw(b: Builder, item: PartSpec, look: Look, magazine: Magazine)
	local kind = look.receiver or "Modern"
	if kind == "Stamped" then
		stamped(b, item, look)
	elseif kind == "Tube" then
		tube(b, item, look, magazine)
	elseif kind == "Slab" then
		slab(b, item, look, magazine)
	elseif kind == "Action" then
		boltAction(b, item, look)
	elseif kind == "Lever" then
		lever(b, item, look)
	elseif kind == "Break" then
		breakAction(b, item, look)
	elseif kind == "Pdw" then
		pdw(b, item, look)
	elseif kind == "Bullpup" then
		bullpup(b, item, look)
	else
		modern(b, item, look, magazine)
	end
	if has(look, "Shells") then -- spare shells on the side
		local s, o = item.size, item.offset
		b.add("ShellHolder", Vector3.new(0.03, s.Y * 0.62, s.Z * 0.5), at(o.X - s.X * 0.5, o.Y, o.Z), DARK)
		for index = 0, 4 do
			local z = o.Z - s.Z * 0.2 + index * s.Z * 0.1
			b.add(
				"Shell",
				Vector3.new(0.085, 0.085, s.Y * 0.6),
				at(o.X - s.X * 0.5 - 0.05, o.Y + 0.02, z) * CFrame.Angles(math.pi / 2, 0, 0),
				Color3.fromRGB(176, 44, 36),
				{
					shape = "Cylinder",
					fine = index % 2 == 1,
				}
			)
			b.add(
				"ShellBase",
				Vector3.new(0.09, 0.09, 0.05),
				at(o.X - s.X * 0.5 - 0.05, o.Y - s.Y * 0.28, z) * CFrame.Angles(math.pi / 2, 0, 0),
				GunParts.BRASS,
				{
					shape = "Cylinder",
					fine = true,
					material = "Metal",
				}
			)
		end
	end
end

return GunReceivers
