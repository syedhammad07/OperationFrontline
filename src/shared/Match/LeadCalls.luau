--!strict
-- When the announcer calls a change of lead. Calling every change filled the
-- middle of the screen: at 2-2 it said "WE LOST THE LEAD" and, in a close
-- match, it went off every few seconds. It now stays quiet early on, ignores
-- ties, and leaves a gap between calls.

local LeadCalls = {}

LeadCalls.QUIET_UNTIL = 5 -- the leader's kills before the first call
LeadCalls.GAP_SECONDS = 20

export type Standing = "Ahead" | "Behind" | "Even"
export type Call = "LeadTaken" | "LeadLost"

-- What to announce now, if anything. `called` is the standing last announced
-- ("Even" at the start of a match).
function LeadCalls.next(called: Standing, now: Standing, topScore: number, sinceLast: number): Call?
	if now == "Even" or now == called then
		return nil
	end
	if topScore < LeadCalls.QUIET_UNTIL or sinceLast < LeadCalls.GAP_SECONDS then
		return nil
	end
	if now == "Ahead" then
		return "LeadTaken"
	end
	-- Falling behind is only news to a side that was told it was in front.
	return if called == "Ahead" then "LeadLost" else nil
end

return LeadCalls
