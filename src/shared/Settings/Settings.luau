--!strict
-- A player's settings (docs/M6_DESIGN.md, Settings): sound, display and the
-- home screen. One flat record, described by SPEC: every field has a kind, its
-- allowed values and a default. `clean` turns anything (a stored copy, a
-- client request) into a valid record, replacing each bad field with its
-- default: settings are preferences, not progress, so a bad one is never a
-- reason to refuse a profile. Pure; saved in the profile, applied on the client.

local Music = require("../Audio/Music")
local SoundBank = require("../Audio/SoundBank")

local Settings = {}

export type Settings = {
	read master: number,
	read weapons: number,
	read effects: number,
	read music: number,
	read interface: number,
	read muted: boolean,
	read gunPack: string,
	read hitSound: string,
	read killSound: string,
	read menuMusic: boolean,
	read matchMusic: boolean,
	read track: string,
	read theme: string,
	read crosshairStyle: string,
	read crosshairColor: string,
	read crosshairSize: number,
	read crosshairGap: number,
	read crosshairThickness: number,
	read crosshairOpacity: number,
	read crosshairOutline: boolean,
	read crosshairMotion: boolean,
	read crosshairEnemy: boolean,
	read outlines: boolean,
	read largeText: boolean,
	read homeShot: string,
	read view: string,
	read killcam: boolean,
	read throwItems: boolean,
}

export type Category = "weapons" | "effects" | "music" | "interface"
export type RGB = { number }

local function trackIds(): { string }
	local ids = {}
	for _, entry in Music.TRACKS do
		table.insert(ids, entry.id)
	end
	return ids
end

-- Colour themes: the accent of every screen, and a darker shade for panels.
Settings.THEMES = table.freeze({
	Amber = table.freeze({ accent = { 255, 200, 60 }, panel = { 16, 18, 20 } }),
	Arctic = table.freeze({ accent = { 110, 210, 255 }, panel = { 12, 18, 24 } }),
	Toxic = table.freeze({ accent = { 150, 240, 80 }, panel = { 14, 20, 14 } }),
	Crimson = table.freeze({ accent = { 255, 90, 90 }, panel = { 22, 14, 16 } }),
	Violet = table.freeze({ accent = { 190, 130, 255 }, panel = { 18, 14, 24 } }),
	Mono = table.freeze({ accent = { 235, 235, 235 }, panel = { 18, 18, 18 } }),
} :: { [string]: { accent: RGB, panel: RGB } })
Settings.THEME_ORDER = table.freeze({ "Amber", "Arctic", "Toxic", "Crimson", "Violet", "Mono" })

Settings.CROSSHAIR_COLORS = table.freeze({
	White = { 255, 255, 255 },
	Green = { 80, 255, 120 },
	Cyan = { 80, 230, 255 },
	Yellow = { 255, 230, 60 },
	Magenta = { 255, 80, 220 },
	Red = { 255, 70, 70 },
	Orange = { 255, 150, 40 },
	Black = { 20, 20, 20 },
} :: { [string]: RGB })
Settings.CROSSHAIR_COLOR_ORDER =
	table.freeze({ "White", "Green", "Cyan", "Yellow", "Magenta", "Red", "Orange", "Black" })
Settings.CROSSHAIR_STYLES = table.freeze({ "Cross", "CrossDot", "T", "Dot", "Circle" })
Settings.VIEWS = table.freeze({ "First", "Third" })
Settings.HOME_SHOTS = table.freeze({ "Tour", "Shot1", "Shot2", "Shot3" })

local function volume(default: number): any
	return { kind = "number", default = default, min = 0, max = 1, step = 0.05 }
end

-- Field order is the order the Settings screen shows them in.
Settings.ORDER = table.freeze({
	"master",
	"muted",
	"weapons",
	"effects",
	"interface",
	"music",
	"menuMusic",
	"matchMusic",
	"track",
	"gunPack",
	"hitSound",
	"killSound",
	"view",
	"killcam",
	"throwItems",
	"theme",
	"largeText",
	"outlines",
	"crosshairStyle",
	"crosshairColor",
	"crosshairSize",
	"crosshairGap",
	"crosshairThickness",
	"crosshairOpacity",
	"crosshairOutline",
	"crosshairMotion",
	"crosshairEnemy",
	"homeShot",
})

