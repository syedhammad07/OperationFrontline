--!strict
-- The player's level as a bar: the level, XP into it, and the gun waiting at
-- the next one. The results screen fills it with what the match earned, one
-- level at a time; the lobby shows it standing still.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Unlocks = require(ReplicatedStorage.Shared.Progression.Unlocks)
local Xp = require(ReplicatedStorage.Shared.Progression.Xp)

local UiKit = require(script.Parent.UiKit)

local LevelBar = {}

export type Bar = {
	frame: Frame,
	level: TextLabel,
	amount: TextLabel,
	fill: Frame,
	next: TextLabel,
	run: number, -- counts fills, so a new one stops the old
}

LevelBar.HEIGHT = 62
local FILL_SECONDS = 2.2

function LevelBar.new(parent: Instance, width: number, position: UDim2): Bar
	local frame =
		UiKit.panel(parent, "Level", UDim2.fromOffset(width, LevelBar.HEIGHT), position, Vector2.zero)
	local level = UiKit.text(
		frame,
		"Number",
		UDim2.new(0.5, -12, 0, 20),
		UDim2.fromOffset(12, 6),
		16,
		Enum.TextXAlignment.Left
	)
	level.Font = UiKit.FONT_BOLD
	UiKit.accented(level, "TextColor3")
	local amount = UiKit.text(
		frame,
		"Amount",
		UDim2.new(0.5, -12, 0, 20),
		UDim2.new(0.5, 0, 0, 6),
		14,
		Enum.TextXAlignment.Right
	)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Color3.fromRGB(58, 62, 68)
	track.Position = UDim2.fromOffset(12, 29)
	track.Size = UDim2.new(1, -24, 0, 7)
	track.Parent = frame
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	UiKit.accented(fill, "BackgroundColor3")
	local next = UiKit.text(
		frame,
		"Next",
		UDim2.new(1, -24, 0, 18),
		UDim2.fromOffset(12, 40),
		13,
		Enum.TextXAlignment.Left
	)
	next.TextColor3 = UiKit.MUTED
	return { frame = frame, level = level, amount = amount, fill = fill, next = next, run = 0 }
end

function LevelBar.gunNames(level: number): string?
	local names = {}
	for _, id in Unlocks.gunsAt(level) do
		local config = Registry.get(id)
		if config then
			table.insert(names, config.displayName)
		end
	end
	return if #names > 0 then table.concat(names, ", ") else nil
end

local function nextReward(level: number): string
	for ahead = level + 1, Xp.MAX_LEVEL do
		local names = LevelBar.gunNames(ahead)
		if names then
			return `Next gun at level {ahead}: {UiKit.escape(names)}`
		end
	end
	return "Every gun unlocked. Levels still pay Merits and skins."
end

-- Shows `totalXp` at once; returns the level it amounts to.
function LevelBar.set(bar: Bar, totalXp: number): number
	local level, into, needed = Xp.levelFor(totalXp)
	bar.level.Text = `Level {level}`
	bar.amount.Text = if needed > 0
		then `{UiKit.thousands(into)} / {UiKit.thousands(needed)} XP`
		else "Top level"
	bar.fill.Size = UDim2.fromScale(if needed > 0 then into / needed else 1, 1)
	bar.next.Text = nextReward(level)
	return level
end

-- Fills from one total to another, calling `onLevel` as each level is passed.
function LevelBar.fill(bar: Bar, from: number, to: number, onLevel: (level: number) -> ())
	bar.run += 1
	local mine = bar.run
	local shown = LevelBar.set(bar, from)
	local started = os.clock()
	while bar.run == mine do
		local progress = math.clamp((os.clock() - started) / FILL_SECONDS, 0, 1)
		local eased = 1 - (1 - progress) ^ 2
		local level = LevelBar.set(bar, from + (to - from) * eased)
		while shown < level do
			shown += 1
			onLevel(shown)
		end
		if progress >= 1 then
			return
		end
		RunService.RenderStepped:Wait()
	end
end

return LevelBar
