--!strict
-- The things in the world that Domination and Capture the Flag are played
-- with: a low ring round each zone, the flags, and the stands they come from.
-- None of it can be bumped into, shot, or stood behind. Clients colour it, as
-- each side sees its own in blue (Client/Effects/ObjectiveView).

local ObjectiveModels = {}

local RING_PIECES = 24
local RING_HEIGHT = 0.5
local RING_THICKNESS = 0.35
local POLE_HEIGHT = 9
local CLOTH = Vector3.new(0.12, 2.6, 4)
local PLAIN = Color3.fromRGB(225, 225, 220)
local DARK = Color3.fromRGB(38, 41, 46)
local WELD_NAME = "CarryWeld"
local ON_BACK = CFrame.new(0.35, 0.2, 0.85) * CFrame.Angles(math.rad(-12), 0, math.rad(-10))

local function part(parent: Instance, name: string, size: Vector3, color: Color3): Part
	local created = Instance.new("Part")
	created.Name = name
	created.Size = size
	created.Color = color
	created.Material = Enum.Material.SmoothPlastic
	created.Anchored = true
	created.CanCollide = false
	created.CanQuery = false
	created.CanTouch = false
	created.CastShadow = false
	created.Massless = true
	created.Parent = parent
	return created
end

-- Returns the zone's middle, an unseen part that carries its attributes.
function ObjectiveModels.zone(parent: Instance, letter: string, place: Vector3, radius: number): BasePart
	local middle = part(parent, `Zone_{letter}`, Vector3.new(1, 1, 1), PLAIN)
	middle.Transparency = 1
	middle.CFrame = CFrame.new(place + Vector3.new(0, 0.5, 0))
	middle:SetAttribute("Zone", letter)
	local length = 2 * math.pi * radius / RING_PIECES * 0.72 -- gaps between the pieces
	for index = 1, RING_PIECES do
		local angle = 2 * math.pi * index / RING_PIECES
		local piece = part(middle, "Ring", Vector3.new(length, RING_HEIGHT, RING_THICKNESS), PLAIN)
		piece.Material = Enum.Material.Neon
		piece.Transparency = 0.25
		piece.CFrame = CFrame.new(place) * CFrame.Angles(0, angle, 0) * CFrame.new(0, RING_HEIGHT / 2, radius)
	end
	return middle
end

function ObjectiveModels.stand(parent: Instance, team: string, place: Vector3)
	local base = part(parent, `Stand_{team}`, Vector3.new(0.4, 5, 5), DARK)
	base.Shape = Enum.PartType.Cylinder
	base.CFrame = CFrame.new(place + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	base:SetAttribute("StandTeam", team)
	local rim = part(base, "Rim", Vector3.new(0.3, 6, 6), PLAIN)
	rim.Shape = Enum.PartType.Cylinder
	rim.Material = Enum.Material.Neon
	rim.CFrame = base.CFrame * CFrame.new(-0.1, 0, 0)
end

function ObjectiveModels.flag(parent: Instance, team: string): Model
	local model = Instance.new("Model")
	model.Name = `Flag_{team}`
	model:SetAttribute("FlagTeam", team)
	local pole = part(model, "Pole", Vector3.new(0.25, POLE_HEIGHT, 0.25), Color3.fromRGB(190, 192, 196))
	pole.Material = Enum.Material.Metal
	local cloth = part(model, "Cloth", CLOTH, PLAIN)
	cloth.Material = Enum.Material.SmoothPlastic
	cloth.CFrame = pole.CFrame * CFrame.new(0, POLE_HEIGHT / 2 - CLOTH.Y / 2 - 0.2, CLOTH.Z / 2)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = pole, cloth
	weld.Parent = pole
	model.PrimaryPart = pole
	model.Parent = parent
	return model
end

local function letGo(model: Model)
	local pole = model.PrimaryPart
	local weld = if pole then pole:FindFirstChild(WELD_NAME) else nil
	if weld then
		weld:Destroy()
	end
end

local function setAnchored(model: Model, anchored: boolean)
	for _, item in model:GetChildren() do
		if item:IsA("BasePart") then
			item.Anchored = anchored
		end
	end
end

-- Stands the flag up with its foot at `place`.
function ObjectiveModels.plant(model: Model, place: Vector3)
	letGo(model)
	setAnchored(model, true)
	model:PivotTo(CFrame.new(place + Vector3.new(0, POLE_HEIGHT / 2, 0)))
end

-- Straps it to a soldier's back.
function ObjectiveModels.carry(model: Model, soldier: Model)
	local back = soldier:FindFirstChild("UpperTorso")
	local pole = model.PrimaryPart
	if not pole or not back or not back:IsA("BasePart") then
		return
	end
	local existing = pole:FindFirstChild(WELD_NAME)
	if existing and existing:IsA("Weld") and existing.Part0 == back then
		return
	end
	letGo(model)
	model:PivotTo(back.CFrame * ON_BACK * CFrame.new(0, POLE_HEIGHT / 2 - 1.5, 0))
	local weld = Instance.new("Weld")
	weld.Name = WELD_NAME
	weld.Part0, weld.Part1 = back, pole
	weld.C0 = ON_BACK * CFrame.new(0, POLE_HEIGHT / 2 - 1.5, 0)
	weld.Parent = pole
	setAnchored(model, false)
end

return ObjectiveModels
