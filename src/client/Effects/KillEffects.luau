--!strict
-- Kill effects (docs/M6_DESIGN.md, Customisation): when a player with a kill
-- effect equipped gets a kill, every client nearby draws the burst where the
-- victim fell. The server sends the killer's effect id and the position with
-- the kill feed event. Built only from Roblox's bundled particle textures and
-- a short light flash; nothing uploaded.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)

local KillEffects = {}

local MAX_DISTANCE = 300 -- studs from the camera; farther bursts are skipped
local LIFETIME_SECONDS = 3
local TEXTURES = {
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	spark = "rbxasset://textures/particles/fire_sparks_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
}

type Recipe = {
	texture: string,
	count: number,
	speed: NumberRange,
	lifetime: NumberRange,
	size: number,
	acceleration: Vector3,
	light: number, -- LightEmission
	spin: boolean,
	flash: boolean,
}

local RECIPES: { [string]: Recipe } = {
	Sparks = {
		texture = TEXTURES.spark,
		count = 40,
		speed = NumberRange.new(18, 30),
		lifetime = NumberRange.new(0.3, 0.7),
		size = 0.5,
		acceleration = Vector3.new(0, -40, 0),
		light = 1,
		spin = false,
		flash = true,
	},
	Embers = {
		texture = TEXTURES.fire,
		count = 30,
		speed = NumberRange.new(4, 10),
		lifetime = NumberRange.new(0.8, 1.6),
		size = 0.8,
		acceleration = Vector3.new(0, 8, 0),
		light = 1,
		spin = true,
		flash = true,
	},
	Confetti = {
		texture = TEXTURES.sparkle,
		count = 60,
		speed = NumberRange.new(10, 22),
		lifetime = NumberRange.new(1, 1.8),
		size = 0.6,
		acceleration = Vector3.new(0, -20, 0),
		light = 0.3,
		spin = true,
		flash = false,
	},
	Frost = {
		texture = TEXTURES.sparkle,
		count = 45,
		speed = NumberRange.new(3, 9),
		lifetime = NumberRange.new(1, 2),
		size = 0.9,
		acceleration = Vector3.new(0, -2, 0),
		light = 0.8,
		spin = true,
		flash = true,
	},
	Void = {
		texture = TEXTURES.smoke,
		count = 18,
		speed = NumberRange.new(1, 4),
		lifetime = NumberRange.new(0.8, 1.4),
		size = 3,
		acceleration = Vector3.new(0, 3, 0),
		light = 0,
		spin = true,
		flash = false,
	},
	Lightning = {
		texture = TEXTURES.spark,
		count = 70,
		speed = NumberRange.new(30, 50),
		lifetime = NumberRange.new(0.1, 0.35),
		size = 0.4,
		acceleration = Vector3.zero,
		light = 1,
		spin = false,
		flash = true,
	},
	Smoke = {
		texture = TEXTURES.smoke,
		count = 14,
		speed = NumberRange.new(2, 5),
		lifetime = NumberRange.new(1.2, 2.2),
		size = 2.5,
		acceleration = Vector3.new(0, 4, 0),
		light = 0,
		spin = true,
		flash = false,
	},
	Gold = {
		texture = TEXTURES.sparkle,
		count = 70,
		speed = NumberRange.new(8, 20),
		lifetime = NumberRange.new(0.8, 1.5),
		size = 0.9,
		acceleration = Vector3.new(0, -10, 0),
		light = 1,
		spin = true,
		flash = true,
	},
}

local function rgb(triple: { number }): Color3
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

-- Draws effect `effectId` at `position` (also used by the Customise preview).
function KillEffects.play(effectId: string, position: Vector3)
	local item = Catalog.get("KillEffect", effectId)
	local recipe = item and item.style and RECIPES[item.style]
	if not item or not recipe then
		return
	end
	local main = rgb(item.colors.main)
	local glow = rgb(item.colors.glow)
	local anchor = Instance.new("Part")
	anchor.Name = `KillEffect{effectId}`
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = position + Vector3.new(0, 2, 0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = recipe.texture
	emitter.Enabled = false
	emitter.Color = ColorSequence.new(main, glow)
	emitter.Size = NumberSequence.new(recipe.size, 0)
	emitter.Transparency = NumberSequence.new(0, 1)
	emitter.Speed = recipe.speed
	emitter.Lifetime = recipe.lifetime
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = recipe.acceleration
	emitter.LightEmission = recipe.light
	emitter.Drag = 2
	if recipe.spin then
		emitter.RotSpeed = NumberRange.new(-180, 180)
		emitter.Rotation = NumberRange.new(0, 360)
	end
	emitter.Parent = anchor
	if recipe.flash then
		local light = Instance.new("PointLight")
		light.Color = glow
		light.Range = 14
		light.Brightness = 4
		light.Parent = anchor
		task.delay(0.15, function()
			light.Enabled = false
		end)
	end
	anchor.Parent = Workspace
	emitter:Emit(recipe.count)
	task.delay(LIFETIME_SECONDS, function()
		anchor:Destroy()
	end)
end

local function onKillFeed(...: any)
	local args = table.pack(...)
	local effectId = args[7]
	local position = args[8]
	if typeof(effectId) ~= "string" or typeof(position) ~= "Vector3" then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - position).Magnitude > MAX_DISTANCE then
		return
	end
	KillEffects.play(effectId, position)
end

function KillEffects.start()
	Remotes.event("KillFeed").OnClientEvent:Connect(onKillFeed)
end

return KillEffects
