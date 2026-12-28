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
	-- M9 additions, five to a class
	require("./Data/PennantA2"),
	require("./Data/FalchionF7"),
	require("./Data/Harrier300"),
	require("./Data/Moray74"),
	require("./Data/Atlas68"),
	require("./Data/Sabre3"),
	require("./Data/Duet2"),
	require("./Data/Volley5"),
	require("./Data/Cadence4"),
	require("./Data/RapierBR"),
	require("./Data/Cicada10"),
	require("./Data/Barrow9"),
	require("./Data/Tansy40"),
	require("./Data/Drumlin45"),
	require("./Data/Asp57"),
	require("./Data/Heron308"),
	require("./Data/Whisper300"),
	require("./Data/Talon7"),
	require("./Data/Halyard416"),
	require("./Data/Scythe50"),
	require("./Data/Pilgrim30"),
	require("./Data/CondorSR"),
	require("./Data/VesperBP"),
	require("./Data/Ranger65"),
	require("./Data/Scout7"),
	require("./Data/Mauler8"),
	require("./Data/Cyclone12"),
	require("./Data/Sawtooth20"),
	require("./Data/Tandem12"),
	require("./Data/Coachman12"),
	require("./Data/Rampart556"),
	require("./Data/Goliath762"),
	require("./Data/Torrent6"),
	require("./Data/Paxton08"),
	require("./Data/Bulwark8"),
	require("./Data/Pike45"),
	require("./Data/Gavel357"),
	require("./Data/Colossus50"),
	require("./Data/Quill7"),
	require("./Data/Trident9"),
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
