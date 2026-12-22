--!strict
-- Prints how fast every gun kills a full-health soldier (100 HP) at three
-- distances, so balance changes are made from numbers: `lune run scripts/balance`.
-- Time is from the first hit to the last with every shot landing on the chest
-- (or the head); a player who misses takes longer.

local Registry = require("../src/shared/Weapons/Registry")
local TimeToKill = require("../src/shared/Combat/TimeToKill")

local ranges = { 30, 100, 250 }
print("gun              class          rpm   mag | shots and seconds, chest | head, at 30 / 100 / 250 studs")
for _, config in Registry.all() do
	local cells = {}
	for _, zone in { "Torso", "Head" } do
		for _, range in ranges do
			local kill = TimeToKill.at(config, range, zone :: any)
			table.insert(cells, string.format("%d/%.2f", kill.shots, kill.seconds))
		end
	end
	print(
		string.format(
			"%-16s %-13s %4d %4d | %s",
			config.id,
			config.class,
			config.fireRateRpm,
			config.magazineSize,
			table.concat(cells, "  ")
		)
	)
end
