--!strict
-- Submachine guns: the plan of each (see PlaceholderModels). Offsets are in studs from
-- where the gun is held: x right, y up, -z forward.

local GunParts = require(script.Parent.GunParts)
local ModelKit = require(script.Parent.ModelKit)

local part, withArms = ModelKit.part, ModelKit.withArms
local BLACK = ModelKit.BLACK
local GUNMETAL = ModelKit.GUNMETAL
local TAN = ModelKit.TAN
local OLIVE = ModelKit.OLIVE
local WOOD = ModelKit.WOOD

local SPECS: { [string]: GunParts.ModelSpec } = {
	-- A stubby tube SMG with a wire stock, a drilled jacket and open sights.
	Vexa9 = {
		hold = CFrame.new(0.46, -0.52, -1.15),
		adsHold = CFrame.new(0, -0.28, -0.95),
		muzzle = Vector3.new(0, 0.04, -1.0),
		look = {
			body = BLACK,
			furniture = BLACK,
			receiver = "Tube",
			handguard = "Shroud",
			stock = "Wire",
			muzzle = "Bare",
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.3, 0.9 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.08, 0.08, 0.6 }, { 0, 0.04, -0.7 }),
			part("Handguard", { 0.17, 0.17, 0.42 }, { 0, 0.02, -0.6 }),
			part("Magazine", { 0.1, 0.72, 0.16 }, { 0, -0.5, -0.16 }),
			part("Grip", { 0.14, 0.36, 0.19 }, { 0, -0.32, 0.27 }),
			part("Stock", { 0.12, 0.26, 0.6 }, { 0, 0, 0.8 }),
		}, 0.27, -0.58, -0.17),
	},
	-- A flat, square .45 SMG with a fat hood on the muzzle and a small reflex.
	Kestrel45 = {
		hold = CFrame.new(0.47, -0.53, -1.2),
		adsHold = CFrame.new(0, -0.3, -0.95),
		muzzle = Vector3.new(0, 0.02, -1.1),
		look = {
			body = OLIVE,
			furniture = BLACK,
			receiver = "Slab",
			stock = "Collapsible",
			optic = "Reflex",
			muzzle = "Hood",
		},
		parts = withArms({
			part("Receiver", { 0.24, 0.36, 1.25 }, { 0, 0, -0.1 }),
			part("Barrel", { 0.11, 0.11, 0.4 }, { 0, 0.02, -0.88 }),
			part("Magazine", { 0.15, 0.56, 0.2 }, { 0, -0.46, -0.24 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.31, 0.24 }),
			part("Stock", { 0.15, 0.26, 0.5 }, { 0, 0.02, 0.74 }),
		}, 0.24, -0.6, -0.24),
	},
	-- One smooth shell with a see-through magazine lying along the top.
	WispPDW = {
		hold = CFrame.new(0.47, -0.53, -1.15),
		adsHold = CFrame.new(0, -0.39, -0.9),
		muzzle = Vector3.new(0, 0.05, -1.0),
		look = {
			body = OLIVE,
			furniture = BLACK,
			receiver = "Pdw",
			stock = "Stub",
			optic = "Reflex",
			muzzle = "Birdcage",
		},
		parts = withArms({
			part("Receiver", { 0.24, 0.32, 0.95 }, { 0, 0, 0 }),
			part("Barrel", { 0.08, 0.08, 0.5 }, { 0, 0.05, -0.75 }),
			part("TopMagazine", { 0.17, 0.09, 1.05 }, { 0, 0.2, 0.25 }),
			part("Grip", { 0.15, 0.34, 0.2 }, { 0, -0.27, 0.12 }),
			part("Stock", { 0.2, 0.42, 0.1 }, { 0, -0.08, 0.92 }),
		}, 0.12, -0.42, -0.3),
	},
	-- Barely bigger than a pistol: a steel box with its magazine in the grip.
	Cicada10 = {
		hold = CFrame.new(0.45, -0.5, -1.1),
		adsHold = CFrame.new(0, -0.27, -0.98),
		muzzle = Vector3.new(0, 0.02, -0.78),
		look = {
			body = GUNMETAL,
			furniture = BLACK,
			receiver = "Slab",
			stock = "Wire",
			muzzle = "Bare",
			extras = { FrontStrap = true },
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.28, 0.82 }, { 0, 0, -0.05 }),
			part("Barrel", { 0.09, 0.09, 0.36 }, { 0, 0.02, -0.6 }),
			part("Magazine", { 0.11, 0.66, 0.16 }, { 0, -0.52, 0.04 }),
			part("Grip", { 0.16, 0.34, 0.24 }, { 0, -0.29, 0.06 }),
			part("Stock", { 0.12, 0.24, 0.5 }, { 0, 0, 0.58 }),
		}, 0.06, -0.42, -0.2),
	},
	-- Sixty-four rounds in a ribbed tube lying under the barrel.
	Barrow9 = {
		hold = CFrame.new(0.48, -0.54, -1.2),
		adsHold = CFrame.new(0, -0.32, -0.97),
		muzzle = Vector3.new(0, 0.05, -1.15),
		look = {
			body = BLACK,
			furniture = OLIVE,
			receiver = "Stamped",
			stock = "Skeleton",
			optic = "RedDot",
			muzzle = "Birdcage",
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.3, 0.95 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.09, 0.09, 0.85 }, { 0, 0.05, -0.725 }),
			part("HelicalMagazine", { 0.18, 0.18, 0.82 }, { 0, -0.13, -0.68 }),
			part("Grip", { 0.15, 0.36, 0.19 }, { 0, -0.3, 0.36 }),
			part("Stock", { 0.15, 0.28, 0.58 }, { 0, -0.02, 0.86 }),
		}, 0.36, -0.7, -0.26),
	},
	-- An old workshop gun: walnut stock, drilled jacket, magazine out of the side.
	Tansy40 = {
		hold = CFrame.new(0.5, -0.54, -1.2),
		adsHold = CFrame.new(0, -0.29, -0.98),
		muzzle = Vector3.new(0, 0.04, -1.25),
		look = {
			body = GUNMETAL,
			furniture = WOOD,
			receiver = "Tube",
			handguard = "Shroud",
			stock = "Wood",
			muzzle = "Bare",
			wood = true,
			extras = { SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.3, 0.95 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.08, 0.08, 0.82 }, { 0, 0.04, -0.84 }),
			part("Handguard", { 0.19, 0.19, 0.6 }, { 0, 0.02, -0.72 }),
			part("SideMagazine", { 0.62, 0.11, 0.18 }, { -0.4, 0.03, -0.2 }),
			part("Grip", { 0.14, 0.34, 0.19 }, { 0, -0.28, 0.3 }),
			part("Stock", { 0.16, 0.29, 0.76 }, { 0, -0.07, 0.82 }),
		}, 0.3, -0.7, -0.16),
	},
	-- A gangster-film silhouette: fifty rounds in a drum and two wooden grips.
	Drumlin45 = {
		hold = CFrame.new(0.5, -0.56, -1.25),
		adsHold = CFrame.new(0, -0.31, -0.98),
		muzzle = Vector3.new(0, 0.05, -1.45),
		look = {
			body = BLACK,
			furniture = WOOD,
			receiver = "Slab",
			stock = "Wood",
			muzzle = "Cone",
			wood = true,
			extras = { HeavyBarrel = true, VerticalForegrip = true },
		},
		parts = withArms({
			part("Receiver", { 0.21, 0.32, 1.1 }, { 0, 0, 0 }),
			part("Barrel", { 0.1, 0.1, 1.0 }, { 0, 0.05, -0.95 }),
			part("DrumMagazine", { 0.2, 0.5, 0.5 }, { 0, -0.36, -0.2 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.3, 0.32 }),
			part("Stock", { 0.17, 0.32, 0.8 }, { 0, -0.09, 0.92 }),
		}, 0.32, -0.62, -0.26),
	},
	-- The smallest bullpup: sand furniture on a black shell.
	Asp57 = {
		hold = CFrame.new(0.47, -0.54, -1.15),
		adsHold = CFrame.new(0, -0.34, -0.92),
		muzzle = Vector3.new(0, 0.06, -0.98),
		look = { body = BLACK, furniture = TAN, receiver = "Bullpup", optic = "RedDot", muzzle = "Cone" },
		parts = withArms({
			part("Body", { 0.21, 0.32, 1.25 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.08, 0.08, 0.55 }, { 0, 0.06, -0.705 }),
			part("CurvedMagazine", { 0.12, 0.46, 0.2 }, { 0, -0.36, 0.42 }),
			part("Grip", { 0.15, 0.34, 0.19 }, { 0, -0.27, -0.04 }),
		}, -0.04, -0.42, -0.15),
	},
}

return SPECS
