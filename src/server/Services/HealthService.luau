--!strict
-- Health regeneration (GDD: health regenerates after 5 s without damage).
-- Roblox puts a default "Health" script in every character that heals all the
-- time; it is removed here so only this rule applies, to players and bots.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Damage = require(ReplicatedStorage.Shared.Combat.Damage)

local DamageService = require(script.Parent.DamageService)
local TargetRegistry = require(script.Parent.TargetRegistry)

local HealthService = {}

local DEFAULT_REGEN_SCRIPT = "Health"

local function removeDefaultRegen(target: TargetRegistry.Target)
	local script = target.model:FindFirstChild(DEFAULT_REGEN_SCRIPT)
	if script and script:IsA("BaseScript") then
		script:Destroy()
	end
end

local function regenerate(dt: number)
	for _, target in TargetRegistry.all() do
		local humanoid = target.humanoid
		local health = Damage.regenerate(
			humanoid.Health,
			humanoid.MaxHealth,
			DamageService.secondsSinceDamage(target.model),
			dt
		)
		if health ~= humanoid.Health then
			humanoid.Health = health
		end
	end
end

function HealthService.start()
	TargetRegistry.onRegistered(removeDefaultRegen)
	for _, target in TargetRegistry.all() do
		removeDefaultRegen(target)
	end
	RunService.Heartbeat:Connect(regenerate)
end

return HealthService
