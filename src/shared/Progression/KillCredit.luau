--!strict
-- Who helped with a kill. Each life keeps a ledger of damage taken by
-- attacker; on death, everyone except the killer who dealt enough damage
-- recently gets an assist (GDD, Progression: assists are worth 50 XP).
-- Pure and immutable.

local KillCredit = {}

type Entry = { read damage: number, read lastAt: number }

export type Ledger = { read [string]: Entry }

export type Tuning = {
	read minDamage: number,
	read windowSeconds: number,
}

-- Placeholders: the GDD names assists but not their rule.
KillCredit.DEFAULT_TUNING = table.freeze({
	minDamage = 20,
	windowSeconds = 10,
}) :: Tuning

local EMPTY: Ledger = table.freeze({}) :: any

function KillCredit.new(): Ledger
	return EMPTY
end

function KillCredit.record(ledger: Ledger, attackerId: string, damage: number, now: number): Ledger
	local copy = table.clone(ledger) :: { [string]: Entry }
	local previous = ledger[attackerId]
	copy[attackerId] = table.freeze({
		damage = (if previous then previous.damage else 0) + damage,
		lastAt = now,
	})
	return table.freeze(copy)
end

-- Attackers credited with an assist, sorted for stable output.
function KillCredit.assists(ledger: Ledger, killerId: string?, now: number, tuning: Tuning?): { string }
	local rules = tuning or KillCredit.DEFAULT_TUNING
	local result: { string } = {}
	for attackerId, entry in ledger do
		if
			attackerId ~= killerId
			and entry.damage >= rules.minDamage
			and now - entry.lastAt <= rules.windowSeconds
		then
			table.insert(result, attackerId)
		end
	end
	table.sort(result)
	return result
end

return KillCredit
