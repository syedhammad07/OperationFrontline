--!strict
-- The hand going out when the player opens a door or picks something up:
-- whatever they hold dips for a moment and comes back. Only a look: it never
-- holds up a shot. The gun's view and MeleeView both read it.

local ProximityPromptService = game:GetService("ProximityPromptService")

local Reach = {}

local SECONDS = 0.38
local DEPTH = 0.38 -- share of the way down to being put away

local reachedAt = -math.huge

-- How far up what is in hand is held, 1 for all the way.
function Reach.raised(): number
	local progress = (os.clock() - reachedAt) / SECONDS
	if progress >= 1 then
		return 1
	end
	return 1 - DEPTH * math.sin(math.pi * progress) ^ 2
end

function Reach.start()
	ProximityPromptService.PromptTriggered:Connect(function()
		reachedAt = os.clock()
	end)
end

return Reach
