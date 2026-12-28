--!strict
-- Every kind of magazine: boxes, curved ones, drums, a pan, a belt box, a tube
-- under the barrel, and one that sticks out of the side. All of it is in the
-- Magazine group, so it comes away in a reload.

local GunParts = require(script.Parent.GunParts)

local GunMagazines = {}

local at, shade = GunParts.at, GunParts.shade
local DARK, STEEL, BRASS = GunParts.DARK, GunParts.STEEL, GunParts.BRASS
local ACROSS = GunParts.ACROSS
-- Where the lips and the foot of a CurvedMagazine sit in its box (see GunShapes).
local CURVE_DEPTH, CURVE_LIP, CURVE_FOOT = 1.59, 0.186, -0.122

type Builder = GunParts.Builder
type Fitted = GunParts.Fitted
type Look = GunParts.Look
type Options = GunParts.Options
type PartSpec = GunParts.PartSpec

-- A drum hanging where a box magazine would.
local function drum(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local across = CFrame.new(o) * ACROSS
	b.add("Drum", Vector3.new(0.46, 0.46, s.X * 1.5), across, look.furniture, {
		group = "Magazine",
		role = "furniture",
		shape = "Grooved",
	})
	b.add("DrumRim", Vector3.new(0.4, 0.4, s.X * 1.58), across, DARK, {
		group = "Magazine",
		shape = "Ring",
	})
	b.add("DrumHub", Vector3.new(0.16, 0.16, s.X * 1.66), across, STEEL, {
		group = "Magazine",
		shape = "Knurl",
	})
	b.add(
		"DrumNeck",
		Vector3.new(s.X, s.Y * 0.4, s.Z),
		at(o.X, o.Y + s.Y * 0.36, o.Z),
		look.furniture,
		{ group = "Magazine", role = "furniture", shape = "Magazine" }
	)
end

local function beltBox(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(item.name, s, CFrame.new(o), look.furniture, {
		group = "Magazine",
		role = "furniture",
		material = "Metal",
		shape = "Soft",
	})
	b.add("BoxLid", Vector3.new(s.X * 1.05, 0.06, s.Z * 1.05), at(o.X, o.Y + s.Y / 2, o.Z), DARK, {
		group = "Magazine",
		shape = "Soft",
	})
	for _, z in { -0.24, 0.24 } do
		b.add(
			"BoxRib",
			Vector3.new(s.X * 1.03, s.Y * 0.84, 0.05),
			at(o.X, o.Y, o.Z + s.Z * z),
			shade(look.furniture, -0.25),
			{ group = "Magazine", fine = true, shape = "Soft" }
		)
	end
	b.add(
		"BoxLatch",
		Vector3.new(0.03, 0.12, 0.08),
		at(o.X - s.X * 0.52, o.Y + s.Y * 0.4, o.Z),
		STEEL,
		{ group = "Magazine", fine = true, shape = "Soft" }
	)
	for index = 1, 7 do -- the belt climbing into the receiver
		b.add(
			"BeltRound",
			Vector3.new(0.045, 0.045, 0.26),
			at(o.X - s.X * 0.42 + index * 0.02, o.Y + s.Y / 2 + index * 0.038, o.Z),
			BRASS,
			{ fine = true, group = "Magazine", shape = "Cylinder" }
		)
	end
end

-- See-through, lying along the top of the gun.
local function topMagazine(b: Builder, item: PartSpec)
	local s, o = item.size, item.offset
	b.add(item.name, s, CFrame.new(o), Color3.fromRGB(120, 104, 70), {
		group = "Magazine",
		transparency = 0.35,
		material = "SmoothPlastic",
		shape = "Bevel",
	})
	b.add("TopRounds", Vector3.new(s.X * 0.62, s.Y * 0.62, s.Z * 0.86), CFrame.new(o), BRASS, {
		group = "Magazine",
		shape = "Grooved",
	})
	b.add("TopEnd", Vector3.new(s.X * 1.04, s.Y * 1.04, 0.09), at(o.X, o.Y, o.Z + s.Z / 2), DARK, {
		group = "Magazine",
		shape = "Soft",
	})
end

-- A quick-pull tab under the magazine, or tape around a fast one.
local function magazineAids(b: Builder, item: PartSpec, foot: CFrame, height: number, fitted: Fitted)
	local s = item.size
	if fitted.QuickPull then
		b.add("PullTab", Vector3.new(0.035, 0.16, 0.1), foot * at(0, -0.09, 0), GunParts.TAPE, {
			group = "Magazine",
			material = "Fabric",
			shape = "Guard",
		})
	elseif fitted.FastMag then
		local band = math.min(height * 0.42, 0.2)
		b.add(
			"MagazineTape",
			Vector3.new(s.X * 1.1, band, s.Z * 1.08),
			foot * at(0, height * 0.12 + band / 2, 0),
			GunParts.TAPE,
			{ group = "Magazine", material = "Fabric", shape = "Magazine" }
		)
	end
end

-- A gun's own drum, in the size its plan gives: two pressed steel halves with a
-- ribbed face and a winding key.
local function roundDrum(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local across = CFrame.new(o) * ACROSS
	b.add("Drum", Vector3.new(s.Y, s.Y, s.X * 0.82), across, shade(look.body, -0.1), {
		group = "Magazine",
		role = "metal",
		shape = "Cylinder",
	})
	b.add("DrumFace", Vector3.new(s.Y * 0.84, s.Y * 0.84, s.X), across, shade(look.body, -0.28), {
		group = "Magazine",
		role = "metal",
		shape = "Grooved",
	})
	b.add("DrumKey", Vector3.new(0.13, 0.13, s.X * 1.14), across, STEEL, {
		group = "Magazine",
		shape = "Knurl",
	})
	b.add("DrumNeck", Vector3.new(0.14, s.Y * 0.4, 0.24), at(o.X, o.Y + s.Y * 0.52, o.Z), DARK, {
		group = "Magazine",
		shape = "Magazine",
	})
end

-- A flat pan lying on top of the gun, dished towards the rim.
local function pan(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local flat = CFrame.new(o) * CFrame.Angles(math.pi / 2, 0, 0)
	local options: Options = { group = "Magazine", role = "metal", shape = "Cylinder" }
	b.add(
		"Pan",
		Vector3.new(s.X, s.Z, s.Y * 0.62),
		flat * at(0, 0, s.Y * 0.16),
		shade(look.body, -0.1),
		options
	)
	b.add("PanTop", Vector3.new(s.X * 0.74, s.Z * 0.74, s.Y), flat, shade(look.body, -0.25), options)
	b.add(
		"PanNeck",
		Vector3.new(0.18, 0.12, 0.2),
		at(o.X, o.Y - s.Y * 0.5 - 0.02, o.Z),
		DARK,
		{ shape = "Soft" }
	)
	b.add("PanHub", Vector3.new(0.14, 0.14, s.Y * 1.08), flat, STEEL, { group = "Magazine", shape = "Knurl" })
	for index = 0, 5 do -- pressed ribs, like the spokes of a wheel
		b.add(
			"PanRib",
			Vector3.new(s.X * 0.96, 0.022, 0.03),
			at(o.X, o.Y + s.Y * 0.2, o.Z) * CFrame.Angles(0, index * math.pi / 6, 0),
			shade(look.body, -0.35),
			{ group = "Magazine", fine = true }
		)
	end
end

-- A straight magazine lying out to the left.
local function sideMagazine(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local lying = CFrame.new(o) * CFrame.Angles(0, 0, -math.pi / 2)
	local color = if GunParts.has(look, "SteelMagazine")
		then GunParts.BARREL
		else shade(look.furniture, -0.12)
	b.add(item.name, Vector3.new(s.Y, s.X, s.Z), lying, color, {
		group = "Magazine",
		role = "furniture",
		material = "Metal",
		shape = "Magazine",
	})
	b.add("MagazineBase", Vector3.new(0.05, s.Y * 1.2, s.Z * 1.14), at(o.X - s.X / 2, o.Y, o.Z), DARK, {
		group = "Magazine",
		shape = "Soft",
	})
	b.add(
		"SideWell",
		Vector3.new(0.16, s.Y * 1.35, s.Z * 1.25),
		at(o.X + s.X / 2 - 0.02, o.Y, o.Z),
		look.body,
		{
			role = "body",
			shape = "Soft",
		}
	)
end

-- A long ribbed tube under the barrel, with a cap at each end.
local function helical(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(item.name, s, CFrame.new(o), shade(look.furniture, -0.1), {
		group = "Magazine",
		role = "furniture",
		shape = "Grooved",
	})
	for _, z in { -0.5, 0.5 } do
		b.add("HelicalCap", Vector3.new(s.X * 1.06, s.Y * 1.06, 0.08), at(o.X, o.Y, o.Z + s.Z * z), DARK, {
			group = "Magazine",
			shape = "Knurl",
		})
	end
	b.add("HelicalLatch", Vector3.new(0.07, 0.1, 0.12), at(o.X, o.Y - s.Y * 0.5, o.Z + s.Z * 0.42), STEEL, {
		group = "Magazine",
		fine = true,
		shape = "Soft",
	})
end

type Drawer = (b: Builder, item: PartSpec, look: Look) -> ()
local SPECIAL: { [string]: Drawer } = {
	BeltBoxMagazine = beltBox,
	DrumMagazine = roundDrum,
	PanMagazine = pan,
	SideMagazine = sideMagazine,
	HelicalMagazine = helical,
}

-- Where a pull tab or tape goes on the unusual magazines: hanging off the end
-- that is pulled.
local function aidFrame(item: PartSpec): CFrame
	local s, o = item.size, item.offset
	if item.name == "PanMagazine" then
		return at(o.X - s.X / 2, o.Y + 0.02, o.Z)
	elseif item.name == "SideMagazine" then
		return at(o.X - s.X / 2, o.Y, o.Z) * CFrame.Angles(0, 0, -math.pi / 2)
	end
	return at(o.X, o.Y - s.Y / 2, o.Z)
end

function GunMagazines.draw(b: Builder, item: PartSpec, look: Look, fitted: Fitted)
	local special = SPECIAL[item.name]
	if special then
		special(b, item, look)
		magazineAids(b, item, aidFrame(item), item.size.Y, fitted)
		return
	elseif fitted.DrumMag then
		drum(b, item, look)
		return
	elseif item.name == "TopMagazine" then
		topMagazine(b, item)
		if fitted.QuickPull then
			b.add(
				"PullTab",
				Vector3.new(0.035, 0.1, 0.14),
				at(item.offset.X, item.offset.Y + 0.02, item.offset.Z + item.size.Z / 2 + 0.1),
				GunParts.TAPE,
				{ group = "Magazine", material = "Fabric", shape = "Guard" }
			)
		elseif fitted.FastMag then
			b.add(
				"MagazineTape",
				Vector3.new(item.size.X * 1.08, item.size.Y * 1.12, 0.16),
				at(item.offset.X, item.offset.Y, item.offset.Z + item.size.Z * 0.28),
				GunParts.TAPE,
				{ group = "Magazine", material = "Fabric", shape = "Soft" }
			)
		end
		return
	end
	local s, o = item.size, item.offset
	local steel = GunParts.has(look, "SteelMagazine")
	local options: Options = {
		group = "Magazine",
		role = "furniture",
		material = if steel then "Metal" else "Plastic",
	}
	local color = if steel then GunParts.BARREL else shade(look.furniture, -0.12)
	local height = s.Y * (if fitted.ExtendedMag then 1.35 else 1)
	-- Magazines lean forward a little; curved ones sweep forward as well.
	local lips = at(o.X, o.Y + s.Y / 2, o.Z) * CFrame.Angles(math.rad(4), 0, 0)
	local foot = lips * at(0, -height, 0)
	if item.name == "CurvedMagazine" then
		local depth = s.Z * CURVE_DEPTH
		options.shape = "CurvedMagazine"
		local middle = lips * at(0, -height / 2, -depth * CURVE_LIP)
		b.add(item.name, Vector3.new(s.X, height, depth), middle, color, options)
		foot *= at(0, 0, depth * (CURVE_FOOT - CURVE_LIP))
	else
		options.shape = "Magazine"
		b.add(item.name, Vector3.new(s.X, height, s.Z), lips * at(0, -height / 2, 0), color, options)
	end
	b.add("MagazineBase", Vector3.new(s.X * 1.18, 0.065, s.Z * 1.12), foot, DARK, {
		group = "Magazine",
		material = "Plastic",
		shape = "Soft",
	})
	magazineAids(b, item, foot, height, fitted)
	b.add("TopRound", Vector3.new(s.X * 0.5, s.X * 0.5, s.Z * 0.8), lips * at(0, 0.02, 0), BRASS, {
		group = "Magazine", -- seen when the magazine is out of the gun
		fine = true,
		shape = "Cylinder",
	})
end

return GunMagazines
