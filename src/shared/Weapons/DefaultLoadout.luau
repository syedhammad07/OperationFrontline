--!strict
-- The loadout every player spawns with in M1. Client and server both read this
-- file so their predictions agree. Loadout selection replaces it in M6.

local Loadout = require("./Loadout")

local slots: Loadout.Slots = {
	Primary = "WardenM5",
	Secondary = "P9Service",
}

return table.freeze(slots)