-- Which screen page each field is on.
Settings.PAGES = table.freeze({
	Sound = table.freeze({
		"master",
		"muted",
		"weapons",
		"effects",
		"interface",
		"music",
		"menuMusic",
		"matchMusic",
		"track",
		"gunPack",
		"hitSound",
		"killSound",
	}),
	Display = table.freeze({ "view", "killcam", "throwItems", "theme", "largeText", "outlines", "homeShot" }),
	Crosshair = table.freeze({
		"crosshairStyle",
		"crosshairColor",
		"crosshairSize",
		"crosshairGap",
		"crosshairThickness",
		"crosshairOpacity",
		"crosshairOutline",
		"crosshairMotion",
		"crosshairEnemy",
	}),
})
Settings.PAGE_ORDER = table.freeze({ "Sound", "Display", "Crosshair" })

Settings.SPEC = table.freeze({
	master = volume(0.8),
	weapons = volume(1),
	effects = volume(1),
	music = volume(0.5),
	interface = volume(1),
	muted = { kind = "boolean", default = false },
	gunPack = { kind = "choice", default = "Classic", choices = SoundBank.GUN_PACK_ORDER },
	hitSound = { kind = "choice", default = "Click", choices = SoundBank.HIT_SOUND_ORDER },
	killSound = { kind = "choice", default = "Chime", choices = SoundBank.KILL_SOUND_ORDER },
	menuMusic = { kind = "boolean", default = true },
	matchMusic = { kind = "boolean", default = false },
	track = { kind = "choice", default = Music.DEFAULT, choices = trackIds() },
	theme = { kind = "choice", default = "Amber", choices = Settings.THEME_ORDER },
	crosshairStyle = { kind = "choice", default = "Cross", choices = Settings.CROSSHAIR_STYLES },
	crosshairColor = { kind = "choice", default = "White", choices = Settings.CROSSHAIR_COLOR_ORDER },
	crosshairSize = { kind = "number", default = 10, min = 4, max = 24, step = 1 },
	crosshairGap = { kind = "number", default = 4, min = 0, max = 16, step = 1 },
	crosshairThickness = { kind = "number", default = 2, min = 1, max = 4, step = 1 },
	crosshairOpacity = { kind = "number", default = 0.9, min = 0.2, max = 1, step = 0.05 },
	crosshairOutline = { kind = "boolean", default = true },
	crosshairMotion = { kind = "boolean", default = true },
	crosshairEnemy = { kind = "boolean", default = true },
	outlines = { kind = "boolean", default = true },
	largeText = { kind = "boolean", default = false },
	view = { kind = "choice", default = "First", choices = Settings.VIEWS },
	killcam = { kind = "boolean", default = true },
	throwItems = { kind = "boolean", default = true },
	homeShot = { kind = "choice", default = "Tour", choices = Settings.HOME_SHOTS },
} :: { [string]: any })

-- Display names for the Settings screen.
Settings.LABELS = table.freeze({
	master = "Master volume",
	muted = "Mute all",
	weapons = "Weapons",
	effects = "Effects",
	interface = "Interface",
	music = "Music",
	menuMusic = "Menu music",
	matchMusic = "Match music",
	track = "Track",
	gunPack = "Gun sounds",
	hitSound = "Hit sound",
	killSound = "Kill sound",
	theme = "Colour theme",
	largeText = "Large HUD text",
	outlines = "Enemy outlines",
	crosshairStyle = "Crosshair",
	crosshairColor = "Crosshair colour",
	crosshairSize = "Crosshair size",
	crosshairGap = "Crosshair gap",
	crosshairThickness = "Crosshair thickness",
	crosshairOpacity = "Crosshair opacity",
	crosshairOutline = "Dark edge",
	crosshairMotion = "Opens as you move and fire",
	crosshairEnemy = "Red on enemies",
	homeShot = "Home background",
	view = "View",
	killcam = "Death replay",
	throwItems = "Throw picked-up items",
} :: { [string]: string })

