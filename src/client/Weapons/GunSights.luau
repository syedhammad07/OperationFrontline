--!strict
-- What a gun is aimed with: iron sights, open optics you look through, and
-- magnifying scopes. Factory optics and fitted attachments are drawn alike.

local GunParts = require(script.Parent.GunParts)

local GunSights = {}

local at = GunParts.at
local DARK, STEEL, GLASS, RETICLE = GunParts.DARK, GunParts.STEEL, GunParts.GLASS, GunParts.RETICLE
local HOUSING = Color3.fromRGB(52, 53, 56)

type Builder = GunParts.Builder
type Fitted = GunParts.Fitted
type Look = GunParts.Look
type Optic = GunParts.Optic

-- Which optic each attachment is. Only a Scope fills the screen when aiming.
local FITTED: { [string]: Optic } = {
	MiniReflex = "Reflex",
	RedDot = "RedDot",
	Holographic = "Holo",
	Bullpup15x = "Prism",
	Prism2x = "Scope",
	HuntersScope = "Scope",
	Ranger3x = "Scope",
	Scope4x = "Scope",
	Scope6x = "Scope",
	Scope8x = "Scope",
}
local LENGTHS: { [string]: number } =
	{ Prism2x = 0.42, Ranger3x = 0.5, HuntersScope = 0.62, Scope4x = 0.6, Scope6x = 0.78, Scope8x = 0.92 }

