--!strict
-- Window panes that break (Maps/Houses). Every shot the server has accepted, by
-- a player or a bot, breaks each pane it goes through; so does a soldier jumping
-- through one. A broken pane stays broken until the map is next built. The
-- Broken attribute tells the clients, who draw the splinters (Effects/Glass).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)

local TargetRegistry = require(script.Parent.TargetRegistry)

local GlassService = {}

local function smash(pane: BasePart)
	pane:SetAttribute(GlassCast.BROKEN, true)
	pane.Transparency = 1
	pane.CanQuery = false
	pane.CanTouch = false
end

-- Breaks the panes in the way of one accepted shot.
function GlassService.shot(origin: Vector3, directions: { Vector3 }, range: number)
	local panes = RaycastParams.new()
	panes.FilterType = Enum.RaycastFilterType.Include
	panes.FilterDescendantsInstances = CollectionService:GetTagged(GlassCast.TAG)
	local solid = RaycastParams.new()
	solid.FilterType = Enum.RaycastFilterType.Exclude
	solid.FilterDescendantsInstances = TargetRegistry.models()
	solid.RespectCanCollide = true
	for _, direction in directions do
		GlassCast.along(Workspace, panes, solid, origin, direction * range, smash)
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
