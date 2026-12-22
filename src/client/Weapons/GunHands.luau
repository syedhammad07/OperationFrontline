--!strict
-- The player's own gloved hands and forearms, drawn only in first person.

local GunParts = require(script.Parent.GunParts)

local GunHands = {}

local at, shade = GunParts.at, GunParts.shade
local GLOVE = Color3.fromRGB(46, 45, 42)
local KNUCKLE = Color3.fromRGB(72, 68, 58)
local SLEEVE = Color3.fromRGB(85, 92, 80)
local CUFF = Color3.fromRGB(60, 66, 57)
local GRIP_LEAN = math.rad(-14)

type Builder = GunParts.Builder
type Group = GunParts.Group
type Options = GunParts.Options
type PartSpec = GunParts.PartSpec

-- A forearm from the wrist to an elbow below the edge of the screen: narrow at
-- the wrist, wider behind, with a watch-strap cuff and two folds in the sleeve.
local function forearm(b: Builder, wrist: Vector3, elbow: Vector3, group: Group)
	local along = CFrame.lookAt(wrist, elbow)
	local length = (elbow - wrist).Magnitude
	local options: Options = { arm = true, group = group, shape = "Cylinder", material = "Fabric" }
	b.add("Wrist", Vector3.new(0.14, 0.14, 0.18), along * at(0, 0, -0.06), GLOVE, options)
	b.add("Strap", Vector3.new(0.155, 0.155, 0.04), along * at(0, 0, -0.09), KNUCKLE, options)
	b.add("Cuff", Vector3.new(0.2, 0.2, 0.07), along * at(0, 0, -0.18), CUFF, options)
	b.add("Sleeve", Vector3.new(0.2, 0.2, 0.4), along * at(0, 0, -0.4), SLEEVE, options)
	b.add(
		"SleeveUpper",
		Vector3.new(0.25, 0.25, length - 0.55),
		along * at(0, 0, -(length + 0.55) / 2),
		SLEEVE,
		options
	)
	for _, z in { -0.34, -0.56 } do
		b.add(
			"SleeveFold",
			Vector3.new(0.225, 0.225, 0.03),
			along * at(0, 0, z),
			shade(SLEEVE, -0.16),
			options
		)
	end
end

function GunHands.right(b: Builder, item: PartSpec)
	local o = item.offset
	local lean = CFrame.new(o) * CFrame.Angles(GRIP_LEAN, 0, 0)
	local options: Options = { arm = true, material = "Fabric" }
	b.add("RightHand", Vector3.new(0.08, 0.24, 0.22), lean * at(0.1, 0, 0.03), GLOVE, options)
	b.add("RightWeb", Vector3.new(0.19, 0.18, 0.08), lean * at(0.02, 0.03, 0.14), GLOVE, options)
	for index = 0, 2 do
		b.add(
			"RightFinger",
			Vector3.new(0.2, 0.06, 0.07),
			lean * at(0.01, 0.03 - index * 0.066, -0.125),
			if index == 0 then KNUCKLE else GLOVE,
			options
		)
	end
	b.add(
		"RightTrigger",
		Vector3.new(0.05, 0.05, 0.2),
		at(o.X + 0.11, o.Y + 0.14, o.Z - 0.14),
		KNUCKLE,
		options
	)
	b.add("RightThumb", Vector3.new(0.05, 0.055, 0.17), at(o.X - 0.1, o.Y + 0.12, o.Z - 0.02), GLOVE, options)
	forearm(b, o + Vector3.new(0.05, -0.08, 0.2), o + Vector3.new(0.42, -0.75, 1.5), "Gun")
end

function GunHands.left(b: Builder, item: PartSpec, width: number)
	local o = item.offset
	local options: Options = { arm = true, group = "Support", material = "Fabric" }
	local half = width / 2 + 0.03
	b.add("LeftHand", Vector3.new(width + 0.07, 0.07, 0.24), at(0, o.Y + 0.03, o.Z), GLOVE, options)
	for index = 0, 3 do
		b.add(
			"LeftFinger",
			Vector3.new(0.05, 0.15, 0.054),
			at(half, o.Y + 0.11, o.Z - 0.092 + index * 0.062),
			if index % 2 == 0 then KNUCKLE else GLOVE,
			options
		)
	end
	b.add("LeftThumb", Vector3.new(0.05, 0.13, 0.07), at(-half, o.Y + 0.1, o.Z - 0.03), GLOVE, options)
	forearm(
		b,
		Vector3.new(-0.05, o.Y - 0.03, o.Z + 0.14),
		Vector3.new(-0.75, o.Y - 0.8, o.Z + 1.4),
		"Support"
	)
end

return GunHands