-- The optic to draw, and the attachment it is (nil: the gun's own).
function GunSights.optic(look: Look, fitted: Fitted): (Optic?, string?)
	for id in fitted do
		if FITTED[id] then
			return FITTED[id], id
		end
	end
	return look.optic, nil
end

-- Open sights: two rear ears with a gap to look through, and a thin front post.
-- The post is narrower than a soldier at 90 studs, so it never hides the target.
function GunSights.irons(
	b: Builder,
	line: number,
	rear: { z: number, base: number },
	front: { z: number, base: number },
	hooded: boolean
)
	local rearHeight = math.max(line - rear.base, 0.03)
	for _, x in { -0.05, 0.05 } do
		b.add(
			"RearSight",
			Vector3.new(0.016, rearHeight, 0.05),
			at(x, rear.base + rearHeight / 2, rear.z),
			DARK
		)
	end
	b.add("RearSightBase", Vector3.new(0.13, 0.03, 0.09), at(0, rear.base + 0.0125, rear.z), DARK, {
		shape = "Soft",
	})
	local frontHeight = math.max(line - front.base, 0.03)
	b.add(
		"FrontPost",
		Vector3.new(0.014, frontHeight, 0.03),
		at(0, front.base + frontHeight / 2, front.z),
		DARK
	)
	b.add("FrontPostTip", Vector3.new(0.014, 0.014, 0.034), at(0, line - 0.007, front.z), RETICLE, {
		fine = true,
		material = "Neon",
	})
	if hooded then -- a tower with ears either side of the post
		b.add(
			"FrontTower",
			Vector3.new(0.1, math.max(frontHeight - 0.07, 0.03), 0.09),
			at(0, front.base + math.max(frontHeight - 0.07, 0.03) / 2, front.z),
			DARK
		)
		for _, x in { -0.052, 0.052 } do
			b.add("FrontEar", Vector3.new(0.014, 0.1, 0.05), at(x, line - 0.03, front.z), DARK)
		end
	end
end

local function dot(b: Builder, line: number, z: number, size: number)
	b.add("OpticDot", Vector3.new(size, size, size), at(0, line, z), RETICLE, {
		shape = "Ball",
		material = "Neon",
		fine = true,
	})
end

local function glass(b: Builder, line: number, z: number, width: number, height: number)
	b.add("OpticGlass", Vector3.new(width, height, 0.008), at(0, line, z), GLASS, {
		transparency = 0.86,
		material = "Glass",
	})
end

local function mount(b: Builder, bottom: number, base: number, z: number, length: number)
	local height = math.max(bottom - base, 0.02)
	b.add("OpticMount", Vector3.new(0.13, height, length), at(0, base + height / 2, z), DARK, {
		shape = "Soft",
	})
	b.add("MountScrew", Vector3.new(0.055, 0.055, 0.17), at(0, base + 0.03, z) * GunParts.ACROSS, STEEL, {
		fine = true,
		shape = "Knurl",
	})
end

-- An open frame around the line of sight. `rim` is how thick its walls are.
local function window(
	b: Builder,
	line: number,
	z: number,
	width: number,
	height: number,
	depth: number,
	rim: number
)
	local open = GunParts.OPENING.Window
	b.add(
		"OpticFrame",
		Vector3.new(math.max(width / open, width + rim * 2), math.max(height / open, height + rim * 2), depth),
		at(0, line, z),
		HOUSING,
		{ shape = "Window" }
	)
end

-- A round tube red dot with a raised front ring.
local function redDot(b: Builder, line: number, base: number, z: number)
	local diameter, length = 0.265, 0.16
	mount(b, line - diameter / 2 + 0.01, base, z, 0.2)
	b.add("OpticTube", Vector3.new(diameter, diameter, length), at(0, line, z), HOUSING, { shape = "Tube" })
	for _, end_ in { -1, 1 } do
		b.add(
			"OpticRing",
			Vector3.new(diameter * 1.08, diameter * 1.08, 0.045),
			at(0, line, z + end_ * length * 0.42),
			DARK,
			{ shape = "Tube", fine = end_ == 1 }
		)
	end
	b.add("OpticKnob", Vector3.new(0.08, 0.08, 0.06), at(0.155, line, z) * GunParts.ACROSS, DARK, {
		shape = "Knurl",
	})
	b.add("OpticBattery", Vector3.new(0.07, 0.07, 0.05), at(0, line - 0.145, z - 0.09), DARK, {
		shape = "Cylinder",
		fine = true,
	})
	glass(b, line, z - length / 2 + 0.02, 0.19, 0.19)
	dot(b, line, z - 0.06, 0.01)
end

local function reflex(b: Builder, line: number, base: number, z: number)
	mount(b, line - 0.1, base, z, 0.22)
	window(b, line, z - 0.06, 0.18, 0.165, 0.035, 0.016)
	b.add("OpticBody", Vector3.new(0.18, 0.045, 0.21), at(0, line - 0.095, z + 0.02), HOUSING, {
		shape = "Soft",
	})
	glass(b, line, z - 0.06, 0.18, 0.165)
	dot(b, line, z - 0.055, 0.009)
end

local function holo(b: Builder, line: number, base: number, z: number)
	mount(b, line - 0.115, base, z, 0.34)
	window(b, line, z - 0.04, 0.21, 0.18, 0.15, 0.024)
	b.add("OpticBody", Vector3.new(0.24, 0.075, 0.36), at(0, line - 0.135, z + 0.02), HOUSING, {
		shape = "Soft",
	})
	b.add("OpticHood", Vector3.new(0.22, 0.02, 0.17), at(0, line + 0.125, z - 0.04), DARK, { shape = "Soft" })
	for _, x in { -0.05, 0.05 } do
		b.add("OpticButton", Vector3.new(0.04, 0.02, 0.02), at(x, line - 0.13, z + 0.2), RETICLE, {
			fine = true,
			material = "Rubber",
		})
	end
	glass(b, line, z - 0.08, 0.21, 0.18)
	dot(b, line, z - 0.07, 0.009)
	-- The ring around the dot.
	for index = 0, 7 do
		local turn = CFrame.new(0, line, z - 0.07) * CFrame.Angles(0, 0, index * math.pi / 4)
		b.add("OpticDot", Vector3.new(0.014, 0.003, 0.003), turn * at(0, 0.036, 0), RETICLE, {
			fine = true,
			material = "Neon",
		})
	end
end

-- A short fixed sight in a stepped housing, a little magnified.
local function prism(b: Builder, line: number, base: number, z: number)
	mount(b, line - 0.115, base, z, 0.3)
	window(b, line, z - 0.1, 0.21, 0.2, 0.07, 0.03)
	window(b, line, z + 0.02, 0.2, 0.19, 0.2, 0.014)
	b.add("OpticBody", Vector3.new(0.2, 0.05, 0.3), at(0, line - 0.14, z), HOUSING, { shape = "Soft" })
	b.add("OpticTurret", Vector3.new(0.08, 0.08, 0.05), at(0.15, line, z + 0.02) * GunParts.ACROSS, DARK, {
		shape = "Knurl",
	})
	b.add("OpticFibre", Vector3.new(0.022, 0.014, 0.12), at(0, line + 0.115, z + 0.02), RETICLE, {
		fine = true,
		material = "Neon",
	})
	glass(b, line, z - 0.12, 0.2, 0.19)
	dot(b, line, z - 0.1, 0.008)
	for _, x in { -0.03, 0.03 } do
		b.add(
			"OpticDot",
			Vector3.new(0.022, 0.003, 0.003),
			at(x, line, z - 0.1),
			RETICLE,
			{ fine = true, material = "Neon" }
		)
	end
end

function GunSights.open(b: Builder, kind: Optic, line: number, base: number, z: number)
	if kind == "Reflex" then
		reflex(b, line, base, z)
	elseif kind == "Holo" then
		holo(b, line, base, z)
	elseif kind == "Prism" then
		prism(b, line, base, z)
	else
		redDot(b, line, base, z)
	end
end

function GunSights.lengthOf(id: string): number
	return LENGTHS[id] or 0.6
end

-- A magnifying scope on two rings: a slim tube, a belled front with the glass
-- set back in it, an eyepiece, a zoom ring and two turrets.
function GunSights.scope(b: Builder, y: number, z: number, length: number, base: number)
	local function tube(name: string, shape: GunParts.Shape, diameter: number, long: number, offset: number)
		b.add(name, Vector3.new(diameter, diameter, long), at(0, y, z + offset), HOUSING, { shape = shape })
	end
	tube("Scope", "Cylinder", 0.115, length, 0)
	tube("ScopeNeck", "Cylinder", 0.155, length * 0.1, -length * 0.26)
	tube("ScopeObjective", "Tube", 0.21, length * 0.28, -length * 0.42)
	tube("ScopeBell", "Cylinder", 0.19, length * 0.05, -length * 0.31)
	tube("ScopeEyeNeck", "Cylinder", 0.145, length * 0.06, length * 0.32)
	tube("ScopeEyepiece", "Tube", 0.18, length * 0.2, length * 0.43)
	b.add("ScopeFrontRing", Vector3.new(0.222, 0.222, 0.03), at(0, y, z - length * 0.55), DARK, {
		shape = "Ring",
		fine = true,
	})
	for _, lens in { { -length * 0.52, 0.172 }, { length * 0.5, 0.147 } } do
		b.add("ScopeLens", Vector3.new(lens[2], lens[2], 0.012), at(0, y, z + lens[1]), GLASS, {
			shape = "Cylinder",
			material = "Glass",
			fine = lens[1] > 0,
		})
	end
	b.add("ScopeZoomRing", Vector3.new(0.17, 0.17, 0.05), at(0, y, z + length * 0.27), DARK, {
		shape = "Knurl",
		fine = true,
	})
	b.add("ScopeHub", Vector3.new(0.15, 0.15, 0.13), at(0, y, z), HOUSING, { shape = "Soft" })
	b.add(
		"ScopeTurret",
		Vector3.new(0.09, 0.09, 0.09),
		at(0, y + 0.1, z) * CFrame.Angles(math.pi / 2, 0, 0),
		DARK,
		{ shape = "Knurl" }
	)
	b.add("ScopeTurretSide", Vector3.new(0.09, 0.09, 0.09), at(0.1, y, z) * GunParts.ACROSS, DARK, {
		shape = "Knurl",
	})
	for _, side in { -0.17, 0.19 } do
		local height = math.max(y - base, 0.02)
		b.add(
			"ScopeMount",
			Vector3.new(0.12, height, 0.08),
			at(0, base + height / 2, z + length * side),
			DARK,
			{
				shape = "Soft",
			}
		)
		b.add("ScopeClamp", Vector3.new(0.15, 0.15, 0.065), at(0, y, z + length * side), DARK, {
			shape = "Ring",
			fine = true,
		})
	end
end

return GunSights
