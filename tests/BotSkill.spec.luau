--!strict
-- Bot skill (AUDIT_2026-12-22: bots were too hard for new players): beginners
-- meet mostly Recruits, a player who keeps dying gets easier ones, and aim
-- starts wide and settles.

local BotSkill = require("../src/shared/Match/BotSkill")
local T = require("./lib/TestKit")

local function share(level: number, id: string): number
	local count = 0
	for index = 0, 99 do
		if BotSkill.pick(level, index / 100).id == id then
			count += 1
		end
	end
	return count
end

T.describe("Bot skill", function()
	T.it("gives beginners mostly Recruits and no Veterans", function()
		T.equal(share(1, "Recruit"), 80)
		T.equal(share(1, "Veteran"), 0)
	end)

	T.it("gives experienced players mostly Regulars and Veterans", function()
		T.equal(share(20, "Recruit"), 10)
		T.equal(share(20, "Veteran") > 30, true)
	end)

	T.it("eases off for someone who keeps dying and steps up for someone far ahead", function()
		T.equal(BotSkill.effectiveLevel(10, 2, 9), 1)
		T.equal(BotSkill.effectiveLevel(1, 0, 9), 1)
		T.equal(BotSkill.effectiveLevel(5, 12, 2), 14)
		T.equal(BotSkill.effectiveLevel(5, 4, 4), 5)
	end)

	T.it("orders the tiers from easiest to hardest", function()
		local easy, middle, hard = BotSkill.Recruit, BotSkill.Regular, BotSkill.Veteran
		T.equal(easy.reactionSeconds > middle.reactionSeconds, true)
		T.equal(middle.reactionSeconds > hard.reactionSeconds, true)
		T.equal(easy.spreadDegrees > middle.spreadDegrees, true)
		T.equal(middle.spreadDegrees > hard.spreadDegrees, true)
		T.equal(easy.oneShotGuns, false)
	end)

	T.it("aims wide at first, settles, and misses runners more", function()
		local skill = BotSkill.Regular
		T.near(BotSkill.spread(skill, 0, 0), skill.spreadDegrees * skill.firstShotSpread, 1e-6)
		T.near(BotSkill.spread(skill, 10, 0), skill.spreadDegrees, 1e-6)
		T.equal(BotSkill.spread(skill, 10, 22) > BotSkill.spread(skill, 10, 0), true)
	end)
end)

return T.finish()
