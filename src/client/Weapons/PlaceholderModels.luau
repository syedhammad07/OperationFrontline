--!strict
-- The plan of every gun: where its main parts go, how it is held, and the look
-- that makes it itself. GunDetail turns a plan into the finished model; nothing
-- here is a mesh or an uploaded asset. The plans are in the Models files, by
-- class. No plan copies a real gun.

local GunParts = require(script.Parent.GunParts)
local ModelsHeavy = require(script.Parent.ModelsHeavy)
local ModelsPistols = require(script.Parent.ModelsPistols)
local ModelsPrecision = require(script.Parent.ModelsPrecision)
local ModelsRifles = require(script.Parent.ModelsRifles)
local ModelsSmgs = require(script.Parent.ModelsSmgs)

local PlaceholderModels = {}

export type PartSpec = GunParts.PartSpec
export type ModelSpec = GunParts.ModelSpec

local specs: { [string]: ModelSpec } = {}
for _, group in { ModelsRifles, ModelsSmgs, ModelsPrecision, ModelsHeavy, ModelsPistols } do
	for id, spec in group do
		if specs[id] then
			error(`two plans for {id}`)
		end
		specs[id] = spec
	end
end

-- Ids with a model, for the test that every weapon in the registry has one.
function PlaceholderModels.ids(): { string }
	local ids = {}
	for id in specs do
		table.insert(ids, id)
	end
	return ids
end

function PlaceholderModels.get(id: string): ModelSpec
	local spec = specs[id]
	if not spec then
		error(`no placeholder model for weapon {id}`, 2)
	end
	return spec
end

-- "Pump", "Bolt" or "Lever" for guns worked by hand after each shot.
function PlaceholderModels.action(id: string): string?
	return GunParts.action(PlaceholderModels.get(id))
end

return PlaceholderModels
