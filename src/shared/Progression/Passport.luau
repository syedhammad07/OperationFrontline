--!strict
-- The city passport: every win on a city map adds one stamp for that city, and
-- winning there again adds another. Data and small pure helpers; Profile keeps
-- the counts, Career adds them. Kill House is a training hall in no city, so it
-- has no page here.

local Passport = {}

export type Shape = "Box" | "Round" | "Ticket"

export type City = {
	read id: string, -- the map's id
	read map: string, -- its name, the same as the map module's displayName
	read city: string,
	read country: string,
	read shape: Shape, -- the outline of the stamp
	read ink: { number },
}

Passport.CITIES = table.freeze({
	{
		id = "ShahiChowk",
		map = "Shahi Chowk",
		city = "Lahore",
		country = "Pakistan",
		shape = "Box",
		ink = { 24, 104, 66 },
	},
	{
		id = "MorroAzul",
		map = "Morro Azul",
		city = "Rio de Janeiro",
		country = "Brazil",
		shape = "Round",
		ink = { 22, 88, 160 },
	},
	{
		id = "KhanAlHareer",
		map = "Khan al-Hareer",
		city = "Aleppo",
		country = "Syria",
		shape = "Ticket",
		ink = { 140, 66, 30 },
	},
	{
		id = "GirniLane",
		map = "Girni Lane",
		city = "Mumbai",
		country = "India",
		shape = "Box",
		ink = { 178, 70, 22 },
	},
	{
		id = "OldClockSquare",
		map = "Old Clock Square",
		city = "Prague",
		country = "Czechia",
		shape = "Round",
		ink = { 128, 34, 54 },
	},
	{
		id = "IronLoop",
		map = "Iron Loop",
		city = "Chicago",
		country = "United States",
		shape = "Ticket",
		ink = { 40, 58, 96 },
	},
	{
		id = "PaseoAzul",
		map = "Paseo Azul",
		city = "Havana",
		country = "Cuba",
		shape = "Round",
		ink = { 10, 112, 124 },
	},
	{
		id = "KitsuneAlley",
		map = "Kitsune Alley",
		city = "Tokyo",
		country = "Japan",
		shape = "Box",
		ink = { 184, 34, 40 },
	},
	{
		id = "BabAlNahas",
		map = "Bab al-Nahas",
		city = "Cairo",
		country = "Egypt",
		shape = "Ticket",
		ink = { 122, 88, 16 },
	},
	{
		id = "RueDesEscaliers",
		map = "Rue des Escaliers",
		city = "Montreal",
		country = "Canada",
		shape = "Round",
		ink = { 64, 62, 140 },
	},
	{
		id = "CanalDorato",
		map = "Canal Dorato",
		city = "Venice",
		country = "Italy",
		shape = "Ticket",
		ink = { 104, 42, 112 },
	},
	{
		id = "JadeHarbour",
		map = "Jade Harbour",
		city = "Hong Kong",
		country = "China",
		shape = "Box",
		ink = { 12, 108, 88 },
	},
}) :: { City }

function Passport.get(mapId: string): City?
	for _, city in Passport.CITIES do
		if city.id == mapId then
			return city
		end
	end
	return nil
end

-- How many different cities have a stamp.
function Passport.cities(stamps: { [string]: number }): number
	local count = 0
	for _, city in Passport.CITIES do
		if (stamps[city.id] or 0) > 0 then
			count += 1
		end
	end
	return count
end

-- Every stamp, repeats included.
function Passport.total(stamps: { [string]: number }): number
	local total = 0
	for _, city in Passport.CITIES do
		total += stamps[city.id] or 0
	end
	return total
end

return Passport
