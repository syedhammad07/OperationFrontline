--!strict
-- Every weapon in the game, validated once at load. A bad data file stops the
-- game loading with a clear message instead of failing mid-match.

local WeaponConfig = require("./WeaponConfig")

local Registry = {}

local ALL: { WeaponConfig.Config } = {
	require("./Data/WardenM5"),
	require("./Data/Vexa9"),
	require("./Data/HammerLMG"),
	require("./Data/Halberd338"),
	require("./Data/Breaker12"),
	require("./Data/P9Service"),
	require("./Data/KR7"),
	require("./Data/RidgebackBR"),
	require("./Data/Kestrel45"),
	require("./Data/Marshal14"),
	require("./Data/Raptor12"),
	require("./Data/Mag44"),
	-- M5 additions
	require("./Data/CorsairC8"),
	require("./Data/HornetMP"),
	require("./Data/WispPDW"),
	require("./Data/Twinbore10"),
	require("./Data/Drover44"),
	require("./Data/Tribune762"),
	require("./Data/KiteB9"),
	require("./Data/Bastion50"),
}

local byId: { [string]: WeaponConfig.Config } = {}

for _, config in ALL do
	local problems = WeaponConfig.validate(config)
	if #problems > 0 then
		error(`weapon {tostring(config.id)} is invalid:\n  ` .. table.concat(problems, "\n  "))
	end
	if byId[config.id] then
		error(`duplicate weapon id {config.id}`)
	end
	byId[config.id] = config
end

-- Freeze after indexing: Luau's type solver treats a frozen value as read-only,
-- which it then refuses to store in a mutable map.
-- Nested tables are frozen too, so no gameplay code can change a recoil
-- pattern or damage profile at run time.
local function freezeDeep(value: any)
	if type(value) == "table" and not table.isfrozen(value) then
		for _, child in value do
			freezeDeep(child)
		end
		table.freeze(value)
	end
end

for _, config in byId do
	freezeDeep(config)
end
table.freeze(byId)

function Registry.get(id: string): WeaponConfig.Config?
	return byId[id]
end

function Registry.all(): { WeaponConfig.Config }
	return table.clone(ALL)
end

return Registry