local function snap(field: any, value: number): number
	local steps = math.floor((value - field.min) / field.step + 0.5)
	-- Round off the float noise from the step, so 0.05 steps store cleanly.
	local snapped = field.min + steps * field.step
	return math.clamp(math.floor(snapped * 1000 + 0.5) / 1000, field.min, field.max)
end

local function cleanField(field: any, value: unknown): any
	if field.kind == "number" then
		if typeof(value) == "number" and value == value and value > -math.huge and value < math.huge then
			return snap(field, value)
		end
	elseif field.kind == "boolean" then
		if typeof(value) == "boolean" then
			return value
		end
	elseif typeof(value) == "string" and table.find(field.choices, value) then
		return value
	end
	return field.default
end

-- A valid, frozen record from anything: unknown keys are dropped and every bad
-- or missing field takes its default.
function Settings.clean(raw: unknown): Settings
	local data: { [string]: any } = if typeof(raw) == "table" then raw :: any else {}
	local out: { [string]: any } = {}
	for key, field in Settings.SPEC do
		out[key] = cleanField(field, data[key])
	end
	return table.freeze(out) :: any
end

function Settings.default(): Settings
	return Settings.clean(nil)
end

-- A copy with one field changed (cleaned like everything else).
function Settings.with(settings: Settings, key: string, value: any): Settings
	if Settings.SPEC[key] == nil then
		return settings
	end
	local copy = table.clone(settings) :: any
	copy[key] = value
	return Settings.clean(copy)
end

-- One step of a field in `direction` (+1 or -1): numbers move a step,
-- switches flip, choices cycle round. What the Settings screen's arrows do.
function Settings.step(settings: Settings, key: string, direction: number): Settings
	local field = Settings.SPEC[key]
	if field == nil then
		return settings
	end
	local current = (settings :: any)[key]
	if field.kind == "number" then
		return Settings.with(settings, key, current + field.step * direction)
	elseif field.kind == "boolean" then
		return Settings.with(settings, key, not current)
	end
	local index = table.find(field.choices, current) or 1
	local nextIndex = (index - 1 + direction) % #field.choices + 1
	return Settings.with(settings, key, field.choices[nextIndex])
end

-- How loud a sound of `category` plays, 0..1: master × category, 0 when muted.
function Settings.loudness(settings: Settings, category: Category): number
	if settings.muted then
		return 0
	end
	return settings.master * (settings :: any)[category]
end

-- The value as the Settings screen shows it.
function Settings.display(settings: Settings, key: string): string
	local field = Settings.SPEC[key]
	local value = (settings :: any)[key]
	if field == nil then
		return ""
	elseif field.kind == "boolean" then
		return if value then "On" else "Off"
	elseif field.kind == "number" then
		if field.max == 1 then
			return `{math.floor(value * 100 + 0.5)}%`
		end
		return tostring(value)
	elseif key == "track" then
		local entry = Music.get(value)
		return if entry then entry.name else value
	elseif key == "view" then
		return if value == "Third" then "Third person" else "First person"
	elseif key == "homeShot" then
		return if value == "Tour" then "Tour (cycles)" else `View {string.sub(value, 5)}`
	elseif key == "crosshairStyle" and value == "CrossDot" then
		return "Cross + dot"
	elseif key == "crosshairStyle" and value == "T" then
		return "T shape"
	end
	return value
end

-- Whether a client request is small enough to look at: a table with at most
-- the known number of keys. `clean` does the rest.
function Settings.isPlausible(raw: unknown): boolean
	if typeof(raw) ~= "table" then
		return false
	end
	local count = 0
	for key in raw :: { [any]: any } do
		count += 1
		if typeof(key) ~= "string" or #key > 32 or count > #Settings.ORDER then
			return false
		end
	end
	return true
end

return Settings
