--!strict
-- What a soldier wears over the uniform: a plate carrier with pouches, a small
-- pack, belt, holster, knee pads, gloves and boots, built from plain parts
-- welded to the body. Without it a soldier is one flat colour from neck to
-- foot. The carrier is a dark shade of the uniform, so the side someone is on
-- still reads at a distance. Nothing here collides, stops a bullet or weighs
-- anything: hitboxes and movement stay those of the bare body.

local SoldierGear = {}

local GEAR_NAME = "Gear"
local POUCH = Color3.fromRGB(62, 58, 48)
local LEATHER = Color3.fromRGB(38, 34, 31)
local CARRIER_SHADE = 0.55 -- how far the uniform's colour goes toward black

type Role = "Carrier" | "Pouch" | "Leather"
type Piece = {
	limb: string,
	role: Role,
	-- Both from the limb's own size, so they fit whatever body it is.
	size: (Vector3) -> Vector3,
	at: (Vector3) -> Vector3,
}

local pieces: { Piece } = {}

local function add(limb: string, role: Role, size: (Vector3) -> Vector3, at: (Vector3) -> Vector3)
	table.insert(pieces, { limb = limb, role = role, size = size, at = at })
end

-- Front and back plates, and the straps that join them over the shoulders.
for _, side in { -1, 1 } do
	add("UpperTorso", "Carrier", function(s)
		return Vector3.new(s.X * 0.8, s.Y * 0.74, 0.18)
	end, function(s)
		return Vector3.new(0, -0.04, side * (s.Z / 2 + 0.07))
	end)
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
end)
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

-- Puts a set of gear on a soldier, in place of any they already wear.
function SoldierGear.fit(character: Model, uniform: Color3)
	local old = character:FindFirstChild(GEAR_NAME)
	if old then
		old:Destroy()
	end
	local colours: { [Role]: Color3 } = {
		Carrier = uniform:Lerp(Color3.new(), CARRIER_SHADE),
		Pouch = POUCH,
		Leather = LEATHER,
	}
	local gear = Instance.new("Model")
	gear.Name = GEAR_NAME
	for _, piece in pieces do
		local limb = character:FindFirstChild(piece.limb)
		if not limb or not limb:IsA("BasePart") then
			continue
		end
		local part = Instance.new("Part")
		part.Name = piece.role
		part.Size = piece.size(limb.Size)
		part.Color = colours[piece.role]
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Massless = true
		part.CastShadow = false -- the body under it already casts one
		local offset = CFrame.new(piece.at(limb.Size))
		part.CFrame = limb.CFrame * offset
		-- Part0 and C0 are also what the killcam reads to place the piece.
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = limb, part
		weld.C0 = offset
		weld.Parent = part
		part.Parent = gear
	end
	gear.Parent = character
end

return SoldierGear
