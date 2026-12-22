--!strict
-- The announcer's lead calls: news, not noise.

local LeadCalls = require("../src/shared/Match/LeadCalls")
local T = require("./lib/TestKit")

T.describe("LeadCalls", function()
	local later = LeadCalls.GAP_SECONDS

	T.it("calls a lead won and a lead lost", function()
		T.equal(LeadCalls.next("Even", "Ahead", 12, later), "LeadTaken")
		T.equal(LeadCalls.next("Ahead", "Behind", 20, later), "LeadLost")
		T.equal(LeadCalls.next("Behind", "Ahead", 20, later), "LeadTaken")
	end)

	T.it("says nothing at a tie: the lead is not lost at 2-2", function()
		T.equal(LeadCalls.next("Ahead", "Even", 20, later), nil)
	end)

	T.it("stays quiet in the first kills and between calls", function()
		T.equal(LeadCalls.next("Even", "Ahead", LeadCalls.QUIET_UNTIL - 1, later), nil)
		T.equal(LeadCalls.next("Ahead", "Behind", 20, later - 1), nil)
	end)

	T.it("does not tell a side it lost a lead it never had", function()
		T.equal(LeadCalls.next("Even", "Behind", 20, later), nil)
	end)

	T.it("does not repeat itself", function()
		T.equal(LeadCalls.next("Ahead", "Ahead", 30, later), nil)
	end)
end)

return T.finish()
