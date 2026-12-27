--!strict
-- Things that break: window panes (Maps/Houses) and the loose things on a map
-- (Maps/Breakables). Every shot the server has accepted, by a player or a bot,
-- breaks each one it goes through; a soldier jumping through a window breaks
-- that too. What is broken stays broken until the map is next built. The Broken
-- attribute tells the clients, who draw the pieces (Effects/Glass).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Fragile = require(ReplicatedStorage.Shared.Combat.Fragile)
local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local TargetRegistry = require(script.Parent.TargetRegistry)

local GlassService = {}

local fragile = Fragile.filter()

local function smash(hit: BasePart)
	for _, part in GlassCast.together(hit) do
		part:SetAttribute(GlassCast.BROKEN, true)
		part.Transparency = 1
		part.CanQuery = false
		part.CanTouch = false
		for _, child in part:GetChildren() do
			if child:IsA("Light") then
				child:Destroy() -- so that dusk cannot switch it on again
			end
		end
	end
end

-- Breaks what is in the way of one accepted shot.
function GlassService.shot(origin: Vector3, directions: { Vector3 }, range: number)
	local solid = RaycastParams.new()
	solid.FilterType = Enum.RaycastFilterType.Exclude
	solid.FilterDescendantsInstances = TargetRegistry.models()
	solid.RespectCanCollide = true
	local params = fragile()
	for _, direction in directions do
		GlassCast.along(Workspace, params, solid, origin, direction * range, smash)
	end
end

-- A soldier going through a window takes the glass out.
local function watch(pane: Instance)
	if pane:IsA("BasePart") then
		pane.Touched:Connect(function(other)
			local target = TargetRegistry.forPart(other)
			if target and target.humanoid.Health > 0 and not pane:GetAttribute(GlassCast.BROKEN) then
				smash(pane)
			end
		end)
	end
end

function GlassService.start()
	CollectionService:GetInstanceAddedSignal(GlassCast.TAG):Connect(watch)
	for _, pane in CollectionService:GetTagged(GlassCast.TAG) do
		watch(pane)
	end
end

return GlassService
