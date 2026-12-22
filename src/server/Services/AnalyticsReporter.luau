--!strict
-- What the game tells Roblox's own analytics (Creator Hub), so the owner can
-- see where new players stop, what Merits are earned and spent on, and how
-- matches go. Counts only, nothing a player typed. Roblox drops these calls
-- outside a published server; a failure here must never touch the game.

local AnalyticsService = game:GetService("AnalyticsService")

local AnalyticsReporter = {}

local CURRENCY = "Merits"
-- The first minutes of a new player, in order.
local ONBOARDING = table.freeze({ "Joined", "Deployed", "FirstKill", "FirstMatch", "ThirdMatch" })

local newcomers: { [Player]: { [number]: boolean } } = {}

local function send(what: string, call: () -> ())
	local ok, message = pcall(call)
	if not ok then
		warn(`[AnalyticsReporter] {what} was not recorded: {message}`)
	end
end

-- Someone whose profile shows no finished match is followed through the steps.
function AnalyticsReporter.newcomer(player: Player)
	if not newcomers[player] then
		newcomers[player] = {}
		AnalyticsReporter.step(player, "Joined")
	end
end

function AnalyticsReporter.step(player: Player, name: string)
	local seen = newcomers[player]
	local index = table.find(ONBOARDING, name)
	if not seen or not index or seen[index] then
		return
	end
	seen[index] = true
	send(name, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, index, name)
	end)
end

-- Merits in (positive) or out (negative). `reason` names the source or item.
function AnalyticsReporter.merits(
	player: Player,
	change: number,
	balance: number,
	kind: string,
	reason: string
)
	if change == 0 then
		return
	end
	local flow = if change > 0
		then Enum.AnalyticsEconomyFlowType.Source
		else Enum.AnalyticsEconomyFlowType.Sink
	send("Merits", function()
		AnalyticsService:LogEconomyEvent(player, flow, CURRENCY, math.abs(change), balance, kind, reason)
	end)
end

function AnalyticsReporter.match(player: Player, mode: string, map: string, result: string, kills: number)
	send("MatchFinished", function()
		AnalyticsService:LogCustomEvent(player, "MatchFinished", kills, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = mode,
			[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = map,
			[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = result,
		})
	end)
end

function AnalyticsReporter.forget(player: Player)
	newcomers[player] = nil
end

return AnalyticsReporter
