--!strict
-- What a gun is aimed with: iron sights, open optics you look through, and
-- magnifying scopes. Factory optics and fitted attachments are drawn alike.

local GunParts = require(script.Parent.GunParts)

local GunSights = {}

local at = GunParts.at
local DARK, STEEL, GLASS, RETICLE = GunParts.DARK, GunParts.STEEL, GunParts.GLASS, GunParts.RETICLE
local HOUSING = Color3.fromRGB(38, 40, 44)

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
	b.add("RearSightBase", Vector3.new(0.12, 0.025, 0.07), at(0, rear.base + 0.0125, rear.z), DARK)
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
	b.add("OpticMount", Vector3.new(0.12, height, length), at(0, base + height / 2, z), DARK)
	b.add("MountScrew", Vector3.new(0.045, 0.045, 0.15), at(0, base + 0.03, z) * GunParts.ACROSS, STEEL, {
		fine = true,
		shape = "Cylinder",
		material = "Metal",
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
	for _, x in { -1, 1 } do
		b.add(
			"OpticSide",
			Vector3.new(rim, height + rim * 2, depth),
			at(x * (width + rim) / 2, line, z),
			HOUSING
		)
	end
	b.add("OpticTop", Vector3.new(width + rim * 2, rim, depth), at(0, line + (height + rim) / 2, z), HOUSING)
	b.add(
		"OpticBottom",
		Vector3.new(width + rim * 2, rim, depth * 1.3),
		at(0, line - (height + rim) / 2, z),
		HOUSING
	)
end

-- A round tube red dot: eight thin walls make the ring.
local function redDot(b: Builder, line: number, base: number, z: number)
	local radius, length = 0.125, 0.18
	mount(b, line - radius, base, z, 0.2)
	for index = 0, 7 do
		local turn = CFrame.new(0, line, z) * CFrame.Angles(0, 0, index * math.pi / 4)
		b.add(
			"OpticTube",
			Vector3.new(0.11, 0.018, length),
			turn * at(0, radius, 0),
			HOUSING,
			{ fine = index % 2 == 1 }
		)
	end
	b.add("OpticKnob", Vector3.new(0.07, 0.07, 0.06), at(0.15, line, z - 0.02) * GunParts.ACROSS, DARK, {
		shape = "Cylinder",
	})
	glass(b, line, z - length / 2 + 0.02, 0.19, 0.19)
	dot(b, line, z - 0.06, 0.01)
end

local function reflex(b: Builder, line: number, base: number, z: number)
	mount(b, line - 0.085, base, z, 0.22)
	window(b, line, z - 0.06, 0.17, 0.14, 0.03, 0.016)
	b.add("OpticBody", Vector3.new(0.17, 0.035, 0.2), at(0, line - 0.09, z + 0.02), HOUSING)
	glass(b, line, z - 0.06, 0.17, 0.14)
	dot(b, line, z - 0.055, 0.009)
end

local function holo(b: Builder, line: number, base: number, z: number)
	mount(b, line - 0.115, base, z, 0.34)
	window(b, line, z - 0.04, 0.21, 0.18, 0.15, 0.024)
	b.add("OpticBody", Vector3.new(0.24, 0.07, 0.36), at(0, line - 0.13, z + 0.02), HOUSING)
	b.add("OpticHood", Vector3.new(0.2, 0.02, 0.2), at(0, line + 0.125, z - 0.04), DARK)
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
	window(b, line, z - 0.09, 0.2, 0.19, 0.07, 0.028)
	window(b, line, z + 0.02, 0.2, 0.19, 0.15, 0.014)
	b.add("OpticTurret", Vector3.new(0.07, 0.07, 0.05), at(0.135, line, z + 0.02) * GunParts.ACROSS, DARK, {
		shape = "Cylinder",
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

-- A magnifying scope on two rings.
function GunSights.scope(b: Builder, y: number, z: number, length: number, base: number)
	local function tube(name: string, diameter: number, tubeLength: number, offset: number)
		b.add(name, Vector3.new(diameter, diameter, tubeLength), at(0, y, z + offset), HOUSING, {
			shape = "Cylinder",
			material = "Metal",
		})
	end
	tube("Scope", 0.11, length, 0)
	tube("ScopeObjective", 0.2, length * 0.28, -length * 0.42)
	tube("ScopeNeck", 0.15, length * 0.1, -length * 0.25)
	tube("ScopeEyepiece", 0.165, length * 0.22, length * 0.42)
	for _, lens in { { -length * 0.563, 0.18 }, { length * 0.533, 0.145 } } do
		b.add("ScopeLens", Vector3.new(lens[2], lens[2], 0.012), at(0, y, z + lens[1]), GLASS, {
			shape = "Cylinder",
			material = "Glass",
			fine = lens[1] > 0,
		})
	end
	b.add("ScopeZoomRing", Vector3.new(0.18, 0.18, 0.04), at(0, y, z + length * 0.28), DARK, {
		shape = "Cylinder",
		fine = true,
	})
	b.add(
		"ScopeTurret",
		Vector3.new(0.085, 0.085, 0.09),
		at(0, y + 0.085, z) * CFrame.Angles(math.pi / 2, 0, 0),
		DARK,
		{
			shape = "Cylinder",
		}
	)
	b.add("ScopeTurretSide", Vector3.new(0.085, 0.085, 0.09), at(0.085, y, z) * GunParts.ACROSS, DARK, {
		shape = "Cylinder",
	})
	for _, side in { -0.16, 0.18 } do
		local height = math.max(y - base, 0.02)
		b.add("ScopeRing", Vector3.new(0.11, height, 0.07), at(0, base + height / 2, z + length * side), DARK)
		b.add("ScopeClamp", Vector3.new(0.135, 0.135, 0.06), at(0, y, z + length * side), DARK, {
			shape = "Cylinder",
			fine = true,
		})
	end
end

return GunSights
