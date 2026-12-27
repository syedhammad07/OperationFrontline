--!strict
-- Ray parameters that see only what breaks (GlassCast). A map has hundreds of
-- such parts and a firefight dozens of shots a second, so the list is gathered
-- again only after parts have come or gone.

local CollectionService = game:GetService("CollectionService")

local GlassCast = require(script.Parent.GlassCast)

local Fragile = {}

-- Returns a function that gives the up-to-date parameters.
function Fragile.filter(): () -> RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local stale = true
	local function spoil()
		stale = true
	end
	for _, tag in { GlassCast.TAG, GlassCast.LOOSE_TAG } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(spoil)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(spoil)
	end
	return function()
		if stale then
			stale = false
			local parts = CollectionService:GetTagged(GlassCast.TAG)
			for _, part in CollectionService:GetTagged(GlassCast.LOOSE_TAG) do
				table.insert(parts, part)
			end
			params.FilterDescendantsInstances = parts
		end
		return params
	end
end

return Fragile
