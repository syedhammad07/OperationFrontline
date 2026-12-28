--!strict
-- The shape of every hat, helmet and mask, as plain parts round a head. Every
-- soldier's head is the same 1.2 studs across, whichever face it has (measured
-- in Studio), so one set of sizes fits all. Offsets are from the middle of the
-- head, x right, y up, -z out of the face. SoldierGear welds them on.

local Headgear = {}

-- "Dome" is an ellipsoid; "Round" a disc lying flat; "Cup" a disc on its side.
export type Piece = {
	shape: "Box" | "Dome" | "Round" | "Cup",
	color: "main" | "trim" | "dark",
	size: { number }, -- x, y, z
	at: { number },
	tilt: { number }?, -- degrees about x, y, z
}

export type Style = {
	hidesHair: boolean, -- hair would show through it
	hidesBeard: boolean,
	knit: boolean, -- drawn in woven cloth; the rest are smooth
	pieces: { Piece },
}

local function box(color: any, size: { number }, at: { number }, tilt: { number }?): Piece
	return { shape = "Box", color = color, size = size, at = at, tilt = tilt }
end
local function dome(color: any, size: { number }, at: { number }, tilt: { number }?): Piece
	return { shape = "Dome", color = color, size = size, at = at, tilt = tilt }
end
local function round(color: any, across: number, tall: number, at: { number }): Piece
	return { shape = "Round", color = color, size = { across, tall, across }, at = at }
end
local function cup(color: any, across: number, wide: number, at: { number }): Piece
	return { shape = "Cup", color = color, size = { wide, across, across }, at = at }
end

local function join(...: { Piece }): { Piece }
	local all = {}
	for _, list in { ... } do
		for _, piece in list do
			table.insert(all, piece)
		end
	end
	return all
end

local HELMET: { Piece } = {
	dome("main", { 1.42, 0.86, 1.5 }, { 0, 0.42, 0.02 }),
	box("main", { 0.12, 0.44, 0.6 }, { -0.64, 0.16, 0.1 }),
	box("main", { 0.12, 0.44, 0.6 }, { 0.64, 0.16, 0.1 }),
	box("main", { 1.02, 0.44, 0.14 }, { 0, 0.16, 0.63 }),
	box("trim", { 0.06, 0.1, 0.5 }, { -0.73, 0.34, 0.06 }),
	box("trim", { 0.06, 0.1, 0.5 }, { 0.73, 0.34, 0.06 }),
}
local MASK: { Piece } = {
	round("main", 1.27, 0.44, { 0, 0.4, 0 }),
	dome("main", { 1.27, 0.5, 1.27 }, { 0, 0.58, 0 }),
	round("main", 1.27, 0.6, { 0, -0.32, 0 }),
	box("main", { 0.96, 0.24, 0.5 }, { 0, 0.08, 0.36 }),
	box("trim", { 0.3, 0.05, 0.04 }, { 0, -0.3, -0.63 }),
}

