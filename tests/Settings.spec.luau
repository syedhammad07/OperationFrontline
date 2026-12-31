--!strict
-- Player settings (docs/M6_DESIGN.md, Settings): every field cleans to a valid
-- value, steps stay in range, mute silences everything, and a hostile request
-- can't add fields or break the record.

local Music = require("../src/shared/Audio/Music")
local Settings = require("../src/shared/Settings/Settings")
local T = require("./lib/TestKit")

T.describe("Settings", function()
	T.it("lists every field exactly once on the screen and on one page", function()
		local seen: { [string]: number } = {}
		for _, key in Settings.ORDER do
			T.equal(Settings.SPEC[key] ~= nil, true)
			T.equal(Settings.LABELS[key] ~= nil, true)
			seen[key] = 0
		end
		for _, page in Settings.PAGE_ORDER do
			for _, key in Settings.PAGES[page] do
				seen[key] += 1
			end
		end
		for key in Settings.SPEC do
			T.equal(seen[key], 1)
		end
	end)

	T.it("defaults to sound on, the first theme and the default track", function()
		local defaults = Settings.default()
		T.equal(defaults.muted, false)
		T.equal(defaults.theme, "Amber")
		T.equal(defaults.track, Music.DEFAULT)
		T.equal(Settings.loudness(defaults, "weapons") > 0, true)
	end)

	T.it("starts in first person with the death replay on, and offers third person", function()
		local defaults = Settings.default()
		T.equal(defaults.view, "First")
		T.equal(defaults.killcam, true)
		local third = Settings.step(defaults, "view", 1)
		T.equal(third.view, "Third")
		T.equal(Settings.display(third, "view"), "Third person")
		T.equal(Settings.clean({ view = "Overhead" }).view, "First")
	end)

	T.it("throws picked-up items unless told not to", function()
		local defaults = Settings.default()
		T.equal(defaults.throwItems, true)
		T.equal(Settings.display(defaults, "throwItems"), "On")
		T.equal(Settings.step(defaults, "throwItems", 1).throwItems, false)
		T.equal(Settings.clean({ throwItems = "yes" }).throwItems, true)
	end)

	T.it("draws a moving, dark-edged crosshair that turns red on enemies unless told not to", function()
		local defaults = Settings.default()
		for _, key in { "crosshairOutline", "crosshairMotion", "crosshairEnemy" } do
			T.equal((defaults :: any)[key], true)
			T.equal((Settings.step(defaults, key, 1) :: any)[key], false)
			T.equal((Settings.clean({ [key] = "no" }) :: any)[key], true)
		end
		local shaped = Settings.with(defaults, "crosshairStyle", "T")
		T.equal(shaped.crosshairStyle, "T")
		T.equal(Settings.display(shaped, "crosshairStyle"), "T shape")
	end)

	T.it("replaces bad fields with defaults and drops unknown keys", function()
		local cleaned = Settings.clean({
			master = "loud",
			music = 0 / 0,
			muted = 1,
			theme = "Neon",
			crosshairSize = 9000,
			evil = function() end,
		}) :: any
		T.equal(cleaned.master, Settings.default().master)
		T.equal(cleaned.music, Settings.default().music)
		T.equal(cleaned.muted, false)
		T.equal(cleaned.theme, "Amber")
		T.equal(cleaned.crosshairSize, 24)
		T.equal(cleaned.evil, nil)
	end)

	T.it("snaps volumes to 5% steps", function()
		T.equal(Settings.with(Settings.default(), "music", 0.333).music, 0.35)
		T.equal(Settings.display(Settings.with(Settings.default(), "music", 0.35), "music"), "35%")
	end)

	T.it("steps numbers within range, flips switches and cycles choices both ways", function()
		local s = Settings.with(Settings.default(), "master", 1)
		T.equal(Settings.step(s, "master", 1).master, 1)
		T.equal(Settings.step(s, "master", -1).master, 0.95)
		T.equal(Settings.step(s, "muted", 1).muted, true)
		local last = Settings.THEME_ORDER[#Settings.THEME_ORDER]
		T.equal(Settings.step(Settings.default(), "theme", -1).theme, last)
		T.equal(Settings.step(Settings.with(s, "theme", last), "theme", 1).theme, Settings.THEME_ORDER[1])
	end)

	T.it("silences every category when muted, and scales by master otherwise", function()
		local s = Settings.with(Settings.with(Settings.default(), "master", 0.5), "weapons", 0.5)
		T.equal(Settings.loudness(s, "weapons"), 0.25)
		local muted = Settings.with(s, "muted", true)
		for _, category in { "weapons", "effects", "music", "interface" } do
			T.equal(Settings.loudness(muted, category :: any), 0)
		end
	end)

	T.it("refuses requests that are not tables or are too big to look at", function()
		T.equal(Settings.isPlausible("hi"), false)
		T.equal(Settings.isPlausible({ 1, 2, 3 }), false)
		local big = {}
		for index = 1, #Settings.ORDER + 1 do
			big[`k{index}`] = true
		end
		T.equal(Settings.isPlausible(big), false)
		T.equal(Settings.isPlausible({ master = 0.5 }), true)
	end)

	T.it("has a colour for every theme and crosshair choice", function()
		for _, id in Settings.THEME_ORDER do
			T.equal(#Settings.THEMES[id].accent, 3)
		end
		for _, id in Settings.CROSSHAIR_COLOR_ORDER do
			T.equal(#Settings.CROSSHAIR_COLORS[id], 3)
		end
	end)

	T.it("plays tracks in order and wraps round", function()
		local last = Music.TRACKS[#Music.TRACKS]
		T.equal(Music.after(last.id).id, Music.TRACKS[1].id)
		T.equal(Music.after(Music.TRACKS[1].id).id, Music.TRACKS[2].id)
	end)
end)

return T.finish()
