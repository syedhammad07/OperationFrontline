--!strict
-- Level skips sold for Robux. A skip pays what those levels pay, with one
-- difference: a level's supply crate becomes a fixed number of Merits, because
-- a crate bought with Robux would be a paid random item.
--
-- productId is the developer product's id on the published experience. While it
-- is nil the skip is hidden and the server grants nothing for it. Prices are
-- set on Roblox, not here, and a product that is off sale is hidden too.

local Rewards = require("./Rewards")
local Unlocks = require("./Unlocks")
local Xp = require("./Xp")

export type Skip = {
	read id: string,
	read displayName: string,
	read levels: number,
	read productId: number?,
}
export type Preview = {
	toLevel: number,
	merits: number,
	items: { string }, -- cosmetic ownership keys
	guns: { string },
}

local SKIPS: { Skip } = {
	{ id = "One", displayName = "1 level", levels = 1, productId = nil },
	{ id = "Five", displayName = "5 levels", levels = 5, productId = nil },
	{ id = "Ten", displayName = "10 levels", levels = 10, productId = nil },
}

local LevelSkips = {}

-- For each paid level past the top level (the shop never offers one, but a
-- purchase can land after the player got there by playing).
LevelSkips.CAPPED_MERITS = 1000

function LevelSkips.all(): { Skip }
	return table.clone(SKIPS)
end

-- Skips that can be bought (their developer product exists).
function LevelSkips.available(): { Skip }
	local out = {}
	for _, skip in SKIPS do
		if skip.productId then
			table.insert(out, skip)
		end
	end
	return out
end

function LevelSkips.forProduct(productId: number): Skip?
	for _, skip in SKIPS do
		if skip.productId == productId then
			return skip
		end
	end
	return nil
end

-- What skipping `levels` from `level` gives; nil if it would pass the top.
function LevelSkips.preview(level: number, levels: number): Preview?
	local toLevel = level + levels
	if toLevel > Xp.MAX_LEVEL then
		return nil
	end
	local earned = Rewards.forLevels(level, toLevel)
	local guns = {}
	for gained = level + 1, toLevel do
		for _, id in Unlocks.gunsAt(gained) do
			table.insert(guns, id)
		end
	end
	return {
		toLevel = toLevel,
		merits = earned.merits + earned.crates * Rewards.CRATE_SWAP_MERITS,
		items = earned.items,
		guns = guns,
	}
end

return LevelSkips