local STYLES: { [string]: Style } = {
	Cap = {
		hidesHair = true,
		hidesBeard = false,
		knit = false,
		pieces = {
			round("main", 1.28, 0.26, { 0, 0.42, 0 }),
			dome("main", { 1.28, 0.62, 1.28 }, { 0, 0.52, 0 }),
			box("trim", { 0.86, 0.06, 0.46 }, { 0, 0.33, -0.8 }, { 8, 0, 0 }),
			round("trim", 0.12, 0.05, { 0, 0.84, 0 }),
		},
	},
	Beanie = {
		hidesHair = true,
		hidesBeard = false,
		knit = true,
		pieces = {
			dome("main", { 1.32, 0.98, 1.32 }, { 0, 0.42, 0 }),
			round("trim", 1.32, 0.22, { 0, 0.36, 0 }),
		},
	},
	Boonie = {
		hidesHair = true,
		hidesBeard = false,
		knit = false,
		pieces = {
			round("main", 1.26, 0.4, { 0, 0.52, 0 }),
			dome("main", { 1.26, 0.24, 1.26 }, { 0, 0.72, 0 }),
			round("main", 2, 0.05, { 0, 0.33, 0 }),
			round("trim", 1.29, 0.1, { 0, 0.42, 0 }),
		},
	},
	Beret = {
		hidesHair = true,
		hidesBeard = false,
		knit = false,
		pieces = {
			round("dark", 1.27, 0.12, { 0, 0.38, 0 }),
			dome("main", { 1.56, 0.44, 1.46 }, { 0.12, 0.54, 0.02 }, { 0, 0, -10 }),
			box("trim", { 0.16, 0.18, 0.04 }, { -0.28, 0.52, -0.66 }, { -14, 22, 0 }),
		},
	},
	Helmet = { hidesHair = true, hidesBeard = false, knit = false, pieces = HELMET },
	Goggles = {
		hidesHair = true,
		hidesBeard = false,
		knit = false,
		pieces = join(HELMET, {
			box("dark", { 0.92, 0.3, 0.14 }, { 0, 0.5, -0.7 }, { 18, 0, 0 }),
			box("trim", { 0.8, 0.2, 0.06 }, { 0, 0.49, -0.78 }, { 18, 0, 0 }),
			cup("dark", 0.36, 0.14, { -0.68, -0.02, 0.04 }),
			cup("dark", 0.36, 0.14, { 0.68, -0.02, 0.04 }),
		}),
	},
	Headset = {
		hidesHair = false,
		hidesBeard = false,
		knit = false,
		pieces = {
			box("main", { 1.36, 0.08, 0.16 }, { 0, 0.68, 0 }),
			box("main", { 0.07, 0.62, 0.14 }, { -0.66, 0.38, 0 }),
			box("main", { 0.07, 0.62, 0.14 }, { 0.66, 0.38, 0 }),
			cup("trim", 0.4, 0.16, { -0.68, 0, 0 }),
			cup("trim", 0.4, 0.16, { 0.68, 0, 0 }),
			box("dark", { 0.04, 0.04, 0.5 }, { -0.62, -0.24, -0.42 }, { 0, -16, 0 }),
			box("dark", { 0.12, 0.08, 0.06 }, { -0.42, -0.24, -0.68 }),
		},
	},
	Balaclava = { hidesHair = true, hidesBeard = true, knit = true, pieces = MASK },
	Skull = {
		hidesHair = true,
		hidesBeard = true,
		knit = true,
		pieces = join(MASK, {
			box("trim", { 0.62, 0.3, 0.05 }, { 0, -0.28, -0.63 }),
			box("dark", { 0.6, 0.03, 0.07 }, { 0, -0.28, -0.63 }),
			box("dark", { 0.03, 0.24, 0.07 }, { -0.2, -0.28, -0.63 }),
			box("dark", { 0.03, 0.24, 0.07 }, { -0.07, -0.28, -0.63 }),
			box("dark", { 0.03, 0.24, 0.07 }, { 0.07, -0.28, -0.63 }),
			box("dark", { 0.03, 0.24, 0.07 }, { 0.2, -0.28, -0.63 }),
		}),
	},
	Hood = {
		hidesHair = true,
		hidesBeard = true,
		knit = false,
		pieces = {
			dome("main", { 1.56, 1.62, 1.42 }, { 0, 0.06, 0.18 }),
			dome("main", { 1.36, 0.34, 1.4 }, { 0, 0.62, -0.06 }, { -10, 0, 0 }),
			round("trim", 1.26, 0.56, { 0, -0.34, 0 }),
			round("main", 1.5, 0.22, { 0, -0.62, 0.06 }),
		},
	},
}

Headgear.STYLES = {} :: { string }
for name in STYLES do
	table.insert(Headgear.STYLES, name)
end
table.sort(Headgear.STYLES)

function Headgear.get(style: string): Style?
	return STYLES[style]
end

return Headgear
