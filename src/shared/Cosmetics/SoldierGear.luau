--!strict
-- What a soldier wears over the uniform: a plate carrier with pouches, a small
-- pack, belt, holster, knee pads, gloves and boots, built from plain parts
-- welded to the body. Without it a soldier is one flat colour from neck to
-- foot. The carrier is a dark shade of the uniform, so the side someone is on
-- still reads at a distance. Nothing here collides, stops a bullet or weighs
-- anything: hitboxes and movement stay those of the bare body. The server dresses
-- soldiers with it; the Soldier page uses it to try things on.

local Headgear = require("./Headgear")

local SoldierGear = {}

-- A soldier's clothes, as colours and names (SoldierKit makes one from what a
-- player has equipped).
export type Kit = {
	shirt: Color3,
	pants: Color3,
	carrier: Color3?, -- the plates and straps; a dark shade of the shirt if nil
	pouch: Color3?,
	rig: string?, -- "Standard", "Light" or "Heavy"
	headgear: { style: string, main: Color3, trim: Color3 }?,
}

local GEAR_NAME = "Gear"
local POUCH = Color3.fromRGB(62, 58, 48)
local LEATHER = Color3.fromRGB(38, 34, 31)
local CARRIER_SHADE = 0.55 -- how far the uniform's colour goes toward black
local KNIT_LIFT = 0.35 -- towards white: Roblox draws cloth darker than its colour

type Role = "Carrier" | "Pouch" | "Leather"
type Piece = {
	limb: string,
	role: Role,
	-- Both from the limb's own size, so they fit whatever body it is.
	size: (Vector3) -> Vector3,
	at: (Vector3) -> Vector3,
	rigs: { [string]: boolean }?, -- nil: every rig
}

local PLATED = { Standard = true, Heavy = true }
local HEAVY = { Heavy = true }
local LIGHT = { Light = true }

local pieces: { Piece } = {}

local function add(
	limb: string,
	role: Role,
	size: (Vector3) -> Vector3,
	at: (Vector3) -> Vector3,
	rigs: { [string]: boolean }?
)
	table.insert(pieces, { limb = limb, role = role, size = size, at = at, rigs = rigs })
end

-- Front and back plates, and the straps that join them over the shoulders.
for _, side in { -1, 1 } do
	add("UpperTorso", "Carrier", function(s)
		return Vector3.new(s.X * 0.8, s.Y * 0.74, 0.18)
	end, function(s)
		return Vector3.new(0, -0.04, side * (s.Z / 2 + 0.07))
	end, PLATED)
	add("UpperTorso", "Carrier", function(s)
		return Vector3.new(0.34, 0.12, s.Z + 0.3)
	end, function(s)
		return Vector3.new(side * s.X * 0.26, s.Y / 2 + 0.03, 0)
	end)
end
for column = -1, 1 do
	add("UpperTorso", "Pouch", function(s)
		return Vector3.new(s.X * 0.22, s.Y * 0.3, 0.2)
	end, function(s)
		return Vector3.new(column * s.X * 0.25, -s.Y * 0.22, -(s.Z / 2 + 0.24))
	end)
end
add("UpperTorso", "Pouch", function(s)
	return Vector3.new(s.X * 0.58, s.Y * 0.56, 0.4)
end, function(s)
	return Vector3.new(0, 0.05, s.Z / 2 + 0.34)
end, PLATED)
-- The light rig: a belt of pouches on a chest strap, and a slim back panel.
add("UpperTorso", "Carrier", function(s)
	return Vector3.new(s.X + 0.06, s.Y * 0.3, s.Z + 0.12)
end, function(s)
	return Vector3.new(0, -s.Y * 0.22, 0)
end, LIGHT)
add("UpperTorso", "Pouch", function(s)
	return Vector3.new(s.X * 0.4, s.Y * 0.44, 0.18)
end, function(s)
	return Vector3.new(0, 0.02, s.Z / 2 + 0.14)
end, LIGHT)
-- The heavy rig: a collar, shoulder guards and thigh plates.
add("UpperTorso", "Carrier", function(s)
	return Vector3.new(s.X * 0.62, 0.22, s.Z + 0.24)
end, function(s)
	return Vector3.new(0, s.Y / 2 + 0.06, 0)
end, HEAVY)
for _, side in { "Left", "Right" } do
	local out = if side == "Left" then -1 else 1
	add(`{side}UpperArm`, "Carrier", function(s)
		return Vector3.new(s.X + 0.12, s.Y * 0.32, s.Z + 0.12)
	end, function(s)
		return Vector3.new(out * 0.04, s.Y * 0.36, 0)
	end, HEAVY)
	add(`{side}UpperLeg`, "Carrier", function(s)
		return Vector3.new(s.X * 0.84, s.Y * 0.5, 0.14)
	end, function(s)
		return Vector3.new(0, 0, -(s.Z / 2 + 0.05))
	end, HEAVY)
