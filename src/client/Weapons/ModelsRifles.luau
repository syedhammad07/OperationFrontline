--!strict
-- Assault and burst rifles: the plan of each (see PlaceholderModels). Offsets are in studs from
-- where the gun is held: x right, y up, -z forward.

local GunParts = require(script.Parent.GunParts)
local ModelKit = require(script.Parent.ModelKit)

local part, withArms = ModelKit.part, ModelKit.withArms
local BLACK = ModelKit.BLACK
local GUNMETAL = ModelKit.GUNMETAL
local SLATE = ModelKit.SLATE
local GREY = ModelKit.GREY
local TAN = ModelKit.TAN
local EARTH = ModelKit.EARTH
local OLIVE = ModelKit.OLIVE
local WOOD = ModelKit.WOOD

local SPECS: { [string]: GunParts.ModelSpec } = {
	-- The starter: a clean modern carbine with a round red dot.
	WardenM5 = {
		hold = CFrame.new(0.5, -0.56, -1.3),
		adsHold = CFrame.new(0, -0.33, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.6),
		look = {
			body = GUNMETAL,
			furniture = BLACK,
			receiver = "Modern",
			handguard = "Slim",
			stock = "Collapsible",
			optic = "RedDot",
			muzzle = "Birdcage",
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.32, 1.1 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.08, 0.08, 1.05 }, { 0, 0.05, -1.05 }),
			part("Handguard", { 0.19, 0.2, 0.86 }, { 0, 0.04, -0.86 }),
			part("Magazine", { 0.14, 0.5, 0.26 }, { 0, -0.38, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.3, 0.35 }),
			part("Stock", { 0.19, 0.3, 0.62 }, { 0, -0.02, 0.95 }),
		}, 0.35, -0.85, -0.13),
	},
	-- Old stamped steel and warm wood, with a tall front sight and a curved magazine.
	KR7 = {
		hold = CFrame.new(0.52, -0.58, -1.3),
		adsHold = CFrame.new(0, -0.3, -1.05),
		muzzle = Vector3.new(0, 0.04, -1.75),
		look = {
			body = BLACK,
			furniture = WOOD,
			receiver = "Stamped",
			handguard = "Wood",
			stock = "Wood",
			muzzle = "Slant",
			wood = true,
			extras = { GasTube = true, FrontTower = true, SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.32, 1.05 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.08, 0.08, 1.3 }, { 0, 0.04, -1.08 }),
			part("Handguard", { 0.21, 0.22, 0.55 }, { 0, 0.03, -0.7 }),
			part("CurvedMagazine", { 0.14, 0.68, 0.28 }, { 0, -0.44, -0.16 }),
			part("Grip", { 0.15, 0.36, 0.18 }, { 0, -0.31, 0.38 }),
			part("Stock", { 0.17, 0.32, 0.8 }, { 0, -0.09, 1.0 }),
		}, 0.38, -0.7, -0.14),
	},
	-- The Warden's short cousin: stubby barrel, square sight, cone on the muzzle.
	CorsairC8 = {
		hold = CFrame.new(0.48, -0.55, -1.2),
		adsHold = CFrame.new(0, -0.35, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.15),
		look = {
			body = BLACK,
			furniture = TAN,
			receiver = "Modern",
			handguard = "Quad",
			stock = "Wire",
			optic = "Holo",
			muzzle = "Cone",
		},
		parts = withArms({
			part("Receiver", { 0.21, 0.31, 0.98 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.08, 0.08, 0.72 }, { 0, 0.05, -0.78 }),
			part("Handguard", { 0.2, 0.2, 0.46 }, { 0, 0.04, -0.6 }),
			part("Magazine", { 0.14, 0.5, 0.25 }, { 0, -0.37, -0.1 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.29, 0.34 }),
			part("Stock", { 0.14, 0.28, 0.5 }, { 0, 0.02, 0.82 }),
		}, 0.34, -0.6, -0.12),
	},
	-- A heavy battle rifle: green furniture, long handguard, straight magazine.
	Tribune762 = {
		hold = CFrame.new(0.54, -0.61, -1.4),
		adsHold = CFrame.new(0, -0.36, -1.0),
		muzzle = Vector3.new(0, 0.05, -2.05),
		look = {
			body = BLACK,
			furniture = OLIVE,
			receiver = "Tube",
			handguard = "Ribbed",
			stock = "Fixed",
			optic = "Prism",
			muzzle = "Birdcage",
			extras = { SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.24, 0.36, 1.25 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.1, 0.1, 1.5 }, { 0, 0.05, -1.3 }),
			part("Handguard", { 0.23, 0.23, 0.85 }, { 0, 0, -0.92 }),
			part("Magazine", { 0.16, 0.44, 0.32 }, { 0, -0.42, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.36, 0.4 }),
			part("Stock", { 0.19, 0.34, 0.82 }, { 0, -0.02, 1.12 }),
		}, 0.4, -0.9, -0.18),
	},
	-- A bullpup: magazine behind the grip, all in one tan shell.
	KiteB9 = {
		hold = CFrame.new(0.5, -0.56, -1.25),
		adsHold = CFrame.new(0, -0.38, -0.9),
		muzzle = Vector3.new(0, 0.07, -1.4),
		look = {
			body = TAN,
			furniture = BLACK,
			receiver = "Bullpup",
			optic = "Prism",
			muzzle = "Birdcage",
		},
		parts = withArms({
			part("Body", { 0.23, 0.36, 1.7 }, { 0, 0, 0.12 }),
			part("Barrel", { 0.08, 0.08, 0.72 }, { 0, 0.07, -1.02 }),
			part("Magazine", { 0.14, 0.46, 0.27 }, { 0, -0.38, 0.55 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.29, -0.05 }),
		}, -0.05, -0.55, -0.16),
	},
	-- A sand-coloured burst rifle with rails all round and a small glass sight.
	RidgebackBR = {
		hold = CFrame.new(0.52, -0.58, -1.35),
		adsHold = CFrame.new(0, -0.35, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.85),
		look = {
			body = TAN,
			furniture = GUNMETAL,
			receiver = "Slab",
			handguard = "Quad",
			stock = "Skeleton",
			optic = "Prism",
			muzzle = "Brake",
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.34, 1.2 }, { 0, 0, 0.08 }),
			part("Barrel", { 0.08, 0.08, 1.25 }, { 0, 0.05, -1.2 }),
			part("Handguard", { 0.21, 0.22, 0.85 }, { 0, 0.03, -0.92 }),
			part("Magazine", { 0.14, 0.42, 0.26 }, { 0, -0.36, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.32, 0.38 }),
			part("Stock", { 0.18, 0.32, 0.72 }, { 0, -0.02, 1.02 }),
		}, 0.38, -0.9, -0.15),
	},
	-- A full-length service rifle: the sights sit on a raised carrying handle.
	PennantA2 = {
		hold = CFrame.new(0.52, -0.58, -1.35),
		adsHold = CFrame.new(0, -0.38, -1.0),
		muzzle = Vector3.new(0, 0.05, -2.0),
		look = {
			body = GUNMETAL,
			furniture = BLACK,
			receiver = "Modern",
			handguard = "Ribbed",
			stock = "Fixed",
			muzzle = "Birdcage",
			extras = { CarrySight = true, FrontTower = true },
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.32, 1.1 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.08, 0.08, 1.45 }, { 0, 0.05, -1.275 }),
			part("Handguard", { 0.2, 0.21, 0.95 }, { 0, 0.03, -0.92 }),
			part("Magazine", { 0.14, 0.42, 0.26 }, { 0, -0.35, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.3, 0.35 }),
			part("Stock", { 0.18, 0.31, 0.8 }, { 0, -0.03, 1.04 }),
		}, 0.35, -0.9, -0.14),
	},
	-- A short, angry bullpup with a curved magazine and a big square sight.
	FalchionF7 = {
		hold = CFrame.new(0.5, -0.57, -1.2),
		adsHold = CFrame.new(0, -0.42, -0.9),
		muzzle = Vector3.new(0, 0.07, -1.28),
		look = { body = SLATE, furniture = BLACK, receiver = "Bullpup", optic = "Holo", muzzle = "Brake" },
		parts = withArms({
			part("Body", { 0.24, 0.38, 1.55 }, { 0, 0, 0.12 }),
			part("Barrel", { 0.08, 0.08, 0.7 }, { 0, 0.07, -0.93 }),
			part("CurvedMagazine", { 0.14, 0.5, 0.25 }, { 0, -0.4, 0.52 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.3, -0.05 }),
		}, -0.05, -0.5, -0.17),
	},
	-- A quiet .300: a thick sleeve over the whole front of the barrel.
	Harrier300 = {
		hold = CFrame.new(0.5, -0.56, -1.25),
		adsHold = CFrame.new(0, -0.31, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.45),
		look = {
			body = OLIVE,
			furniture = BLACK,
			receiver = "Modern",
			handguard = "Slim",
			stock = "Skeleton",
			optic = "Reflex",
			muzzle = "Hood",
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.32, 1.05 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.11, 0.11, 0.95 }, { 0, 0.05, -0.975 }),
			part("Handguard", { 0.2, 0.21, 0.72 }, { 0, 0.04, -0.78 }),
			part("CurvedMagazine", { 0.14, 0.44, 0.25 }, { 0, -0.35, -0.12 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.3, 0.35 }),
			part("Stock", { 0.16, 0.3, 0.6 }, { 0, -0.01, 0.9 }),
		}, 0.35, -0.75, -0.13),
	},
	-- An old pattern brought up to date: rails, a folding stock and a red dot.
	Moray74 = {
		hold = CFrame.new(0.52, -0.58, -1.3),
		adsHold = CFrame.new(0, -0.34, -1.0),
		muzzle = Vector3.new(0, 0.04, -1.65),
		look = {
			body = BLACK,
			furniture = GUNMETAL,
			receiver = "Stamped",
			handguard = "Quad",
			stock = "Skeleton",
			optic = "RedDot",
			muzzle = "Slant",
			extras = { GasTube = true },
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.32, 1.05 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.08, 0.08, 1.2 }, { 0, 0.04, -1.05 }),
			part("Handguard", { 0.2, 0.2, 0.6 }, { 0, 0.02, -0.72 }),
			part("CurvedMagazine", { 0.14, 0.8, 0.27 }, { 0, -0.5, -0.16 }),
			part("Grip", { 0.15, 0.36, 0.18 }, { 0, -0.31, 0.38 }),
			part("Stock", { 0.17, 0.3, 0.7 }, { 0, -0.04, 0.96 }),
		}, 0.38, -0.74, -0.15),
	},
	-- A heavy modern rifle in dark earth with a brake as big as a fist.
	Atlas68 = {
		hold = CFrame.new(0.53, -0.6, -1.38),
		adsHold = CFrame.new(0, -0.36, -0.98),
		muzzle = Vector3.new(0, 0.05, -1.95),
		look = {
			body = EARTH,
			furniture = BLACK,
			receiver = "Slab",
			handguard = "Slim",
			stock = "Collapsible",
			optic = "Prism",
			muzzle = "BigBrake",
		},
		parts = withArms({
			part("Receiver", { 0.24, 0.35, 1.2 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.09, 0.09, 1.4 }, { 0, 0.05, -1.25 }),
			part("Handguard", { 0.21, 0.22, 0.95 }, { 0, 0.03, -0.95 }),
			part("BoxMagazine", { 0.15, 0.44, 0.3 }, { 0, -0.38, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.33, 0.38 }),
			part("Stock", { 0.2, 0.32, 0.68 }, { 0, -0.02, 1.02 }),
		}, 0.38, -0.95, -0.15),
	},
	-- A green bullpup that fires in threes.
	Sabre3 = {
		hold = CFrame.new(0.5, -0.56, -1.25),
		adsHold = CFrame.new(0, -0.36, -0.9),
		muzzle = Vector3.new(0, 0.07, -1.5),
		look = {
			body = OLIVE,
			furniture = GUNMETAL,
			receiver = "Bullpup",
			optic = "Reflex",
			muzzle = "Slant",
		},
		parts = withArms({
			part("Body", { 0.22, 0.35, 1.65 }, { 0, 0, 0.12 }),
			part("Barrel", { 0.08, 0.08, 0.85 }, { 0, 0.07, -1.075 }),
			part("Magazine", { 0.14, 0.44, 0.26 }, { 0, -0.37, 0.55 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.29, -0.05 }),
		}, -0.05, -0.55, -0.16),
	},
	-- Two heavy rounds a pull: a round receiver and a square steel magazine.
	Duet2 = {
		hold = CFrame.new(0.53, -0.59, -1.35),
		adsHold = CFrame.new(0, -0.37, -0.98),
		muzzle = Vector3.new(0, 0.05, -1.75),
		look = {
			body = GUNMETAL,
			furniture = EARTH,
			receiver = "Tube",
			handguard = "Quad",
			stock = "Fixed",
			optic = "RedDot",
			muzzle = "Brake",
			extras = { SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.23, 0.34, 1.15 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.09, 0.09, 1.25 }, { 0, 0.05, -1.125 }),
			part("Handguard", { 0.21, 0.21, 0.7 }, { 0, 0, -0.82 }),
			part("BoxMagazine", { 0.15, 0.38, 0.3 }, { 0, -0.38, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.34, 0.38 }),
			part("Stock", { 0.18, 0.32, 0.74 }, { 0, -0.02, 1.02 }),
		}, 0.38, -0.82, -0.16),
	},
	-- Five light rounds a pull through a drilled jacket. All magazine.
	Volley5 = {
		hold = CFrame.new(0.48, -0.55, -1.2),
		adsHold = CFrame.new(0, -0.36, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.2),
		look = {
			body = SLATE,
			furniture = BLACK,
			receiver = "Modern",
			handguard = "Shroud",
			stock = "Wire",
			optic = "Holo",
			muzzle = "Hood",
		},
		parts = withArms({
			part("Receiver", { 0.21, 0.31, 1.0 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.09, 0.09, 0.78 }, { 0, 0.05, -0.81 }),
			part("Handguard", { 0.2, 0.2, 0.5 }, { 0, 0.02, -0.64 }),
			part("CurvedMagazine", { 0.13, 0.66, 0.23 }, { 0, -0.44, -0.12 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.29, 0.34 }),
			part("Stock", { 0.14, 0.28, 0.54 }, { 0, 0.02, 0.84 }),
		}, 0.34, -0.62, -0.16),
	},
	-- A stamped rifle that fires in fours, with a sand handguard and stock.
	Cadence4 = {
		hold = CFrame.new(0.5, -0.57, -1.28),
		adsHold = CFrame.new(0, -0.31, -0.98),
		muzzle = Vector3.new(0, 0.05, -1.55),
		look = {
			body = GUNMETAL,
			furniture = TAN,
			receiver = "Stamped",
			handguard = "Ribbed",
			stock = "Collapsible",
			optic = "Reflex",
			muzzle = "Cone",
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.32, 1.05 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.08, 0.08, 1.1 }, { 0, 0.05, -1.0 }),
			part("Handguard", { 0.2, 0.2, 0.62 }, { 0, 0.02, -0.74 }),
			part("Magazine", { 0.14, 0.52, 0.25 }, { 0, -0.4, -0.15 }),
			part("Grip", { 0.15, 0.36, 0.19 }, { 0, -0.31, 0.37 }),
			part("Stock", { 0.18, 0.3, 0.62 }, { 0, -0.02, 0.93 }),
		}, 0.37, -0.74, -0.14),
	},
	-- A long burst rifle with a scope and a thumbhole stock.
	RapierBR = {
		hold = CFrame.new(0.52, -0.6, -1.4),
		adsHold = CFrame.new(0, -0.36, -0.95),
		muzzle = Vector3.new(0, 0.05, -2.1),
		look = {
			body = BLACK,
			furniture = GREY,
			receiver = "Slab",
			handguard = "Slim",
			stock = "Thumbhole",
			optic = "Scope",
			muzzle = "Brake",
		},
		parts = withArms({
			part("Receiver", { 0.21, 0.33, 1.15 }, { 0, 0, 0.08 }),
			part("Barrel", { 0.08, 0.08, 1.55 }, { 0, 0.05, -1.325 }),
			part("Handguard", { 0.2, 0.21, 1.05 }, { 0, 0.03, -1.0 }),
			part("Scope", { 0.13, 0.13, 0.55 }, { 0, 0.36, 0 }),
			part("Magazine", { 0.14, 0.36, 0.26 }, { 0, -0.34, -0.12 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.31, 0.4 }),
			part("Stock", { 0.18, 0.32, 0.82 }, { 0, 0, 1.02 }),
		}, 0.4, -0.95, -0.14),
	},
}

return SPECS
