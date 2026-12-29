--!strict
-- Counting a group vote: who leads, who wins and when it can close early.
-- Pure, so votes by many players are tested without a server.

local Ballot = {}

-- Votes for each of the `choices` options. `votes` holds one number per voter,
-- so changing your mind moves your vote, and removing a voter removes it.
function Ballot.tally(choices: number, votes: { [any]: number }): { number }
	local counts = table.create(choices, 0)
	for _, choice in votes do
		if counts[choice] then
			counts[choice] += 1
		end
	end
	return counts
end

-- The winning option: the most votes, a tie settled by `roll` (0 up to 1).
-- When nobody voted, any option but `skip` (what was just played) can win.
function Ballot.winner(counts: { number }, roll: number, skip: number?): number
	local best = math.max(0, table.unpack(counts))
	local leaders = {}
	for index, count in counts do
		if count == best and (best > 0 or index ~= skip or #counts == 1) then
			table.insert(leaders, index)
		end
	end
	return leaders[math.clamp(1 + math.floor(roll * #leaders), 1, #leaders)]
end

-- True once every player in the server has voted: no reason to wait longer.
function Ballot.complete(votes: { [any]: number }, players: number): boolean
	local voters = 0
	for _ in votes do
		voters += 1
	end
	return players > 0 and voters >= players
end

return Ballot