end
add("LowerTorso", "Leather", function(s)
	return Vector3.new(s.X + 0.08, math.min(s.Y, 0.3), s.Z + 0.08)
end, function()
	return Vector3.zero
end)
add("RightUpperLeg", "Leather", function(s)
	return Vector3.new(0.2, s.Y * 0.5, s.Z * 0.45)
end, function(s)
	return Vector3.new(s.X / 2 + 0.07, 0, 0)
end)
for _, side in { "Left", "Right" } do
	add(`{side}LowerLeg`, "Pouch", function(s)
		return Vector3.new(s.X * 0.72, 0.4, 0.16)
	end, function(s)
		return Vector3.new(0, s.Y / 2 - 0.2, -(s.Z / 2 + 0.05))
	end)
	add(`{side}LowerLeg`, "Leather", function(s)
		return Vector3.new(s.X + 0.06, s.Y * 0.4, s.Z + 0.06)
	end, function(s)
		return Vector3.new(0, -s.Y * 0.3, 0)
	end)
	add(`{side}Foot`, "Leather", function(s)
		return s + Vector3.new(0.1, 0.02, 0.14)
	end, function()
		return Vector3.new(0, 0, -0.04)
	end)
	add(`{side}Hand`, "Leather", function(s)
		return s + Vector3.one * 0.06
	end, function()
		return Vector3.zero
	end)
end

-- One piece on a limb, welded (or, for a model that never moves, anchored).
local function attach(gear: Model, limb: BasePart, part: BasePart, offset: CFrame, anchored: boolean)
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Massless = true
	part.CastShadow = false -- the body under it already casts one
	part.Anchored = anchored
	part.CFrame = limb.CFrame * offset
	-- Part0 and C0 are also what the killcam reads to place the piece.
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = limb, part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = gear
end

local function wearRig(gear: Model, character: Model, kit: Kit, anchored: boolean)
	local rig = kit.rig or "Standard"
	local colours: { [Role]: Color3 } = {
		Carrier = kit.carrier or kit.shirt:Lerp(Color3.new(), CARRIER_SHADE),
		Pouch = kit.pouch or POUCH,
		Leather = LEATHER,
	}
	for _, piece in pieces do
		local limb = character:FindFirstChild(piece.limb)
		if not limb or not limb:IsA("BasePart") or (piece.rigs and not piece.rigs[rig]) then
			continue
		end
		local part = Instance.new("Part")
		part.Name = piece.role
		part.Size = piece.size(limb.Size)
		part.Color = colours[piece.role]
		part.Material = Enum.Material.SmoothPlastic
		attach(gear, limb, part, CFrame.new(piece.at(limb.Size)), anchored)
	end
end

local function wearHeadgear(gear: Model, character: Model, kit: Kit, anchored: boolean)
	local worn = kit.headgear
	local style = worn and Headgear.get(worn.style)
	local head = character:FindFirstChild("Head")
	if not worn or not style or not head or not head:IsA("BasePart") then
		return
	end
	local colours = { main = worn.main, trim = worn.trim, dark = LEATHER }
	for _, piece in style.pieces do
		local size = Vector3.new(piece.size[1], piece.size[2], piece.size[3])
		local offset = CFrame.new(piece.at[1], piece.at[2], piece.at[3])
		local tilt = piece.tilt
		if tilt then
			offset *= CFrame.Angles(math.rad(tilt[1]), math.rad(tilt[2]), math.rad(tilt[3]))
		end
		local part = Instance.new("Part")
		part.Name = "Headgear"
		if piece.shape == "Dome" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		elseif piece.shape ~= "Box" then
			part.Shape = Enum.PartType.Cylinder -- lies along x
			if piece.shape == "Round" then
				size = Vector3.new(size.Y, size.X, size.Z)
				offset *= CFrame.Angles(0, 0, math.pi / 2)
			end
		end
		part.Size = size
		local knitted = style.knit and piece.color == "main"
		local colour = colours[piece.color]
		part.Color = if knitted then colour:Lerp(Color3.new(1, 1, 1), KNIT_LIFT) else colour
		part.Material = if knitted then Enum.Material.Fabric else Enum.Material.SmoothPlastic
		attach(gear, head, part, offset, anchored)
	end
end

-- Puts a set of gear on a soldier, in place of any they already wear.
-- `anchored` is for a model in a menu, whose welds never run.
function SoldierGear.fit(character: Model, kit: Kit, anchored: boolean?)
	local old = character:FindFirstChild(GEAR_NAME)
	if old then
		old:Destroy()
	end
	local gear = Instance.new("Model")
	gear.Name = GEAR_NAME
	wearRig(gear, character, kit, anchored == true)
	wearHeadgear(gear, character, kit, anchored == true)
	gear.Parent = character
end

return SoldierGear
