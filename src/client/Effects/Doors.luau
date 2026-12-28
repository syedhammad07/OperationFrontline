--!strict
-- The leaf of every door, drawn and swung on this client. The server's part is
-- an invisible collider that says which way it stands open (its Open
-- attribute); the leaf eases there round its hinge, with the sound of it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local Chunks = require(script.Parent.Chunks)
local Effects = require(script.Parent.Parent.Weapons.Effects)
local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)
local Spring = require(ReplicatedStorage.Shared.Math.Spring)

local Doors = {}

local TAG, OPEN = "Door", "Open"
local OPEN_ANGLE = math.rad(98)
local SWING = { frequency = 2.6, damping = 0.72 }
local AT_REST = 1e-3
local STEEL = Color3.fromRGB(98, 107, 114)
local DARK = Color3.fromRGB(46, 50, 54)
local WARNING = Color3.fromRGB(214, 172, 52)
local PIECES = { count = 16, size = 0.9, speed = 12 }

type Piece = { part: BasePart, rest: CFrame }
type Leaf = {
	door: BasePart,
	model: Model,
	pieces: { Piece },
	hinge: CFrame,
	turn: Spring.State,
	wanted: number,
	moving: boolean,
	connections: { RBXScriptConnection },
}

local leaves: { [BasePart]: Leaf } = {}

local function build(door: BasePart): Leaf
	local size = door.Size
	local model = Instance.new("Model")
	model.Name = "DoorLeaf"
	local pieces: { Piece } = {}
	local function piece(
		name: string,
		dimensions: Vector3,
		at: Vector3,
		color: Color3,
		material: Enum.Material
	)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Size = dimensions
		part.Color = color
		part.Material = material
		part.CastShadow = name == "Leaf"
		part.Parent = model
		-- Measured from the hinge, which is the leaf's left edge.
		table.insert(pieces, { part = part, rest = CFrame.new(at + Vector3.new(size.X / 2, 0, 0)) })
	end
	local w, h, d = size.X, size.Y, size.Z
	local metal, smooth = Enum.Material.Metal, Enum.Material.SmoothPlastic
	piece("Leaf", Vector3.new(w, h, d * 0.7), Vector3.zero, STEEL, metal)
	for _, side in { -1, 1 } do
		local face = side * d * 0.36
		piece("Panel", Vector3.new(w * 0.76, h * 0.3, 0.06), Vector3.new(0, -h * 0.2, face), DARK, metal)
		piece("Kick", Vector3.new(w * 0.92, 0.7, 0.05), Vector3.new(0, -h / 2 + 0.45, face), DARK, metal)
		piece("Stripe", Vector3.new(w * 0.92, 0.16, 0.05), Vector3.new(0, h * 0.06, face), WARNING, smooth)
		piece("Port", Vector3.new(w * 0.34, 1.1, 0.06), Vector3.new(0, h * 0.27, face), DARK, smooth)
		local lever = Vector3.new(w / 2 - 0.65, -h * 0.02, face + side * 0.12)
		piece("Handle", Vector3.new(0.6, 0.12, 0.12), lever, Color3.fromRGB(168, 172, 176), metal)
	end
	model.Parent = Effects.folder()
	return {
		door = door,
		model = model,
		pieces = pieces,
		hinge = door.CFrame * CFrame.new(-w / 2, 0, 0),
		turn = Spring.rest(0),
		wanted = 0,
		moving = false,
		connections = {},
	}
end

local function pose(leaf: Leaf)
	local frame = leaf.hinge * CFrame.Angles(0, leaf.turn.position, 0)
	for _, piece in leaf.pieces do
		piece.part.CFrame = frame * piece.rest
	end
end

local function remove(door: BasePart)
	local leaf = leaves[door]
	if leaf then
		leaves[door] = nil
		for _, connection in leaf.connections do
			connection:Disconnect()
		end
		leaf.model:Destroy()
	end
end

local function wantedTurn(door: BasePart): number
	local way = door:GetAttribute(OPEN)
	return if typeof(way) == "number" then way * OPEN_ANGLE else 0
end

local function add(instance: Instance)
	if not instance:IsA("BasePart") or leaves[instance] or instance:GetAttribute(GlassCast.BROKEN) then
		return
	end
	local door = instance
	local leaf = build(door)
	leaves[door] = leaf
	leaf.wanted = wantedTurn(door)
	leaf.turn = Spring.rest(leaf.wanted) -- as it already stands when this player joins
	pose(leaf)
	table.insert(
		leaf.connections,
		door:GetAttributeChangedSignal(OPEN):Connect(function()
			leaf.wanted = wantedTurn(door)
			leaf.moving = true
			AudioController.prop(if leaf.wanted == 0 then "DoorClose" else "DoorOpen", door.Position)
		end)
	)
	table.insert(
		leaf.connections,
		door:GetAttributeChangedSignal(GlassCast.BROKEN):Connect(function()
			local whole = leaf.pieces[1].part
			Chunks.throw(whole, PIECES)
			AudioController.prop("DoorBreak", door.Position)
			remove(door)
		end)
	)
end

local function animate(dt: number)
	for _, leaf in leaves do
		if leaf.moving then
			leaf.turn = Spring.step(leaf.turn, leaf.wanted, SWING, dt)
			local turn = leaf.turn
			if math.abs(turn.position - leaf.wanted) < AT_REST and math.abs(turn.velocity) < AT_REST then
				leaf.turn = Spring.rest(leaf.wanted)
				leaf.moving = false
			end
			pose(leaf)
		end
	end
end

function Doors.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove :: any)
	for _, door in CollectionService:GetTagged(TAG) do
		add(door)
	end
	RunService.PreRender:Connect(animate)
end

return Doors
