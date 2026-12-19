--!strict
-- Counts each player's shots, hits and kills per gun during a match, for
-- accuracy, weapon levels and camo challenges (docs/M5_DESIGN.md). No
-- dependencies: CombatService counts shots and hits, MatchService counts
-- kills, clears the counts when a match goes live and takes them at the end.

local ShotTally = {}

export type WeaponTally = { kills: number, headshots: number, shotsFired: number, shotsHit: number }
export type Tally = { shotsFired: number, shotsHit: number, weapons: { [string]: WeaponTally } }

local tallies: { [Player]: Tally } = {}

local function tallyFor(player: Player): Tally
	local tally = tallies[player]
	if not tally then
		tally = { shotsFired = 0, shotsHit = 0, weapons = {} }
		tallies[player] = tally
	end
	return tally
end

local function weaponFor(player: Player, weaponId: string): (Tally, WeaponTally)
	local tally = tallyFor(player)
	local weapon = tally.weapons[weaponId]
	if not weapon then
		weapon = { kills = 0, headshots = 0, shotsFired = 0, shotsHit = 0 }
		tally.weapons[weaponId] = weapon
	end
	return tally, weapon
end

-- One trigger pull that the server accepted (a shotgun blast is one shot).
function ShotTally.fired(player: Player, weaponId: string)
	local tally, weapon = weaponFor(player, weaponId)
	tally.shotsFired += 1
	weapon.shotsFired += 1
end

-- A shot that damaged someone; counted once per shot, not per pellet.
function ShotTally.hit(player: Player, weaponId: string)
	local tally, weapon = weaponFor(player, weaponId)
	tally.shotsHit += 1
	weapon.shotsHit += 1
end

function ShotTally.kill(player: Player, weaponId: string, headshot: boolean)
	local _, weapon = weaponFor(player, weaponId)
	weapon.kills += 1
	if headshot then
		weapon.headshots += 1
	end
end

-- This player's counts so far, cleared.
function ShotTally.take(player: Player): Tally
	local tally = tallyFor(player)
	tallies[player] = nil
	return tally
end

function ShotTally.resetAll()
	table.clear(tallies)
end

function ShotTally.forget(player: Player)
	tallies[player] = nil
end

return ShotTally
