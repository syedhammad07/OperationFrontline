--!strict
-- What the hands and shoulder touch: handguards, pumps, grips, stocks and
-- magazines, each in several styles, so guns can be told apart by outline.

local GunParts = require(script.Parent.GunParts)

local GunFurniture = {}

local at, shade = GunParts.at, GunParts.shade
local DARK, STEEL, RUBBER, BRASS = GunParts.DARK, GunParts.STEEL, GunParts.RUBBER, GunParts.BRASS
local ACROSS = GunParts.ACROSS
local GRIP_LEAN = math.rad(-14)

type Builder = GunParts.Builder
type Fitted = GunParts.Fitted
type Group = GunParts.Group
type Look = GunParts.Look
type Options = GunParts.Options
type PartSpec = GunParts.PartSpec

local function furniture(look: Look, group: Group?): Options
	return {
		group = group,
		role = "furniture",
		material = if look.wood then "Wood" else "SmoothPlastic",
	}
end

local function slimGuard(b: Builder, item: PartSpec, look: Look, group: Group?)
	local s, o = item.size, item.offset
	local color, options = look.furniture, furniture(look, group)
	b.add(item.name, Vector3.new(s.X * 0.7, s.Y, s.Z), CFrame.new(o), color, options)
	b.add(`{item.name}Side`, Vector3.new(s.X, s.Y * 0.6, s.Z * 0.99), CFrame.new(o), color, options)
	local slots = math.clamp(math.floor(s.Z / 0.15), 2, 6)
	for index = 1, slots do
		local z = o.Z - s.Z / 2 + (index - 0.5) * s.Z / slots
		for _, y in { -0.14, 0.16 } do -- two rows of long slots
			b.add(
				"Vent",
				Vector3.new(s.X * 1.02, s.Y * 0.12, s.Z / slots * 0.62),
				at(o.X, o.Y + s.Y * y, z),
				DARK,
				{ fine = true, group = group }
			)
		end
	end
end

-- Toothed rails on all four sides.
local function quadGuard(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Handguard",
		Vector3.new(s.X * 0.76, s.Y * 0.76, s.Z),
		CFrame.new(o),
		look.furniture,
		furniture(look)
	)
	b.add("SideRail", Vector3.new(s.X * 1.04, s.Y * 0.3, s.Z * 0.94), CFrame.new(o), DARK)
	b.add("UpDownRail", Vector3.new(s.X * 0.32, s.Y * 1.04, s.Z * 0.94), CFrame.new(o), DARK)
	local teeth = math.clamp(math.floor(s.Z / 0.09), 3, 9)
	for index = 1, teeth do
		local z = o.Z - s.Z * 0.47 + (index - 0.5) * s.Z * 0.94 / teeth
		b.add("SideTooth", Vector3.new(s.X * 1.14, s.Y * 0.36, 0.036), at(o.X, o.Y, z), DARK, { fine = true })
	end
end

-- A round handguard with rings, wider at the back.
local function ribbedGuard(b: Builder, item: PartSpec, look: Look, group: Group?)
	local s, o = item.size, item.offset
	local options = furniture(look, group)
	options.shape = "Cylinder"
	b.add(item.name, Vector3.new(s.X, s.Y, s.Z), CFrame.new(o), look.furniture, options)
	local rings = math.clamp(math.floor(s.Z / 0.08), 3, 8)
	for index = 1, rings do
		local z = o.Z - s.Z / 2 + (index - 0.5) * s.Z / rings
		b.add(
			"Ring",
			Vector3.new(s.X * 1.08, s.Y * 1.08, 0.03),
			at(o.X, o.Y, z),
			shade(look.furniture, -0.35),
			{ fine = index % 2 == 0, group = group, shape = "Cylinder" }
		)
	end
end

