--!strict
-- Names of the physics collision groups. The server sets them up
-- (SoldierService) and Roblox passes them on to every client.

return table.freeze({
	SOLDIERS = "Soldiers", -- every part of a player or a bot
	DEBRIS = "Debris", -- bits of broken things: land on the map, pass through soldiers
})
