--!strict
-- What the hands and shoulder touch: handguards, pumps, grips, stocks and
-- magazines, each in several styles, so guns can be told apart by outline.

local GunParts = require(script.Parent.GunParts)

local GunFurniture = {}

local at, shade = GunParts.at, GunParts.shade
local DARK, STEEL, RUBBER, BRASS = GunParts.DARK, GunParts.STEEL, GunParts.RUBBER, GunParts.BRASS
local ACROSS = GunParts.ACROSS
local GRIP_LEAN = math.rad(-14)
-- Where the lips and the foot of a CurvedMagazine sit in its box (see GunShapes).
local CURVE_DEPTH, CURVE_LIP, CURVE_FOOT = 1.59, 0.186, -0.122

type Builder = GunParts.Builder
type Fitted = GunParts.Fitted
type Group = GunParts.Group
type Look = GunParts.Look
type Options = GunParts.Options
type PartSpec = GunParts.PartSpec
type Shape = GunParts.Shape

local function furniture(look: Look, shape: Shape, group: Group?): Options
	return {
		group = group,
		role = "furniture",
		material = if look.wood then "Wood" else "Plastic",
		shape = shape,
	}
end

-- Eight sided and hollow, with slots right through to the barrel.
local function slimGuard(b: Builder, item: PartSpec, look: Look, group: Group?)
	local s, o = item.size, item.offset
	b.add(item.name, s, CFrame.new(o), look.furniture, furniture(look, "SlotGuard", group))
	b.add(
		"GuardCollar",
		Vector3.new(s.X * 1.04, s.Y * 1.04, 0.07),
		at(o.X, o.Y, o.Z + s.Z / 2 - 0.03),
		DARK,
		{ group = group, shape = "Bevel" }
	)
	GunParts.rail(b, at(o.X, o.Y + s.Y * 0.47, o.Z), s.X * 0.5, s.Z * 0.96, { group = group })
	b.add(
		"SlingLoop",
		Vector3.new(0.03, 0.09, 0.09),
		at(o.X - s.X * 0.5, o.Y - s.Y * 0.1, o.Z + s.Z * 0.3),
		STEEL,
		{ fine = true, group = group, shape = "Guard" }
	)
end

