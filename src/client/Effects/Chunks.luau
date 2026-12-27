--!strict
-- Bits of a broken thing: small solid blocks in its own colour and material,
-- thrown outwards, that drop to the floor and vanish. On this client only.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(ReplicatedStorage.Shared.Combat.CollisionGroups)
local Effects = require(script.Parent.Parent.Weapons.Effects)

local Chunks = {}

export type Pieces = { count: number, size: number, speed: number }

local SECONDS = 1.6
local LIMIT = 70 -- at once, so a burst through a market stall stays cheap
local SPIN = 14 -- radians a second

local random = Random.new()
local flying = 0

local function chunk(from: BasePart, pieces: Pieces): BasePart
	local part = Instance.new("Part")
	part.Name = "Chunk"
	part.Size = Vector3.new(
		pieces.size * random:NextNumber(0.6, 1.4),
		pieces.size * random:NextNumber(0.25, 0.6),
		pieces.size * random:NextNumber(0.5, 1.1)
	)
	part.Color = from.Color:Lerp(Color3.new(), random:NextNumber(0, 0.25))
	part.Material = from.Material
	part.CollisionGroup = CollisionGroups.DEBRIS
	part.CanQuery, part.CanTouch, part.CastShadow = false, false, false
	local inside = Vector3.new(
		random:NextNumber(-0.4, 0.4) * from.Size.X,
		random:NextNumber(-0.4, 0.4) * from.Size.Y,
		random:NextNumber(-0.4, 0.4) * from.Size.Z
	)
	local turn = random:NextNumber(0, 2 * math.pi)
	part.CFrame = from.CFrame * CFrame.new(inside) * CFrame.Angles(turn, turn * 2, 0)
	local away = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(0.2, 1.4), random:NextNumber(-1, 1))
	part.AssemblyLinearVelocity = away * pieces.speed
	part.AssemblyAngularVelocity = random:NextUnitVector() * SPIN
	return part
end

-- Throws the pieces of `from`, which is about to be hidden.
function Chunks.throw(from: BasePart, pieces: Pieces)
	for _ = 1, pieces.count do
		if flying >= LIMIT then
			return
		end
		local part = chunk(from, pieces)
		flying += 1
		part.Destroying:Once(function()
			flying -= 1
		end)
		part.Parent = Effects.folder()
		Debris:AddItem(part, SECONDS)
	end
end

return Chunks