-- Two wooden halves around the barrel, swelling where the hand goes.
local function woodGuard(b: Builder, item: PartSpec, look: Look, group: Group?)
	local s, o = item.size, item.offset
	local options = furniture(look, group)
	b.add(
		item.name,
		Vector3.new(s.X * 0.86, s.Y * 0.66, s.Z),
		at(o.X, o.Y - s.Y * 0.14, o.Z),
		look.furniture,
		options
	)
	b.add(
		"Palm",
		Vector3.new(s.X, s.Y * 0.46, s.Z * 0.62),
		at(o.X, o.Y - s.Y * 0.2, o.Z + s.Z * 0.06),
		shade(look.furniture, 0.08),
		options
	)
	b.add(
		"Band",
		Vector3.new(s.X * 0.92, s.Y * 0.78, 0.05),
		at(o.X, o.Y - s.Y * 0.1, o.Z - s.Z / 2 + 0.02),
		STEEL,
		{
			group = group,
			material = "Metal",
		}
	)
	for index = 0, 2 do
		b.add(
			"Grain",
			Vector3.new(s.X * 1.01, 0.014, s.Z * 0.5),
			at(o.X, o.Y - s.Y * (0.08 + 0.11 * index), o.Z + s.Z * 0.06),
			shade(look.furniture, -0.35),
			{ fine = true, group = group }
		)
	end
end