-- Toothed rails on all four sides.
local function quadGuard(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local core = Vector3.new(s.X * 0.78, s.Y * 0.78, s.Z)
	b.add("Handguard", core, CFrame.new(o), look.furniture, furniture(look, "SlotGuard"))
	b.add(
		"GuardCollar",
		Vector3.new(s.X * 0.9, s.Y * 0.9, 0.08),
		at(o.X, o.Y, o.Z + s.Z / 2 - 0.03),
		DARK,
		{ shape = "Bevel" }
	)
	for index = 0, 3 do
		local turn = CFrame.new(o) * CFrame.Angles(0, 0, index * math.pi / 2)
		local half = (if index % 2 == 0 then core.Y else core.X) / 2
		GunParts.rail(b, turn * at(0, half - 0.004, 0), s.X * 0.42, s.Z * 0.92)
	end
	for _, side in { -1, 1 } do -- rubber covers where the hand goes
		b.add(
			"RailCover",
			Vector3.new(0.035, s.Y * 0.4, s.Z * 0.44),
			at(o.X + side * s.X * 0.56, o.Y, o.Z + s.Z * 0.08),
			RUBBER,
			{ fine = true, shape = "Soft" }
		)
	end
end

-- A round handguard with rings, wider at the back.
local function ribbedGuard(b: Builder, item: PartSpec, look: Look, group: Group?)
	local s, o = item.size, item.offset
	b.add(item.name, s, CFrame.new(o), look.furniture, furniture(look, "Grooved", group))
	for _, z in { -0.5, 0.5 } do
		b.add(
			"GuardBand",
			Vector3.new(s.X * 1.08, s.Y * 1.08, 0.06),
			at(o.X, o.Y, o.Z + s.Z * z),
			DARK,
			{ group = group, shape = "Ring" }
		)
	end
	b.add( -- a flat for the fingers along each side
		"GuardFlat",
		Vector3.new(s.X * 1.05, s.Y * 0.34, s.Z * 0.7),
		CFrame.new(o),
		shade(look.furniture, -0.2),
		{ group = group, role = "furniture", fine = true, shape = "Soft" }
	)
end

-- A carved fore-end under the barrel, a slim cover over it, and a steel band.
local function woodGuard(b: Builder, item: PartSpec, look: Look, group: Group?)
	local s, o = item.size, item.offset
	b.add(
		item.name,
		Vector3.new(s.X, s.Y * 0.74, s.Z),
		at(o.X, o.Y - s.Y * 0.16, o.Z),
		look.furniture,
		furniture(look, "Forend", group)
	)
	b.add(
		"GuardTop",
		Vector3.new(s.X * 0.78, s.Y * 0.42, s.Z * 0.9),
		at(o.X, o.Y + s.Y * 0.28, o.Z + s.Z * 0.04),
		shade(look.furniture, -0.1),
		furniture(look, "Bevel", group)
	)
	for _, z in { -0.46, 0.48 } do
		b.add(
			"Band",
			Vector3.new(s.X * 0.98, s.Y * 0.94, 0.055),
			at(o.X, o.Y - s.Y * 0.04, o.Z + s.Z * z),
			STEEL,
			{ group = group, shape = "Bevel" }
		)
	end
end

-- A drilled metal jacket over the barrel, and a grip under it.
local function shroud(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Handguard",
		Vector3.new(s.X * 0.92, s.X * 0.92, s.Z),
		at(o.X, o.Y + s.Y * 0.1, o.Z),
		look.metal or DARK,
		{ shape = "HoleTube", role = "metal" }
	)
	b.add(
		"HandguardUnder",
		Vector3.new(s.X, s.Y * 0.56, s.Z * 0.82),
		at(o.X, o.Y - s.Y * 0.3, o.Z + s.Z * 0.08),
		look.furniture,
		furniture(look, "Forend")
	)
	b.add(
		"JacketRing",
		Vector3.new(s.X, s.X, 0.06),
		at(o.X, o.Y + s.Y * 0.1, o.Z - s.Z / 2 + 0.03),
		DARK,
		{ shape = "Ring" }
	)
end

function GunFurniture.handguard(b: Builder, item: PartSpec, look: Look, group: Group?)
	local kind = look.handguard or "Slim"
	if kind == "Quad" then
		quadGuard(b, item, look)
	elseif kind == "Ribbed" then
		ribbedGuard(b, item, look, group)
	elseif kind == "Wood" then
		woodGuard(b, item, look, group)
	elseif kind == "Shroud" then
		shroud(b, item, look)
	else
		slimGuard(b, item, look, group)
	end
end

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

function GunFurniture.magazine(b: Builder, item: PartSpec, look: Look, fitted: Fitted)
	local bottom = at(item.offset.X, item.offset.Y - item.size.Y / 2, item.offset.Z)
	if item.name == "BeltBoxMagazine" then
		beltBox(b, item, look)
		magazineAids(b, item, bottom, item.size.Y, fitted)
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

function GunFurniture.triggerGuard(b: Builder, y: number, z: number, color: Color3)
	b.add("TriggerGuard", Vector3.new(0.055, 0.17, 0.3), at(0, y - 0.07, z), color, { shape = "Guard" })
	b.add(
		"Trigger",
		Vector3.new(0.028, 0.11, 0.05),
		at(0, y - 0.05, z + 0.02) * CFrame.Angles(math.rad(10), 0, 0),
		STEEL,
		{ fine = true, shape = "Trigger" }
	)
end

function GunFurniture.grip(b: Builder, item: PartSpec, look: Look, hasReceiver: boolean)
	local s, o = item.size, item.offset
	local lean = CFrame.new(o) * CFrame.Angles(GRIP_LEAN, 0, 0)
	b.add("Grip", Vector3.new(s.X * 0.92, s.Y * 1.04, s.Z), lean, look.furniture, furniture(look, "Grip"))
	b.add(
		"GripPanel",
		Vector3.new(s.X * 1.02, s.Y * 0.56, s.Z * 0.56),
		lean * at(0, -s.Y * 0.06, s.Z * 0.03),
		if look.wood then shade(look.furniture, -0.12) else RUBBER,
		{
			role = if look.wood then "furniture" else nil,
			material = if look.wood then "Wood" else "Rubber",
			shape = "GripPlate",
			fine = true,
		}
	)
	b.add(
		"GripBase",
		Vector3.new(s.X * 0.96, 0.04, s.Z * 1.02),
		lean * at(0, -s.Y * 0.52, 0),
		DARK,
		{ fine = true, shape = "Soft" }
	)
	if hasReceiver then
		GunFurniture.triggerGuard(b, o.Y + s.Y / 2 - 0.02, o.Z - s.Z / 2 - 0.1, DARK)
	end
end

local function buttPad(b: Builder, frame: CFrame, width: number, height: number)
	b.add("ButtPad", Vector3.new(width, height, 0.07), frame, RUBBER, { shape = "Pad" })
end

-- A solid stock dropping to the shoulder; wood or plastic.
local function solidStock(b: Builder, item: PartSpec, look: Look, drop: number)
	local s, o = item.size, item.offset
	local lean = CFrame.new(o) * CFrame.Angles(math.rad(drop), 0, 0) * at(0, -s.Y * 0.16, 0)
	b.add(
		"Stock",
		Vector3.new(s.X * 0.86, s.Y * 0.98, s.Z),
		lean,
		look.furniture,
		furniture(look, "StockSolid")
	)
	for _, side in { -1, 1 } do -- where the sling fastens
		b.add(
			"SlingStud",
			Vector3.new(0.045, 0.045, 0.02),
			lean * at(side * s.X * 0.42, -s.Y * 0.18, s.Z * 0.3) * ACROSS,
			STEEL,
			{ fine = true, shape = "Knurl" }
		)
	end
	buttPad(b, lean * at(0, 0, s.Z / 2 + 0.025), s.X * 0.88, s.Y)
end

-- A tube with a sliding block on it.
local function collapsible(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("BufferTube", Vector3.new(0.115, 0.115, s.Z), at(o.X, o.Y + s.Y * 0.2, o.Z), DARK, {
		shape = "Cylinder",
	})
	b.add("CastleNut", Vector3.new(0.15, 0.15, 0.05), at(o.X, o.Y + s.Y * 0.2, o.Z - s.Z * 0.42), DARK, {
		shape = "Knurl",
		fine = true,
	})
	local z = o.Z + s.Z * 0.17
	b.add(
		"Stock",
		Vector3.new(s.X * 0.9, s.Y * 1.02, s.Z * 0.66),
		at(o.X, o.Y - s.Y * 0.08, z),
		look.furniture,
		furniture(look, "StockSlide")
	)
	b.add(
		"StockLever",
		Vector3.new(0.045, 0.04, 0.17),
		at(o.X, o.Y - s.Y * 0.2, z - s.Z * 0.16),
		DARK,
		{ fine = true, shape = "Soft" }
	)
	buttPad(b, at(o.X, o.Y - s.Y * 0.08, o.Z + s.Z / 2 + 0.02), s.X * 0.86, s.Y * 1.04)
end

-- An open frame with a cheek piece on top.
local function skeleton(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Stock",
		Vector3.new(s.X * 0.46, s.Y * 1.02, s.Z),
		at(o.X, o.Y - s.Y * 0.08, o.Z),
		look.metal or DARK,
		{ role = "metal", shape = "StockFrame" }
	)
	b.add(
		"CheekPiece",
		Vector3.new(s.X * 0.66, 0.08, s.Z * 0.46),
		at(o.X, o.Y + s.Y * 0.4, o.Z + s.Z * 0.12),
		look.furniture,
		furniture(look, "Soft")
	)
	b.add(
		"StockHinge",
		Vector3.new(0.09, 0.09, s.Y * 0.7),
		at(o.X, o.Y + s.Y * 0.05, o.Z - s.Z * 0.48) * CFrame.Angles(math.pi / 2, 0, 0),
		STEEL,
		{ fine = true, shape = "Knurl" }
	)
	buttPad(b, at(o.X, o.Y - s.Y * 0.08, o.Z + s.Z / 2 + 0.02), s.X * 0.72, s.Y * 1.06)
end

-- Two thin wires and a bent end.
local function wire(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local metal = look.metal or STEEL
	for _, x in { -0.075, 0.075 } do
		b.add("StockWire", Vector3.new(0.04, 0.04, s.Z), at(o.X + x, o.Y + s.Y * 0.2, o.Z), metal, {
			shape = "Cylinder",
			role = "metal",
		})
	end
	b.add("StockClamp", Vector3.new(0.22, 0.09, 0.08), at(o.X, o.Y + s.Y * 0.2, o.Z - s.Z * 0.3), DARK, {
		shape = "Soft",
	})
	b.add(
		"StockEnd",
		Vector3.new(0.2, s.Y * 1.1, 0.055),
		at(o.X, o.Y - s.Y * 0.16, o.Z + s.Z / 2),
		metal,
		{ role = "metal", shape = "Soft" }
	)
	buttPad(b, at(o.X, o.Y - s.Y * 0.16, o.Z + s.Z / 2 + 0.04), 0.17, s.Y)
end

-- A precision stock: adjustable cheek riser and butt on rods.
local function chassis(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Stock",
		Vector3.new(s.X * 0.62, s.Y * 1.04, s.Z * 0.92),
		at(o.X, o.Y - s.Y * 0.12, o.Z - s.Z * 0.02),
		look.furniture,
		furniture(look, "StockFrame")
	)
	b.add(
		"CheekRiser",
		Vector3.new(s.X * 0.84, s.Y * 0.24, s.Z * 0.46),
		at(o.X, o.Y + s.Y * 0.5, o.Z + s.Z * 0.02),
		RUBBER,
		{ shape = "Bevel" }
	)
	for _, z in { -0.1, 0.14 } do
		b.add(
			"RiserPost",
			Vector3.new(0.045, 0.045, s.Y * 0.2),
			at(o.X, o.Y + s.Y * 0.4, o.Z + s.Z * z) * CFrame.Angles(math.pi / 2, 0, 0),
			STEEL,
			{ fine = true, shape = "Cylinder" }
		)
	end
	b.add(
		"RiserKnob",
		Vector3.new(0.09, 0.09, 0.05),
		at(o.X + s.X * 0.36, o.Y + s.Y * 0.28, o.Z + s.Z * 0.02) * ACROSS,
		DARK,
		{ fine = true, shape = "Knurl" }
	)
	for _, y in { 0.2, -0.36 } do -- the rods the butt slides on
		b.add(
			"ButtRod",
			Vector3.new(0.05, 0.05, 0.14),
			at(o.X, o.Y + s.Y * y, o.Z + s.Z * 0.46),
			STEEL,
			{ fine = true, shape = "Cylinder" }
		)
	end
	buttPad(b, at(o.X, o.Y - s.Y * 0.1, o.Z + s.Z / 2 + 0.03), s.X * 0.86, s.Y * 1.12)
end

-- One piece with a hole for the thumb, joining the grip.
local function thumbhole(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Stock",
		Vector3.new(s.X * 0.86, s.Y * 1.24, s.Z * 1.04),
		at(o.X, o.Y - s.Y * 0.18, o.Z - s.Z * 0.01),
		look.furniture,
		furniture(look, "StockThumb")
	)
	b.add(
		"CheekPiece",
		Vector3.new(s.X * 0.96, s.Y * 0.26, s.Z * 0.42),
		at(o.X, o.Y + s.Y * 0.34, o.Z + s.Z * 0.14),
		shade(look.furniture, 0.06),
		furniture(look, "Soft")
	)
	buttPad(b, at(o.X, o.Y - s.Y * 0.18, o.Z + s.Z / 2 + 0.03), s.X * 0.88, s.Y * 1.24)
end

function GunFurniture.stock(b: Builder, item: PartSpec, look: Look, fitted: Fitted)
	local kind = look.stock or "Collapsible"
	if kind == "Wood" then
		solidStock(b, item, look, 7)
	elseif kind == "Fixed" then
		solidStock(b, item, look, 2)
	elseif kind == "Skeleton" then
		skeleton(b, item, look)
	elseif kind == "Wire" then
		wire(b, item, look)
	elseif kind == "Chassis" then
		chassis(b, item, look)
	elseif kind == "Thumbhole" then
		thumbhole(b, item, look)
	elseif kind == "Stub" then
		local s, o = item.size, item.offset
		buttPad(b, at(o.X, o.Y, o.Z + s.Z / 2), s.X, s.Y)
	else
		collapsible(b, item, look)
	end
	if fitted.HeavyStock or fitted.PrecisionStock then
		local s, o = item.size, item.offset
		b.add(
			"CheekRest",
			Vector3.new(s.X * 0.8, 0.075, s.Z * 0.5),
			at(o.X, o.Y + s.Y * 0.46, o.Z + s.Z * 0.12),
			RUBBER,
			{ shape = "Bevel" }
		)
		if fitted.HeavyStock then -- a weight in the butt
			b.add(
				"StockWeight",
				Vector3.new(s.X * 1.02, s.Y * 0.5, s.Z * 0.22),
				at(o.X, o.Y - s.Y * 0.2, o.Z + s.Z * 0.34),
				DARK,
				{ shape = "Soft" }
			)
		end
	end
end

return GunFurniture
