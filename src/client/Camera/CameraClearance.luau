--!strict
-- How far a camera can back away from a point before something hides the view.
-- Used by third person and the killcam. Anything solid counts, and so do tree
-- crowns and house windows, broken or not (outside one, the wall would hide the
-- player); thin decoration such as wires and signs is ignored, or the camera
-- would jump at every one.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoxGap = require(ReplicatedStorage.Shared.Math.BoxGap)
local GlassCast = require(ReplicatedStorage.Shared.Combat.GlassCast)
local SphereGap = require(ReplicatedStorage.Shared.Math.SphereGap)

local CameraClearance = {}

local RADIUS = 0.4
local BULKY_STUDS = 1.5 -- smallest side of a non-solid part that still blocks the view
local MAX_PASSES = 6
local CROWN_TAG = "ViewBlocker" -- set by CityProps.tree; ray casts cannot see crowns
local IGNORED_FOLDERS = { "Bots", "ClientEffects" }

local function ignored(): { Instance }
	local list: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	for _, name in IGNORED_FOLDERS do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(list, folder)
		end
	end
	return list
end

local function blocksView(part: BasePart): boolean
	if part.Transparency > 0.5 then
		return false
	end
	return part.CanCollide or math.min(part.Size.X, part.Size.Y, part.Size.Z) >= BULKY_STUDS
end

local function shareBeforeCrowns(from: Vector3, offset: Vector3): number
	local share = 1
	for _, crown in CollectionService:GetTagged(CROWN_TAG) do
		if crown:IsA("BasePart") and crown:IsDescendantOf(Workspace) then
			local radius = crown.Size.X / 2 + RADIUS
			share = math.min(share, SphereGap.share(from, offset, crown.Position, radius))
		end
	end
	return share
end

local function shareBeforeWindows(from: Vector3, offset: Vector3): number
	local share = 1
	for _, pane in CollectionService:GetTagged(GlassCast.TAG) do
		if pane:IsA("BasePart") and pane:IsDescendantOf(Workspace) then
			share = math.min(share, BoxGap.share(from, offset, pane.Position, pane.Size, RADIUS))
		end
	end
	return share
end

local function shareBeforeSolids(from: Vector3, offset: Vector3): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = ignored()
	for _ = 1, MAX_PASSES do
		local hit = Workspace:Spherecast(from, RADIUS, offset, params)
		if not hit then
			return 1
		end
		if blocksView(hit.Instance :: BasePart) then
			return hit.Distance / offset.Magnitude
		end
		params:AddToFilter(hit.Instance)
	end
	return 1
end

-- The share of `offset` (0..1) a camera can move away from `from`.
function CameraClearance.share(from: Vector3, offset: Vector3): number
	return math.min(
		shareBeforeSolids(from, offset),
		shareBeforeCrowns(from, offset),
		shareBeforeWindows(from, offset)
	)
end

return CameraClearance
