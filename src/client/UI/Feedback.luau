--!strict
-- Opens Roblox's own box for telling the developer what you think. Roblox allows
-- one piece of feedback a day per player, and never tells the game whether
-- anything was sent, so nothing in the game may depend on it.

local SocialService = game:GetService("SocialService")

local Feedback = {}

local open = false

-- Yields until the box is closed. False if Roblox would not open it.
function Feedback.ask(): boolean
	if open then
		return true
	end
	open = true
	local ok, problem = pcall(function()
		SocialService:PromptFeedbackSubmissionAsync()
	end)
	open = false
	if not ok then
		warn(`[Feedback] Roblox did not open the feedback box: {problem}`)
	end
	return ok
end

return Feedback
