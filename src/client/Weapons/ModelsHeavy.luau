--!strict
-- Shotguns and light machine guns: the plan of each (see PlaceholderModels). Offsets are in studs from
-- where the gun is held: x right, y up, -z forward.

local GunParts = require(script.Parent.GunParts)
local ModelKit = require(script.Parent.ModelKit)

local part, withArms = ModelKit.part, ModelKit.withArms
local BLACK = ModelKit.BLACK
local GUNMETAL = ModelKit.GUNMETAL
local STEEL = ModelKit.STEEL
local GREY = ModelKit.GREY
local TAN = ModelKit.TAN
local OLIVE = ModelKit.OLIVE
local WOOD = ModelKit.WOOD
local DARK_WOOD = ModelKit.DARK_WOOD

local SPECS: { [string]: GunParts.ModelSpec } = {
	-- A pump shotgun with a heat shield and spare shells on its side.
	Breaker12 = {
		hold = CFrame.new(0.52, -0.58, -1.3),
		adsHold = CFrame.new(0, -0.25, -1.05),
		muzzle = Vector3.new(0, 0.07, -1.8),
		look = {
			body = BLACK,
			furniture = BLACK,
			receiver = "Slab",
			handguard = "Ribbed",
			stock = "Fixed",
			muzzle = "Bare",
			extras = { HeatShield = true, Shells = true },
		},
		parts = withArms({
			part("Receiver", { 0.21, 0.28, 0.85 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.11, 0.11, 1.45 }, { 0, 0.07, -1.08 }),
			part("Tube", { 0.11, 0.11, 1.2 }, { 0, -0.07, -0.95 }),
			part("Pump", { 0.19, 0.19, 0.46 }, { 0, -0.07, -0.85 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.28, 0.35 }),
			part("Stock", { 0.18, 0.3, 0.72 }, { 0, -0.03, 0.82 }),
		}, 0.35, -0.85, -0.2),
	},
	-- A box-fed automatic shotgun: thick, square, with a huge brake.
	Raptor12 = {
		hold = CFrame.new(0.54, -0.6, -1.3),
		adsHold = CFrame.new(0, -0.35, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.7),
		look = {
			body = GUNMETAL,
			furniture = OLIVE,
			receiver = "Modern",
			handguard = "Quad",
			stock = "Skeleton",
			optic = "RedDot",
			muzzle = "BigBrake",
		},
		parts = withArms({
			part("Receiver", { 0.26, 0.36, 1.0 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.13, 0.13, 1.1 }, { 0, 0.05, -1.05 }),
			part("Handguard", { 0.25, 0.26, 0.62 }, { 0, 0.03, -0.72 }),
			part("BoxMagazine", { 0.2, 0.56, 0.36 }, { 0, -0.42, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.32, 0.36 }),
			part("Stock", { 0.2, 0.32, 0.66 }, { 0, -0.01, 0.94 }),
		}, 0.36, -0.72, -0.18),
	},
	-- An old side-by-side: silver action, dark wood, two hammers.
	Twinbore10 = {
		hold = CFrame.new(0.52, -0.58, -1.3),
		adsHold = CFrame.new(0, -0.19, -1.1),
		muzzle = Vector3.new(0, 0.06, -1.75),
		look = {
			body = STEEL,
			furniture = DARK_WOOD,
			receiver = "Break",
			handguard = "Wood",
			stock = "Wood",
			muzzle = "Bare",
			wood = true,
		},
		parts = withArms({
			part("Receiver", { 0.24, 0.24, 0.5 }, { 0, 0, 0 }),
			part("LeftBarrel", { 0.12, 0.12, 1.5 }, { -0.062, 0.05, -1.0 }),
			part("RightBarrel", { 0.12, 0.12, 1.5 }, { 0.062, 0.05, -1.0 }),
			part("Forend", { 0.24, 0.18, 0.6 }, { 0, -0.03, -0.62 }),
			part("Grip", { 0.14, 0.3, 0.19 }, { 0, -0.2, 0.32 }),
			part("Stock", { 0.18, 0.32, 0.86 }, { 0, -0.09, 0.78 }),
		}, 0.32, -0.65, -0.14),
	},
	-- A big belt-fed machine gun: heavy barrel, bipod, carry handle, green box.
	HammerLMG = {
		hold = CFrame.new(0.58, -0.64, -1.4),
		adsHold = CFrame.new(0, -0.38, -1.0),
		muzzle = Vector3.new(0, 0.05, -2.15),
		look = {
			body = GUNMETAL,
			furniture = OLIVE,
			receiver = "Slab",
			handguard = "Ribbed",
			stock = "Fixed",
			optic = "Holo",
			muzzle = "Cone",
			extras = { HeavyBarrel = true, CarryHandle = true },
		},
		parts = withArms({
			part("Receiver", { 0.3, 0.42, 1.5 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.13, 0.13, 1.5 }, { 0, 0.05, -1.4 }),
			part("Handguard", { 0.25, 0.23, 0.5 }, { 0, -0.02, -0.95 }),
			part("BeltBoxMagazine", { 0.36, 0.44, 0.44 }, { -0.05, -0.44, -0.12 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.36, 0.42 }),
			part("Stock", { 0.22, 0.34, 0.72 }, { 0, -0.02, 1.12 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.12, -1.55 }),
		}, 0.42, -0.95, -0.2),
	},
	-- A big-bore pump in dark wood with a tall front sight.
	Mauler8 = {
		hold = CFrame.new(0.53, -0.58, -1.32),
		adsHold = CFrame.new(0, -0.28, -1.05),
		muzzle = Vector3.new(0, 0.08, -2.0),
		look = {
			body = STEEL,
			furniture = DARK_WOOD,
			receiver = "Slab",
			handguard = "Wood",
			stock = "Wood",
			muzzle = "Bare",
			wood = true,
			extras = { FrontTower = true },
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.3, 0.9 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.13, 0.13, 1.65 }, { 0, 0.08, -1.175 }),
			part("Tube", { 0.12, 0.12, 1.1 }, { 0, -0.07, -0.92 }),
			part("Pump", { 0.22, 0.22, 0.5 }, { 0, -0.07, -0.85 }),
			part("Grip", { 0.14, 0.33, 0.19 }, { 0, -0.26, 0.38 }),
			part("Stock", { 0.18, 0.32, 0.86 }, { 0, -0.1, 0.9 }),
		}, 0.38, -0.85, -0.22),
	},
	-- An automatic shotgun around a drum the size of a dinner plate.
	Cyclone12 = {
		hold = CFrame.new(0.56, -0.61, -1.32),
		adsHold = CFrame.new(0, -0.38, -0.96),
		muzzle = Vector3.new(0, 0.05, -1.65),
		look = {
			body = BLACK,
			furniture = GUNMETAL,
			receiver = "Modern",
			handguard = "Ribbed",
			stock = "Fixed",
			optic = "Holo",
			muzzle = "Cone",
			extras = { VerticalForegrip = true },
		},
		parts = withArms({
			part("Receiver", { 0.27, 0.37, 1.05 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.13, 0.13, 1.05 }, { 0, 0.05, -1.05 }),
			part("Handguard", { 0.24, 0.24, 0.55 }, { 0, 0.02, -0.7 }),
			part("DrumMagazine", { 0.27, 0.56, 0.56 }, { 0, -0.44, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.33, 0.38 }),
			part("Stock", { 0.2, 0.33, 0.76 }, { 0, -0.02, 1.0 }),
		}, 0.38, -0.74, -0.3),
	},
	-- Two barrels cut down to nothing, held like a pistol.
	Sawtooth20 = {
		hold = CFrame.new(0.46, -0.52, -1.15),
		adsHold = CFrame.new(0, -0.18, -1.05),
		muzzle = Vector3.new(0, 0.05, -0.95),
		look = {
			body = GUNMETAL,
			furniture = WOOD,
			receiver = "Break",
			handguard = "Wood",
			muzzle = "Bare",
			wood = true,
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.22, 0.44 }, { 0, 0, 0 }),
			part("LeftBarrel", { 0.11, 0.11, 0.75 }, { -0.057, 0.045, -0.575 }),
			part("RightBarrel", { 0.11, 0.11, 0.75 }, { 0.057, 0.045, -0.575 }),
			part("Forend", { 0.22, 0.16, 0.42 }, { 0, -0.03, -0.46 }),
			part("Grip", { 0.15, 0.42, 0.22 }, { 0, -0.24, 0.3 }),
		}, 0.3, -0.46, -0.13),
	},
	-- A bullpup pump with two magazine tubes side by side under the barrel.
	Tandem12 = {
		hold = CFrame.new(0.52, -0.58, -1.22),
		adsHold = CFrame.new(0, -0.38, -0.92),
		muzzle = Vector3.new(0, 0.09, -1.5),
		look = {
			body = OLIVE,
			furniture = BLACK,
			receiver = "Bullpup",
			handguard = "Ribbed",
			optic = "RedDot",
			muzzle = "Brake",
		},
		parts = withArms({
			part("Body", { 0.25, 0.37, 1.45 }, { 0, 0, 0.18 }),
			part("Barrel", { 0.12, 0.12, 1.0 }, { 0, 0.09, -1.0 }),
			part("Tube", { 0.1, 0.1, 0.82 }, { -0.058, -0.03, -0.88 }),
			part("Tube", { 0.1, 0.1, 0.82 }, { 0.058, -0.03, -0.88 }),
			part("Pump", { 0.27, 0.2, 0.42 }, { 0, -0.05, -0.92 }),
			part("Grip", { 0.16, 0.36, 0.2 }, { 0, -0.31, 0 }),
		}, 0, -0.92, -0.2),
	},
	-- A lever shotgun: silver frame, walnut, spare shells on the side.
	Coachman12 = {
		hold = CFrame.new(0.52, -0.57, -1.3),
		adsHold = CFrame.new(0, -0.26, -1.03),
		muzzle = Vector3.new(0, 0.06, -1.7),
		look = {
			body = STEEL,
			furniture = WOOD,
			receiver = "Lever",
			handguard = "Wood",
			stock = "Wood",
			muzzle = "Bare",
			wood = true,
			extras = { Shells = true },
		},
		parts = withArms({
			part("Receiver", { 0.21, 0.29, 0.74 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.12, 0.12, 1.4 }, { 0, 0.06, -1.0 }),
			part("Tube", { 0.1, 0.1, 1.2 }, { 0, -0.07, -0.9 }),
			part("Lever", { 0.045, 0.2, 0.3 }, { 0, -0.26, 0.34 }),
			part("Forend", { 0.22, 0.22, 0.58 }, { 0, -0.01, -0.62 }),
			part("Stock", { 0.18, 0.32, 0.88 }, { 0, -0.1, 0.84 }),
		}, 0.34, -0.65, -0.15),
	},
	-- A rifle that grew up: heavy barrel, legs and a sixty-round drum.
	Rampart556 = {
		hold = CFrame.new(0.54, -0.6, -1.35),
		adsHold = CFrame.new(0, -0.36, -0.97),
		muzzle = Vector3.new(0, 0.05, -1.85),
		look = {
			body = TAN,
			furniture = BLACK,
			receiver = "Modern",
			handguard = "Slim",
			stock = "Collapsible",
			optic = "Holo",
			muzzle = "Birdcage",
			extras = { HeavyBarrel = true },
		},
		parts = withArms({
			part("Receiver", { 0.23, 0.33, 1.12 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.11, 0.11, 1.3 }, { 0, 0.05, -1.2 }),
			part("Handguard", { 0.21, 0.22, 0.85 }, { 0, 0.03, -0.88 }),
			part("DrumMagazine", { 0.22, 0.5, 0.5 }, { 0, -0.42, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.31, 0.36 }),
			part("Stock", { 0.2, 0.32, 0.68 }, { 0, -0.02, 0.98 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.1, -1.4 }),
		}, 0.36, -0.86, -0.15),
	},
	-- The slowest and hardest hitting machine gun, on a skeleton stock.
	Goliath762 = {
		hold = CFrame.new(0.6, -0.66, -1.45),
		adsHold = CFrame.new(0, -0.41, -1.0),
		muzzle = Vector3.new(0, 0.06, -2.4),
		look = {
			body = BLACK,
			furniture = GUNMETAL,
			receiver = "Slab",
			handguard = "Shroud",
			stock = "Skeleton",
			optic = "Prism",
			muzzle = "BigBrake",
			extras = { CarryHandle = true },
		},
		parts = withArms({
			part("Receiver", { 0.32, 0.45, 1.55 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.13, 0.13, 1.75 }, { 0, 0.06, -1.525 }),
			part("Handguard", { 0.27, 0.27, 0.75 }, { 0, 0, -1.05 }),
			part("BeltBoxMagazine", { 0.4, 0.5, 0.5 }, { -0.06, -0.48, -0.12 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.37, 0.44 }),
			part("Stock", { 0.24, 0.36, 0.74 }, { 0, -0.02, 1.16 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.12, -1.7 }),
		}, 0.44, -1.0, -0.24),
	},
	-- Pours light rounds: rails, a short fluted barrel and a wire stock.
	Torrent6 = {
		hold = CFrame.new(0.57, -0.62, -1.38),
		adsHold = CFrame.new(0, -0.4, -0.98),
		muzzle = Vector3.new(0, 0.05, -1.75),
		look = {
			body = OLIVE,
			furniture = BLACK,
			receiver = "Tube",
			handguard = "Quad",
			stock = "Wire",
			optic = "RedDot",
			muzzle = "Hood",
			extras = { HeavyBarrel = true },
		},
		parts = withArms({
			part("Receiver", { 0.28, 0.4, 1.3 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.12, 0.12, 1.2 }, { 0, 0.05, -1.15 }),
			part("Handguard", { 0.25, 0.25, 0.6 }, { 0, -0.02, -0.85 }),
			part("BeltBoxMagazine", { 0.38, 0.52, 0.42 }, { -0.05, -0.47, -0.1 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.36, 0.42 }),
			part("Stock", { 0.18, 0.32, 0.62 }, { 0, 0, 0.98 }),
		}, 0.42, -0.85, -0.22),
	},
	-- An old gun fed from a round pan on top, with wood fore and aft.
	Paxton08 = {
		hold = CFrame.new(0.55, -0.61, -1.4),
		adsHold = CFrame.new(0, -0.4, -1.0),
		muzzle = Vector3.new(0, 0.05, -2.1),
		look = {
			body = GUNMETAL,
			furniture = WOOD,
			receiver = "Tube",
			handguard = "Wood",
			stock = "Wood",
			muzzle = "Cone",
			wood = true,
			extras = { FrontTower = true },
		},
		parts = withArms({
			part("Receiver", { 0.23, 0.34, 1.35 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.11, 0.11, 1.5 }, { 0, 0.05, -1.35 }),
			part("Handguard", { 0.23, 0.22, 0.6 }, { 0, -0.02, -0.9 }),
			part("PanMagazine", { 0.6, 0.1, 0.6 }, { 0, 0.27, -0.42 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.32, 0.42 }),
			part("Stock", { 0.19, 0.33, 0.84 }, { 0, -0.09, 1.08 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.12, -1.5 }),
		}, 0.42, -0.9, -0.17),
	},
	-- A fat drilled jacket round the barrel, a belt box and a solid wooden stock.
	Bulwark8 = {
		hold = CFrame.new(0.58, -0.64, -1.42),
		adsHold = CFrame.new(0, -0.36, -1.02),
		muzzle = Vector3.new(0, 0.05, -2.2),
		look = {
			body = GREY,
			furniture = DARK_WOOD,
			receiver = "Slab",
			handguard = "Shroud",
			stock = "Wood",
			muzzle = "Slant",
			wood = true,
			extras = { FrontTower = true },
		},
		parts = withArms({
			part("Receiver", { 0.28, 0.4, 1.4 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.12, 0.12, 1.6 }, { 0, 0.05, -1.4 }),
			part("Handguard", { 0.29, 0.29, 1.2 }, { 0, 0.02, -1.22 }),
			part("BeltBoxMagazine", { 0.34, 0.4, 0.46 }, { -0.05, -0.42, -0.1 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.35, 0.42 }),
			part("Stock", { 0.21, 0.35, 0.84 }, { 0, -0.09, 1.1 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.16, -1.8 }),
		}, 0.42, -0.95, -0.22),
	},
}

return SPECS
