--!strict
-- Every mode that can be played, and which ones a map vote offers.

local CaptureTheFlag = require("./Modes/CaptureTheFlag")
local Domination = require("./Modes/Domination")
local FreeForAll = require("./Modes/FreeForAll")
local MatchState = require("./MatchState")
local TeamDeathmatch = require("./Modes/TeamDeathmatch")

local ModeList = {}

ModeList.DEFAULT = TeamDeathmatch :: MatchState.Mode
ModeList.ALL = table.freeze({ TeamDeathmatch, Domination, CaptureTheFlag, FreeForAll }) :: { MatchState.Mode }

function ModeList.get(id: string): MatchState.Mode?
	for _, mode in ModeList.ALL do
		if mode.id == id then
			return mode
		end
	end
	return nil
end

-- The mode for each vote choice: different ones as far as they go round, in a
-- new order each time. `roll` gives numbers from 0 to 1.
function ModeList.forVote(choices: number, roll: () -> number): { MatchState.Mode }
	local picked: { MatchState.Mode } = {}
	local left: { MatchState.Mode } = {}
	for _ = 1, choices do
		if #left == 0 then
			left = table.clone(ModeList.ALL)
		end
		local index = math.min(#left, 1 + math.floor(roll() * #left))
		table.insert(picked, table.remove(left, index) :: MatchState.Mode)
	end
	return picked
end

return ModeList
