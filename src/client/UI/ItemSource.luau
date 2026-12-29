--!strict
-- In a few words, how a player gets a cosmetic they do not own yet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local Rewards = require(ReplicatedStorage.Shared.Progression.Rewards)

local ItemSource = {}

function ItemSource.describe(item: Catalog.Item): string
	local key = Catalog.key(item.kind, item.id)
	for level, keys in Rewards.LEVEL_ITEMS do
		if table.find(keys, key) then
			return `Level {level}`
		end
	end
	for _, challenge in Rewards.CAREER do
		if challenge.item == item.id and (challenge.kind or "Outfit") == item.kind then
			return challenge.label
		end
	end
	if item.source == "Shop" and item.price then
		return `{item.price} Merits`
	end
	return if item.source == "Crate" then "Supply crates" else "Locked"
end

return ItemSource
