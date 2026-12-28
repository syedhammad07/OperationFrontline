--!strict
-- Solid things that can be shot or beaten to pieces: wooden crates and the
-- doors of the Kill House (GlassCast.SOLID_TAG). Unlike glass and pots these
-- stop bullets and block the way, so only the server breaks them; a client
-- shows it when the Broken attribute arrives and never guesses.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local TargetRegistry = require(script.Parent.TargetRegistry)

local BreakService = {}

BreakService.HEALTH = "Health" -- attribute: damage it can still take
local FALLBACK_HEALTH = 150

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local stale = true

local function smash(hit: BasePart)
	for _, part in GlassCast.together(hit) do
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part:SetAttribute(GlassCast.BROKEN, true)
	end
end

-- Damages `part` if it is such a thing. Returns whether it is.
function BreakService.strike(part: Instance, damage: number): boolean
	if not part:IsA("BasePart") or not part:HasTag(GlassCast.SOLID_TAG) then
		return false
	end
	if part:GetAttribute(GlassCast.BROKEN) then
		return false
	end
	local health = part:GetAttribute(BreakService.HEALTH)
	local left = (if typeof(health) == "number" then health else FALLBACK_HEALTH) - damage
	part:SetAttribute(BreakService.HEALTH, left)
	if left <= 0 then
		smash(part)
	end
	return true
end

local function targets(): RaycastParams
	if stale then
		stale = false
		params.FilterDescendantsInstances = CollectionService:GetTagged(GlassCast.SOLID_TAG)
	end
	return params
end

-- An accepted shot: damages the first such thing each pellet meets, unless
-- something else stops it before.
function BreakService.shot(origin: Vector3, directions: { Vector3 }, range: number, damage: number)
	local solid: RaycastParams? = nil
	for _, direction in directions do
		local hit = Workspace:Raycast(origin, direction * range, targets())
		if hit then
			local others = solid
			if not others then
				others = RaycastParams.new()
				others.FilterDescendantsInstances = TargetRegistry.models()
				others.RespectCanCollide = true
				solid = others
			end
			local first = Workspace:Raycast(origin, direction * range, others)
			if first and first.Instance == hit.Instance then
				BreakService.strike(hit.Instance, damage)
			end
		end
	end
end

function BreakService.start()
	local function spoil()
		stale = true
	end
	CollectionService:GetInstanceAddedSignal(GlassCast.SOLID_TAG):Connect(spoil)
	CollectionService:GetInstanceRemovedSignal(GlassCast.SOLID_TAG):Connect(spoil)
end

return BreakService
