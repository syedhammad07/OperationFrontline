--!strict
-- How good a bot is (AUDIT_2026-12-22: bots killed new players every 18 s or
-- so). Three tiers, mixed by how experienced the people in the match are, and
-- shifted when someone is being beaten badly or is running away with it.
-- Pure: random numbers are passed in.

local BotSkill = {}

export type Skill = {
	read id: string,
	read reactionSeconds: number, -- from seeing an enemy to the first shot
	read spreadDegrees: number, -- once the bot has settled on a target
	read firstShotSpread: number, -- times spreadDegrees for the first round
	read settleSeconds: number, -- from the first round to full accuracy
	read headAimChance: number,
	read burstMin: number,
	read burstMax: number,
	read pauseMin: number,
	read pauseMax: number,
	read turnSpeed: number, -- radians per second
	read strafeChance: number, -- of sidestepping rather than standing still
	read retreatHealth: number, -- share of health at which it looks for cover
	read oneShotGuns: boolean, -- may carry a sniper rifle
}

BotSkill.Recruit = table.freeze({
	id = "Recruit",
	reactionSeconds = 0.95,
	spreadDegrees = 4.2,
	firstShotSpread = 2.4,
	settleSeconds = 1.6,
	headAimChance = 0.02,
	burstMin = 2,
	burstMax = 4,
	pauseMin = 0.8,
	pauseMax = 1.5,
	turnSpeed = 5,
	strafeChance = 0.35,
	retreatHealth = 0.25,
	oneShotGuns = false,
}) :: Skill

BotSkill.Regular = table.freeze({
	id = "Regular",
	reactionSeconds = 0.65,
	spreadDegrees = 3,
	firstShotSpread = 2,
	settleSeconds = 1.1,
	headAimChance = 0.07,
	burstMin = 3,
	burstMax = 5,
	pauseMin = 0.55,
	pauseMax = 1.1,
	turnSpeed = 7,
	strafeChance = 0.6,
	retreatHealth = 0.35,
	oneShotGuns = false,
}) :: Skill

BotSkill.Veteran = table.freeze({
	id = "Veteran",
	reactionSeconds = 0.45,
	spreadDegrees = 2.2,
	firstShotSpread = 1.6,
	settleSeconds = 0.7,
	headAimChance = 0.14,
	burstMin = 3,
	burstMax = 6,
	pauseMin = 0.35,
	pauseMax = 0.8,
	turnSpeed = 9,
	strafeChance = 0.8,
	retreatHealth = 0.4,
	oneShotGuns = true,
}) :: Skill

-- Bots that may shoot at the same person at once. The rest move and wait.
BotSkill.MAX_ATTACKERS = 2

local BEGINNER_LEVEL = 4
local PRACTISED_LEVEL = 12
local BEHIND = 5 -- deaths more than kills before the bots ease off
local AHEAD = 8 -- kills more than deaths before they step up
local STEP = 9 -- levels

-- The level the bots should play at for one person's match so far.
function BotSkill.effectiveLevel(level: number, kills: number, deaths: number): number
	if deaths - kills >= BEHIND then
		return math.max(1, level - STEP)
	elseif kills - deaths >= AHEAD then
		return level + STEP
	end
	return level
end

-- The tier for one bot, from the match's level and a random number in [0, 1).
function BotSkill.pick(level: number, roll: number): Skill
	local recruits, regulars = 0.1, 0.55
	if level < BEGINNER_LEVEL then
		recruits, regulars = 0.8, 0.2
	elseif level < PRACTISED_LEVEL then
		recruits, regulars = 0.4, 0.5
	end
	if roll < recruits then
		return BotSkill.Recruit
	elseif roll < recruits + regulars then
		return BotSkill.Regular
	end
	return BotSkill.Veteran
end

-- Aim error in degrees, `sinceFirstShot` seconds into a fight, at a target
-- moving at `targetSpeed` studs per second: running targets are harder to hit.
function BotSkill.spread(skill: Skill, sinceFirstShot: number, targetSpeed: number): number
	local settled = math.clamp(sinceFirstShot / skill.settleSeconds, 0, 1)
	local factor = skill.firstShotSpread + (1 - skill.firstShotSpread) * settled
	return skill.spreadDegrees * factor * (1 + math.clamp(targetSpeed, 0, 30) / 40)
end

return BotSkill
