--!strict
-- The touches only one or two guns have: a raised carrying handle with the
-- sights on it, cloth round a barrel, a second grip, a pistol's hammer or rib.
-- A plan asks for them by name in look.extras.

local GunParts = require(script.Parent.GunParts)

local GunExtras = {}

type Builder = GunParts.Builder
type Fitted = GunParts.Fitted
type Look = GunParts.Look
type ModelSpec = GunParts.ModelSpec
type PartSpec = GunParts.PartSpec

local at, find, shade, has = GunParts.at, GunParts.find, GunParts.shade, GunParts.has
local DARK, STEEL, RUBBER = GunParts.DARK, GunParts.STEEL, GunParts.RUBBER
local CLOTH = Color3.fromRGB(128, 116, 84)

-- A bridge along the receiver that the rear sight sits on.
local function carrySight(b: Builder, main: PartSpec, line: number)
	local s, o = main.size, main.offset
	local top, bar = o.Y + s.Y / 2, line - 0.075
	b.add("SightBridge", Vector3.new(0.075, 0.04, s.Z * 0.62), at(o.X, bar, o.Z + s.Z * 0.12), DARK, {
		shape = "Bevel",
	})
	for _, z in { -0.16, 0.4 } do
		b.add(
			"BridgePost",
			Vector3.new(0.07, bar - top + 0.02, 0.1),
			at(o.X, (bar + top) / 2, o.Z + s.Z * z),
			DARK,
			{ shape = "Soft" }
		)
	end
end

-- Strips of cloth wound round the barrel in front of the hand.
local function barrelWrap(b: Builder, spec: ModelSpec)
	local tube = find(spec, "Barrel")
	local guard = find(spec, "Handguard", "Forend")
	if not tube or not guard then
		return
	end
	local from = guard.offset.Z - guard.size.Z / 2
	local tip = tube.offset.Z - tube.size.Z / 2 + 0.34
	for index = 0, 3 do
		local z = from + (tip - from) * (index + 0.5) / 4
		local width = tube.size.X * (1.45 + 0.12 * (index % 2))
		b.add(
			"BarrelWrap",
			Vector3.new(width, width, math.abs(from - tip) * 0.27),
			at(tube.offset.X, tube.offset.Y, z) * CFrame.Angles(0.06 * (index % 2 * 2 - 1), 0, 0),
			shade(CLOTH, -0.12 * (index % 2)),
			{ shape = "Cylinder", material = "Fabric" }
		)
	end
end

-- A second grip built into the front of the gun.
local function verticalForegrip(b: Builder, spec: ModelSpec, main: PartSpec, look: Look)
	local under = find(spec, "Handguard", "Forend")
	local z = if under
		then under.offset.Z - under.size.Z * 0.18
		else main.offset.Z - main.size.Z * (if main.name == "Slide" then 0.3 else 0.62)
	local tube = find(spec, "Barrel")
	local bottom = main.offset.Y - main.size.Y / 2
	if under then
		bottom = under.offset.Y - under.size.Y / 2
	elseif tube and main.name ~= "Slide" then -- nothing round the barrel: hang it from that
		bottom = tube.offset.Y - tube.size.Y / 2
	elseif main.name == "Slide" then
		bottom -= 0.08
	end
	b.add("FrontGrip", Vector3.new(0.12, 0.3, 0.14), at(0, bottom - 0.14, z), look.furniture, {
		role = "furniture",
		material = if look.wood then "Wood" else "Plastic",
		shape = "Grip",
	})
	b.add("FrontGripCollar", Vector3.new(0.14, 0.06, 0.2), at(0, bottom, z), DARK, { shape = "Soft" })
end

-- A sunshade on the front of a long scope.
local function scopeShade(b: Builder, spec: ModelSpec, line: number)
	local scope = find(spec, "Scope")
	if not scope then
		return
	end
	local front = scope.offset.Z - scope.size.Z * 0.56
	b.add(
		"ScopeShade",
		Vector3.new(0.225, 0.225, 0.26),
		at(0, line, front - 0.12),
		DARK,
		{ shape = "Tube", fine = true }
	)
end

-- A nylon loop hanging off the nose, to pull the gun down with.
local function frontStrap(b: Builder, main: PartSpec)
	local s, o = main.size, main.offset
	b.add(
		"FrontStrap",
		Vector3.new(0.05, 0.24, 0.16),
		at(o.X, o.Y - s.Y / 2 - 0.09, o.Z - s.Z * 0.42),
		RUBBER,
		{ shape = "Guard", material = "Fabric" }
	)
end