-- A metal jacket full of holes over the barrel.
local function shroud(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add(
		"Handguard",
		Vector3.new(s.X * 0.86, s.X * 0.86, s.Z),
		at(o.X, o.Y + s.Y * 0.1, o.Z),
		look.metal or DARK,
		{
			shape = "Cylinder",
			role = "metal",
			material = "Metal",
		}
	)
	b.add(
		"HandguardUnder",
		Vector3.new(s.X, s.Y * 0.5, s.Z * 0.8),
		at(o.X, o.Y - s.Y * 0.28, o.Z + s.Z * 0.08),
		look.furniture,
		furniture(look)
	)
	local holes = math.clamp(math.floor(s.Z / 0.14), 2, 6)
	for index = 1, holes do
		local z = o.Z - s.Z / 2 + (index - 0.5) * s.Z / holes
		b.add(
			"Hole",
			Vector3.new(0.07, 0.07, s.X * 0.89),
			at(o.X, o.Y + s.Y * 0.14, z) * ACROSS,
			RUBBER,
			{ fine = true, shape = "Cylinder" }
		)
	end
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
	b.add("Drum", Vector3.new(0.46, 0.46, s.X * 1.5), CFrame.new(o) * ACROSS, look.furniture, {
		group = "Magazine",
		role = "furniture",
		shape = "Cylinder",
	})
	b.add("DrumHub", Vector3.new(0.16, 0.16, s.X * 1.62), CFrame.new(o) * ACROSS, DARK, {
		group = "Magazine",
		shape = "Cylinder",
	})
end

local function beltBox(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local group: Options = { group = "Magazine", role = "furniture" }
	b.add(item.name, s, CFrame.new(o), look.furniture, group)
	b.add(
		"BoxLid",
		Vector3.new(s.X * 1.04, 0.04, s.Z * 1.04),
		at(o.X, o.Y + s.Y / 2, o.Z),
		DARK,
		{ group = "Magazine" }
	)
	b.add("BoxStrap", Vector3.new(s.X * 1.03, s.Y * 0.9, 0.06), CFrame.new(o), shade(look.furniture, -0.3), {
		group = "Magazine",
		fine = true,
	})
	for index = 1, 7 do -- the belt climbing into the receiver
		b.add(
			"BeltRound",
			Vector3.new(0.045, 0.045, 0.26),
			at(o.X - s.X * 0.42 + index * 0.02, o.Y + s.Y / 2 + index * 0.038, o.Z),
			BRASS,
			{ fine = true, group = "Magazine", shape = "Cylinder", material = "Metal" }
		)
	end
end

function GunFurniture.magazine(b: Builder, item: PartSpec, look: Look, fitted: Fitted)
	local s, o = item.size, item.offset
	local color = if GunParts.has(look, "SteelMagazine")
		then GunParts.BARREL
		else shade(look.furniture, -0.12)
	local group: Options = { group = "Magazine", role = "furniture" }
	if item.name == "BeltBoxMagazine" then
		beltBox(b, item, look)
		return
	elseif fitted.DrumMag then
		drum(b, item, look)
		return
	elseif item.name == "TopMagazine" then -- see-through, lying along the top
		b.add(item.name, s, CFrame.new(o), Color3.fromRGB(120, 104, 70), {
			group = "Magazine",
			transparency = 0.35,
		})
		b.add("TopRounds", Vector3.new(s.X * 0.62, s.Y * 0.62, s.Z * 0.86), CFrame.new(o), BRASS, {
			group = "Magazine",
			material = "Metal",
		})
		b.add("TopEnd", Vector3.new(s.X * 1.04, s.Y * 1.04, 0.09), at(o.X, o.Y, o.Z + s.Z / 2), DARK, {
			group = "Magazine",
		})
		return
	end
	-- Straight magazines lean forward a little; curved ones bend further down.
	local curved = item.name == "CurvedMagazine"
	local segments = if curved then 4 else 2
	local height = s.Y * (if fitted.ExtendedMag then 1.35 else 1) / segments
	local lean = if curved then math.rad(9) else math.rad(2)
	local cursor = at(o.X, o.Y + s.Y / 2, o.Z) * CFrame.Angles(math.rad(4), 0, 0)
	for index = 1, segments do
		b.add(
			if index == 1 then item.name else `{item.name}{index}`,
			Vector3.new(s.X, height * 1.12, s.Z),
			cursor * at(0, -height / 2, 0),
			color,
			group
		)
		for rib = 0, 1 do
			b.add(
				"MagazineRib",
				Vector3.new(s.X * 1.06, 0.02, s.Z * 0.8),
				cursor * at(0, -height * (0.35 + rib * 0.4), 0),
				DARK,
				{ fine = true, group = "Magazine" }
			)
		end
		cursor *= at(0, -height, 0) * CFrame.Angles(lean, 0, 0)
	end
	b.add("MagazineBase", Vector3.new(s.X * 1.16, 0.05, s.Z * 1.1), cursor, DARK, { group = "Magazine" })
end

function GunFurniture.grip(b: Builder, item: PartSpec, look: Look, hasReceiver: boolean)
	local s, o = item.size, item.offset
	local lean = CFrame.new(o) * CFrame.Angles(GRIP_LEAN, 0, 0)
	local options = furniture(look)
	b.add("Grip", Vector3.new(s.X * 0.8, s.Y, s.Z * 0.85), lean, look.furniture, options)
	b.add("GripPanel", Vector3.new(s.X, s.Y * 0.8, s.Z * 0.55), lean, look.furniture, options)
	b.add(
		"GripBase",
		Vector3.new(s.X * 0.9, 0.035, s.Z * 0.95),
		lean * at(0, -s.Y / 2, 0),
		DARK,
		{ fine = true }
	)
	for index = 0, 3 do
		b.add(
			"GripRidge",
			Vector3.new(s.X * 1.03, 0.012, s.Z * 0.5),
			lean * at(0, s.Y * (0.22 - index * 0.16), 0),
			shade(look.furniture, -0.4),
			{ fine = true }
		)
	end
	if not hasReceiver then
		return
	end
	local z = o.Z - s.Z / 2 - 0.1
	local y = o.Y + s.Y / 2 - 0.02
	b.add("GuardBottom", Vector3.new(0.05, 0.02, 0.24), at(0, y - 0.13, z), DARK)
	b.add("GuardFront", Vector3.new(0.05, 0.13, 0.02), at(0, y - 0.07, z - 0.12), DARK, { fine = true })
	b.add(
		"Trigger",
		Vector3.new(0.025, 0.09, 0.022),
		at(0, y - 0.06, z + 0.02) * CFrame.Angles(math.rad(14), 0, 0),
		STEEL,
		{ fine = true, material = "Metal" }
	)
end

local function buttPad(b: Builder, frame: CFrame, width: number, height: number)
	b.add("ButtPad", Vector3.new(width, height, 0.055), frame, RUBBER)
end

-- A solid stock dropping to the shoulder; wood or plastic.
local function solidStock(b: Builder, item: PartSpec, look: Look, drop: number)
	local s, o = item.size, item.offset
	local options = furniture(look)
	local lean = CFrame.new(o) * CFrame.Angles(math.rad(drop), 0, 0)
	b.add("Stock", Vector3.new(s.X * 0.8, s.Y * 0.6, s.Z), lean, look.furniture, options)
	b.add(
		"StockToe",
		Vector3.new(s.X * 0.78, s.Y * 0.5, s.Z * 0.66),
		lean * at(0, -s.Y * 0.4, s.Z * 0.17) * CFrame.Angles(0, 0, math.pi),
		look.furniture,
		{ role = "furniture", material = options.material, shape = "Wedge" }
	)
	buttPad(b, lean * at(0, -s.Y * 0.16, s.Z / 2 + 0.02), s.X * 0.84, s.Y * 0.98)
end

-- A tube with a sliding block on it.
local function collapsible(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	b.add("BufferTube", Vector3.new(0.11, 0.11, s.Z), at(o.X, o.Y + s.Y * 0.2, o.Z), DARK, {
		shape = "Cylinder",
		material = "Metal",
	})
	local z = o.Z + s.Z * 0.18
	b.add(
		"Stock",
		Vector3.new(s.X * 0.8, s.Y * 0.5, s.Z * 0.62),
		at(o.X, o.Y + s.Y * 0.16, z),
		look.furniture,
		furniture(look)
	)
	b.add(
		"StockHeel",
		Vector3.new(s.X * 0.6, s.Y * 0.5, s.Z * 0.5),
		at(o.X, o.Y - s.Y * 0.32, z + s.Z * 0.05) * CFrame.Angles(0, 0, math.pi),
		look.furniture,
		{ role = "furniture", shape = "Wedge" }
	)
	b.add(
		"StockLever",
		Vector3.new(0.04, 0.03, 0.16),
		at(o.X, o.Y - s.Y * 0.14, z - s.Z * 0.2),
		DARK,
		{ fine = true }
	)
	buttPad(b, at(o.X, o.Y - s.Y * 0.08, o.Z + s.Z / 2), s.X * 0.84, s.Y * 1.02)
end

-- An open triangle of bars.
local function skeleton(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local metal = look.metal or DARK
	b.add(
		"StockTop",
		Vector3.new(0.075, 0.075, s.Z),
		at(o.X, o.Y + s.Y * 0.3, o.Z),
		metal,
		{ role = "metal" }
	)
	b.add(
		"StockBar",
		Vector3.new(0.06, 0.06, s.Z * 1.06),
		at(o.X, o.Y - s.Y * 0.14, o.Z) * CFrame.Angles(math.atan2(s.Y * 0.62, s.Z), 0, 0),
		metal,
		{ role = "metal" }
	)
	b.add(
		"CheekPiece",
		Vector3.new(s.X * 0.6, 0.07, s.Z * 0.42),
		at(o.X, o.Y + s.Y * 0.36, o.Z + s.Z * 0.12),
		look.furniture,
		furniture(look)
	)
	buttPad(b, at(o.X, o.Y - s.Y * 0.05, o.Z + s.Z / 2), s.X * 0.7, s.Y * 1.05)
end

-- Two thin wires and a bent end.
local function wire(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local metal = look.metal or STEEL
	for _, x in { -0.075, 0.075 } do
		b.add("StockWire", Vector3.new(0.035, 0.035, s.Z), at(o.X + x, o.Y + s.Y * 0.2, o.Z), metal, {
			shape = "Cylinder",
			material = "Metal",
			role = "metal",
		})
	end
	b.add("StockEnd", Vector3.new(0.19, s.Y * 1.1, 0.045), at(o.X, o.Y - s.Y * 0.16, o.Z + s.Z / 2), metal, {
		material = "Metal",
		role = "metal",
	})
end

-- A precision stock: adjustable cheek riser and butt on rods.
local function chassis(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local options = furniture(look)
	b.add(
		"Stock",
		Vector3.new(s.X * 0.72, s.Y * 0.42, s.Z * 0.9),
		at(o.X, o.Y + s.Y * 0.08, o.Z - s.Z * 0.04),
		look.furniture,
		options
	)
	b.add(
		"StockFoot",
		Vector3.new(s.X * 0.7, s.Y * 0.3, s.Z * 0.42),
		at(o.X, o.Y - s.Y * 0.36, o.Z + s.Z * 0.2),
		look.furniture,
		options
	)
	b.add(
		"StockRear",
		Vector3.new(s.X * 0.72, s.Y * 0.98, s.Z * 0.16),
		at(o.X, o.Y - s.Y * 0.06, o.Z + s.Z * 0.36),
		look.furniture,
		options
	)
	b.add(
		"CheekRiser",
		Vector3.new(s.X * 0.8, s.Y * 0.2, s.Z * 0.46),
		at(o.X, o.Y + s.Y * 0.44, o.Z + s.Z * 0.02),
		DARK
	)
	for _, z in { -0.1, 0.14 } do
		b.add(
			"RiserPost",
			Vector3.new(0.04, s.Y * 0.2, 0.04),
			at(o.X, o.Y + s.Y * 0.3, o.Z + s.Z * z),
			STEEL,
			{
				fine = true,
				material = "Metal",
			}
		)
	end
	buttPad(b, at(o.X, o.Y - s.Y * 0.06, o.Z + s.Z / 2), s.X * 0.86, s.Y * 1.08)
end

-- One piece with a hole for the thumb, joining the grip.
local function thumbhole(b: Builder, item: PartSpec, look: Look)
	local s, o = item.size, item.offset
	local options = furniture(look)
	b.add(
		"Stock",
		Vector3.new(s.X * 0.82, s.Y * 0.42, s.Z),
		at(o.X, o.Y + s.Y * 0.16, o.Z),
		look.furniture,
		options
	)
	b.add(
		"StockLower",
		Vector3.new(s.X * 0.74, s.Y * 0.3, s.Z * 0.86),
		at(o.X, o.Y - s.Y * 0.5, o.Z - s.Z * 0.02) * CFrame.Angles(-0.12, 0, 0),
		look.furniture,
		options
	)
	b.add(
		"StockRear",
		Vector3.new(s.X * 0.8, s.Y * 1.05, s.Z * 0.3),
		at(o.X, o.Y - s.Y * 0.12, o.Z + s.Z * 0.34),
		look.furniture,
		options
	)
	buttPad(b, at(o.X, o.Y - s.Y * 0.12, o.Z + s.Z / 2 + 0.02), s.X * 0.86, s.Y * 1.12)
end

function GunFurniture.stock(b: Builder, item: PartSpec, look: Look, fitted: Fitted)
	if fitted.NoStock then
		return
	end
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
		buttPad(
			b,
			at(item.offset.X, item.offset.Y, item.offset.Z + item.size.Z / 2),
			item.size.X,
			item.size.Y
		)
	else
		collapsible(b, item, look)
	end
	if fitted.HeavyStock or fitted.PrecisionStock then
		local s, o = item.size, item.offset
		b.add(
			"CheekRest",
			Vector3.new(s.X * 0.66, 0.05, s.Z * 0.5),
			at(o.X, o.Y + s.Y * 0.44, o.Z + s.Z * 0.12),
			DARK
		)
	end
end

return GunFurniture