local function hammer(b: Builder, spec: ModelSpec, main: PartSpec)
	local back = main.offset.Z + main.size.Z / 2
	b.add(
		"Hammer",
		Vector3.new(0.045, 0.12, 0.05),
		at(0, main.offset.Y + main.size.Y * 0.18, back + 0.02) * CFrame.Angles(0.5, 0, 0),
		STEEL,
		{ group = "Bolt", shape = "Soft" }
	)
	local frame = find(spec, "Frame")
	if frame then -- keeps the hammer off the hand
		b.add(
			"Beavertail",
			Vector3.new(frame.size.X * 0.7, 0.045, 0.16),
			at(0, frame.offset.Y + frame.size.Y * 0.1, frame.offset.Z + frame.size.Z / 2 + 0.05),
			DARK,
			{ shape = "Soft" }
		)
	end
end

-- A flat rib the length of the slide.
local function topRib(b: Builder, slide: PartSpec, look: Look)
	local s, o = slide.size, slide.offset
	b.add(
		"SlideRib",
		Vector3.new(s.X * 0.4, 0.026, s.Z * 0.9),
		at(o.X, o.Y + s.Y / 2 + 0.008, o.Z),
		shade(look.body, -0.2),
		{ group = "Bolt", role = "body" }
	)
	for _, side in { -1, 1 } do
		b.add(
			"SlideFlat",
			Vector3.new(0.02, s.Y * 0.4, s.Z * 0.42),
			at(o.X + side * s.X * 0.5, o.Y - s.Y * 0.06, o.Z - s.Z * 0.2),
			shade(look.body, -0.3),
			{ group = "Bolt", role = "body", shape = "Soft" }
		)
	end
end

-- A ported block on the nose of a pistol.
local function slideBrake(b: Builder, spec: ModelSpec, slide: PartSpec)
	local tip = slide.offset.Z - slide.size.Z / 2
	local frame = find(spec, "Frame")
	local low = if frame then frame.size.Y * 0.8 else 0
	b.add(
		"SlideBrake",
		Vector3.new(slide.size.X * 1.04, slide.size.Y + low, 0.11),
		at(slide.offset.X, slide.offset.Y - low / 2, tip - 0.06),
		DARK,
		{ shape = "Soft" }
	)
	for _, z in { -0.035, 0.01 } do
		b.add(
			"BrakePort",
			Vector3.new(slide.size.X * 1.08, 0.07, 0.02),
			at(slide.offset.X, slide.offset.Y + 0.02, tip - 0.055 + z),
			RUBBER,
			{ fine = true }
		)
	end
end

-- The round bolt at the back of an old self-loading pistol.
local function boltPistol(b: Builder, frame: PartSpec, look: Look)
	local s, o = frame.size, frame.offset
	local color = look.metal or STEEL
	b.add(
		"BoltFace",
		Vector3.new(s.X * 0.6, s.X * 0.6, s.Z * 0.5),
		at(o.X, o.Y + s.Y * 0.4, o.Z + s.Z * 0.2),
		color,
		{ group = "Bolt", role = "metal", shape = "Cylinder" }
	)
	for _, side in { -1, 1 } do
		b.add(
			"BoltWing",
			Vector3.new(0.05, 0.05, 0.06),
			at(o.X + side * s.X * 0.42, o.Y + s.Y * 0.4, o.Z + s.Z * 0.42) * GunParts.ACROSS,
			color,
			{ group = "Bolt", shape = "Knurl" }
		)
	end
	b.add(
		"FramePanel",
		Vector3.new(s.X * 1.03, s.Y * 0.42, s.Z * 0.42),
		at(o.X, o.Y - s.Y * 0.02, o.Z - s.Z * 0.02),
		shade(look.body, -0.2),
		{ role = "body", shape = "Soft" }
	)
end

export type Facts = {
	main: PartSpec, -- the receiver, body, slide or frame
	line: number, -- how high the eye looks along the gun
	ownSights: boolean, -- no optic, so the factory irons are up
	bareMuzzle: boolean, -- an attachment has taken the muzzle's place
	underbarrel: boolean, -- an attachment is under the barrel
}

function GunExtras.draw(b: Builder, spec: ModelSpec, facts: Facts)
	local look, main = spec.look, facts.main
	local slide = find(spec, "Slide")
	if has(look, "CarrySight") and facts.ownSights then
		carrySight(b, main, facts.line)
	end
	if has(look, "BarrelWrap") then
		barrelWrap(b, spec)
	end
	if has(look, "VerticalForegrip") and not facts.underbarrel then
		verticalForegrip(b, spec, main, look)
	end
	if has(look, "ScopeShade") and facts.ownSights then
		scopeShade(b, spec, facts.line)
	end
	if has(look, "FrontStrap") and not facts.underbarrel then
		frontStrap(b, main)
	end
	if has(look, "ExposedHammer") then
		hammer(b, spec, main)
	end
	if has(look, "TopRib") and slide then
		topRib(b, slide, look)
	end
	if has(look, "SlideBrake") and slide and not facts.bareMuzzle then
		slideBrake(b, spec, slide)
	end
	if has(look, "BoltPistol") then
		boltPistol(b, main, look)
	end
end

return GunExtras
