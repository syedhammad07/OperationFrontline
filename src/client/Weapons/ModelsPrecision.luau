--!strict
-- Sniper and marksman rifles: the plan of each (see PlaceholderModels). Offsets are in studs from
-- where the gun is held: x right, y up, -z forward.

local GunParts = require(script.Parent.GunParts)
local ModelKit = require(script.Parent.ModelKit)

local part, withArms = ModelKit.part, ModelKit.withArms
local BLACK = ModelKit.BLACK
local GUNMETAL = ModelKit.GUNMETAL
local STEEL = ModelKit.STEEL
local SLATE = ModelKit.SLATE
local GREY = ModelKit.GREY
local TAN = ModelKit.TAN
local EARTH = ModelKit.EARTH
local OLIVE = ModelKit.OLIVE
local WOOD = ModelKit.WOOD
local DARK_WOOD = ModelKit.DARK_WOOD
local BRASS = ModelKit.BRASS

local SPECS: { [string]: GunParts.ModelSpec } = {
	-- A tan bolt-action rifle in a precision chassis with a long scope.
	Halberd338 = {
		hold = CFrame.new(0.52, -0.6, -1.45),
		adsHold = CFrame.new(0, -0.33, -0.9),
		muzzle = Vector3.new(0, 0.05, -2.45),
		look = {
			body = TAN,
			furniture = TAN,
			receiver = "Action",
			handguard = "Slim",
			stock = "Chassis",
			optic = "Scope",
			muzzle = "Brake",
			extras = { SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.28, 1.2 }, { 0, 0, 0 }),
			part("Barrel", { 0.09, 0.09, 1.9 }, { 0, 0.05, -1.5 }),
			part("Handguard", { 0.2, 0.19, 0.9 }, { 0, -0.04, -0.98 }),
			part("Scope", { 0.16, 0.16, 0.9 }, { 0, 0.33, -0.12 }),
			part("Bolt", { 0.18, 0.06, 0.06 }, { 0.16, 0.05, 0.3 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.3, 0.45 }),
			part("Stock", { 0.2, 0.34, 0.86 }, { 0, -0.04, 1.08 }),
			part("Magazine", { 0.14, 0.24, 0.3 }, { 0, -0.28, -0.12 }),
		}, 0.45, -0.95, -0.19),
	},
	-- The biggest gun in the game: a huge brake, a fluted barrel and a giant scope.
	Bastion50 = {
		hold = CFrame.new(0.58, -0.68, -1.5),
		adsHold = CFrame.new(0, -0.42, -0.95),
		muzzle = Vector3.new(0, 0.06, -2.95),
		look = {
			body = GUNMETAL,
			furniture = BLACK,
			receiver = "Slab",
			handguard = "Shroud",
			stock = "Chassis",
			optic = "Scope",
			muzzle = "BigBrake",
			extras = { HeavyBarrel = true, SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.28, 0.4, 1.5 }, { 0, 0, 0 }),
			part("Barrel", { 0.13, 0.13, 2.2 }, { 0, 0.06, -1.85 }),
			part("Handguard", { 0.27, 0.27, 0.7 }, { 0, 0.02, -1.08 }),
			part("Scope", { 0.18, 0.18, 1.0 }, { 0, 0.42, -0.12 }),
			part("Magazine", { 0.2, 0.42, 0.38 }, { 0, -0.42, -0.08 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.36, 0.48 }),
			part("Stock", { 0.24, 0.38, 0.86 }, { 0, -0.02, 1.16 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.14, -1.5 }),
		}, 0.48, -1.05, -0.2),
	},
	-- A long semi-automatic with a wooden thumbhole stock and a scope.
	Marshal14 = {
		hold = CFrame.new(0.52, -0.6, -1.4),
		adsHold = CFrame.new(0, -0.32, -0.95),
		muzzle = Vector3.new(0, 0.05, -2.2),
		look = {
			body = BLACK,
			furniture = DARK_WOOD,
			receiver = "Stamped",
			handguard = "Wood",
			stock = "Thumbhole",
			optic = "Scope",
			muzzle = "Birdcage",
			wood = true,
			extras = { GasTube = true, SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.19, 0.28, 1.1 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.08, 0.08, 1.7 }, { 0, 0.05, -1.32 }),
			part("Handguard", { 0.19, 0.2, 0.75 }, { 0, 0.02, -0.85 }),
			part("Scope", { 0.14, 0.14, 0.7 }, { 0, 0.32, -0.05 }),
			part("Magazine", { 0.14, 0.32, 0.26 }, { 0, -0.3, -0.12 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.28, 0.42 }),
			part("Stock", { 0.18, 0.32, 0.86 }, { 0, 0, 1.0 }),
		}, 0.42, -0.85, -0.13),
	},
	-- A cowboy rifle: brass frame, loop lever, and a slim old scope.
	Drover44 = {
		hold = CFrame.new(0.52, -0.57, -1.35),
		adsHold = CFrame.new(0, -0.3, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.95),
		look = {
			body = BRASS,
			furniture = WOOD,
			receiver = "Lever",
			handguard = "Wood",
			stock = "Wood",
			optic = "Scope",
			muzzle = "Bare",
			wood = true,
		},
		parts = withArms({
			part("Receiver", { 0.19, 0.28, 0.72 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.09, 0.09, 1.65 }, { 0, 0.05, -1.12 }),
			part("Tube", { 0.08, 0.08, 1.45 }, { 0, -0.05, -1.02 }),
			part("Lever", { 0.045, 0.2, 0.3 }, { 0, -0.25, 0.34 }),
			part("Forend", { 0.2, 0.2, 0.62 }, { 0, 0, -0.62 }),
			part("Scope", { 0.12, 0.12, 0.66 }, { 0, 0.3, 0 }),
			part("Stock", { 0.18, 0.32, 0.9 }, { 0, -0.1, 0.84 }),
		}, 0.34, -0.65, -0.13),
	},
	-- A walnut hunting rifle with a slim scope.
	Heron308 = {
		hold = CFrame.new(0.52, -0.58, -1.42),
		adsHold = CFrame.new(0, -0.31, -0.92),
		muzzle = Vector3.new(0, 0.05, -2.25),
		look = {
			body = GUNMETAL,
			furniture = WOOD,
			receiver = "Action",
			handguard = "Wood",
			stock = "Wood",
			optic = "Scope",
			muzzle = "Bare",
			wood = true,
			extras = { SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.18, 0.26, 1.05 }, { 0, 0, 0 }),
			part("Barrel", { 0.08, 0.08, 1.75 }, { 0, 0.05, -1.375 }),
			part("Handguard", { 0.19, 0.2, 0.85 }, { 0, -0.03, -0.92 }),
			part("Scope", { 0.13, 0.13, 0.72 }, { 0, 0.31, -0.05 }),
			part("Bolt", { 0.18, 0.06, 0.06 }, { 0.15, 0.05, 0.28 }),
			part("Grip", { 0.14, 0.32, 0.19 }, { 0, -0.24, 0.42 }),
			part("Stock", { 0.18, 0.32, 0.9 }, { 0, -0.09, 1.0 }),
			part("Magazine", { 0.13, 0.18, 0.26 }, { 0, -0.24, -0.1 }),
		}, 0.42, -0.9, -0.17),
	},
	-- A short quiet rifle: a fat sleeve, cloth wrapped round it, a folding stock.
	Whisper300 = {
		hold = CFrame.new(0.52, -0.58, -1.35),
		adsHold = CFrame.new(0, -0.33, -0.92),
		muzzle = Vector3.new(0, 0.05, -1.85),
		look = {
			body = BLACK,
			furniture = OLIVE,
			receiver = "Action",
			handguard = "Shroud",
			stock = "Skeleton",
			optic = "Scope",
			muzzle = "Hood",
			extras = { BarrelWrap = true },
		},
		parts = withArms({
			part("Receiver", { 0.2, 0.28, 1.0 }, { 0, 0, 0 }),
			part("Barrel", { 0.13, 0.13, 1.4 }, { 0, 0.05, -1.15 }),
			part("Handguard", { 0.22, 0.2, 0.7 }, { 0, -0.01, -0.82 }),
			part("Scope", { 0.15, 0.15, 0.66 }, { 0, 0.33, -0.05 }),
			part("Bolt", { 0.18, 0.06, 0.06 }, { 0.16, 0.05, 0.26 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.29, 0.42 }),
			part("Stock", { 0.18, 0.32, 0.72 }, { 0, -0.03, 0.92 }),
			part("Magazine", { 0.14, 0.36, 0.28 }, { 0, -0.33, -0.12 }),
		}, 0.42, -0.82, -0.18),
	},
	-- A straight-pull rifle in blue-grey, light enough to snap to a target.
	Talon7 = {
		hold = CFrame.new(0.52, -0.59, -1.42),
		adsHold = CFrame.new(0, -0.32, -0.92),
		muzzle = Vector3.new(0, 0.05, -2.3),
		look = {
			body = GUNMETAL,
			furniture = SLATE,
			receiver = "Action",
			handguard = "Ribbed",
			stock = "Thumbhole",
			optic = "Scope",
			muzzle = "Birdcage",
		},
		parts = withArms({
			part("Receiver", { 0.19, 0.27, 1.1 }, { 0, 0, 0 }),
			part("Barrel", { 0.08, 0.08, 1.8 }, { 0, 0.05, -1.4 }),
			part("Handguard", { 0.19, 0.19, 0.8 }, { 0, -0.03, -0.92 }),
			part("Scope", { 0.15, 0.15, 0.78 }, { 0, 0.32, -0.08 }),
			part("Bolt", { 0.18, 0.06, 0.06 }, { 0.16, 0.05, 0.3 }),
			part("Grip", { 0.15, 0.34, 0.2 }, { 0, -0.27, 0.42 }),
			part("Stock", { 0.18, 0.32, 0.86 }, { 0, -0.02, 1.0 }),
			part("Magazine", { 0.14, 0.24, 0.27 }, { 0, -0.27, -0.12 }),
		}, 0.42, -0.9, -0.17),
	},
	-- Built to reach across a map: rails, a fluted barrel, a shaded scope, legs.
	Halyard416 = {
		hold = CFrame.new(0.55, -0.64, -1.48),
		adsHold = CFrame.new(0, -0.36, -0.93),
		muzzle = Vector3.new(0, 0.06, -2.75),
		look = {
			body = OLIVE,
			furniture = EARTH,
			receiver = "Action",
			handguard = "Slim",
			stock = "Chassis",
			optic = "Scope",
			muzzle = "BigBrake",
			extras = { ScopeShade = true },
		},
		parts = withArms({
			part("Receiver", { 0.23, 0.31, 1.3 }, { 0, 0, 0 }),
			part("Barrel", { 0.11, 0.11, 2.15 }, { 0, 0.06, -1.675 }),
			part("Handguard", { 0.22, 0.21, 0.85 }, { 0, -0.03, -1.0 }),
			part("Scope", { 0.17, 0.17, 0.94 }, { 0, 0.36, -0.12 }),
			part("Bolt", { 0.18, 0.06, 0.06 }, { 0.18, 0.06, 0.34 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.31, 0.47 }),
			part("Stock", { 0.21, 0.35, 0.86 }, { 0, -0.03, 1.12 }),
			part("BoxMagazine", { 0.16, 0.3, 0.34 }, { 0, -0.31, -0.12 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.15, -1.36 }),
		}, 0.47, -0.95, -0.2),
	},
	-- One barrel, one round, no second chance.
	Scythe50 = {
		hold = CFrame.new(0.55, -0.64, -1.45),
		adsHold = CFrame.new(0, -0.35, -0.95),
		muzzle = Vector3.new(0, 0.06, -2.8),
		look = {
			body = STEEL,
			furniture = BLACK,
			receiver = "Break",
			handguard = "Ribbed",
			stock = "Fixed",
			optic = "Scope",
			muzzle = "BigBrake",
			extras = { HeavyBarrel = true },
		},
		parts = withArms({
			part("Receiver", { 0.25, 0.3, 0.7 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.14, 0.14, 2.6 }, { 0, 0.06, -1.5 }),
			part("Forend", { 0.24, 0.22, 0.75 }, { 0, -0.02, -0.75 }),
			part("Scope", { 0.17, 0.17, 0.86 }, { 0, 0.35, 0 }),
			part("Grip", { 0.16, 0.36, 0.2 }, { 0, -0.29, 0.5 }),
			part("Stock", { 0.21, 0.34, 0.86 }, { 0, -0.03, 0.98 }),
			part("Bipod", { 0.3, 0.1, 0.1 }, { 0, -0.14, -1.25 }),
		}, 0.5, -0.75, -0.19),
	},
	-- A veteran's semi-automatic in dark walnut with a tiny magazine.
	Pilgrim30 = {
		hold = CFrame.new(0.52, -0.58, -1.38),
		adsHold = CFrame.new(0, -0.32, -0.94),
		muzzle = Vector3.new(0, 0.05, -2.05),
		look = {
			body = GUNMETAL,
			furniture = DARK_WOOD,
			receiver = "Stamped",
			handguard = "Wood",
			stock = "Wood",
			optic = "Scope",
			muzzle = "Cone",
			wood = true,
			extras = { SteelMagazine = true },
		},
		parts = withArms({
			part("Receiver", { 0.19, 0.28, 0.95 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.08, 0.08, 1.62 }, { 0, 0.05, -1.24 }),
			part("Handguard", { 0.2, 0.22, 1.05 }, { 0, 0, -0.94 }),
			part("Scope", { 0.12, 0.12, 0.58 }, { 0, 0.32, 0 }),
			part("Magazine", { 0.13, 0.2, 0.24 }, { 0, -0.24, -0.14 }),
			part("Grip", { 0.14, 0.32, 0.19 }, { 0, -0.25, 0.4 }),
			part("Stock", { 0.18, 0.32, 0.86 }, { 0, -0.09, 0.94 }),
		}, 0.4, -0.88, -0.14),
	},
	-- A black and sand precision carbine built for quick follow-up shots.
	CondorSR = {
		hold = CFrame.new(0.52, -0.59, -1.38),
		adsHold = CFrame.new(0, -0.35, -0.94),
		muzzle = Vector3.new(0, 0.05, -2.0),
		look = {
			body = BLACK,
			furniture = TAN,
			receiver = "Modern",
			handguard = "Quad",
			stock = "Chassis",
			optic = "Scope",
			muzzle = "Brake",
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.33, 1.12 }, { 0, 0, 0.1 }),
			part("Barrel", { 0.085, 0.085, 1.45 }, { 0, 0.05, -1.275 }),
			part("Handguard", { 0.2, 0.2, 0.95 }, { 0, 0.04, -0.95 }),
			part("Scope", { 0.14, 0.14, 0.64 }, { 0, 0.35, 0 }),
			part("BoxMagazine", { 0.15, 0.4, 0.29 }, { 0, -0.36, -0.14 }),
			part("Grip", { 0.16, 0.38, 0.2 }, { 0, -0.31, 0.36 }),
			part("Stock", { 0.2, 0.32, 0.8 }, { 0, -0.02, 1.02 }),
		}, 0.36, -0.95, -0.13),
	},
	-- A grey bullpup with a full scope: long barrel, short gun.
	VesperBP = {
		hold = CFrame.new(0.51, -0.58, -1.28),
		adsHold = CFrame.new(0, -0.38, -0.9),
		muzzle = Vector3.new(0, 0.07, -1.7),
		look = {
			body = GREY,
			furniture = BLACK,
			receiver = "Bullpup",
			optic = "Scope",
			muzzle = "Brake",
			extras = { HeavyBarrel = true },
		},
		parts = withArms({
			part("Body", { 0.23, 0.36, 1.7 }, { 0, 0, 0.12 }),
			part("Barrel", { 0.09, 0.09, 1.05 }, { 0, 0.07, -1.175 }),
			part("Scope", { 0.14, 0.14, 0.6 }, { 0, 0.38, -0.08 }),
			part("BoxMagazine", { 0.15, 0.34, 0.3 }, { 0, -0.33, 0.55 }),
			part("Grip", { 0.15, 0.36, 0.2 }, { 0, -0.29, -0.05 }),
		}, -0.05, -0.55, -0.16),
	},
	-- A heavy-barrelled hunting semi-automatic that hits like a bolt gun.
	Ranger65 = {
		hold = CFrame.new(0.53, -0.61, -1.42),
		adsHold = CFrame.new(0, -0.35, -0.94),
		muzzle = Vector3.new(0, 0.05, -2.35),
		look = {
			body = OLIVE,
			furniture = BLACK,
			receiver = "Slab",
			handguard = "Ribbed",
			stock = "Skeleton",
			optic = "Scope",
			muzzle = "Birdcage",
			extras = { HeavyBarrel = true, BarrelWrap = true },
		},
		parts = withArms({
			part("Receiver", { 0.22, 0.32, 1.2 }, { 0, 0, 0.05 }),
			part("Barrel", { 0.1, 0.1, 1.8 }, { 0, 0.05, -1.45 }),
			part("Handguard", { 0.21, 0.21, 0.85 }, { 0, 0, -0.95 }),
			part("Scope", { 0.15, 0.15, 0.76 }, { 0, 0.35, -0.05 }),
			part("Magazine", { 0.15, 0.32, 0.28 }, { 0, -0.32, -0.12 }),
			part("Grip", { 0.15, 0.37, 0.2 }, { 0, -0.31, 0.42 }),
			part("Stock", { 0.19, 0.33, 0.8 }, { 0, -0.02, 1.02 }),
		}, 0.42, -0.92, -0.17),
	},
	-- A light bolt gun for people who keep moving.
	Scout7 = {
		hold = CFrame.new(0.5, -0.57, -1.32),
		adsHold = CFrame.new(0, -0.31, -0.92),
		muzzle = Vector3.new(0, 0.05, -1.8),
		look = {
			body = BLACK,
			furniture = TAN,
			receiver = "Action",
			handguard = "Slim",
			stock = "Collapsible",
			optic = "Scope",
			muzzle = "Slant",
		},
		parts = withArms({
			part("Receiver", { 0.18, 0.26, 0.95 }, { 0, 0, 0 }),
			part("Barrel", { 0.08, 0.08, 1.35 }, { 0, 0.05, -1.125 }),
			part("Handguard", { 0.19, 0.19, 0.75 }, { 0, -0.02, -0.82 }),
			part("Scope", { 0.12, 0.12, 0.5 }, { 0, 0.31, -0.05 }),
			part("Bolt", { 0.18, 0.06, 0.06 }, { 0.15, 0.05, 0.26 }),
			part("Grip", { 0.15, 0.35, 0.19 }, { 0, -0.28, 0.4 }),
			part("Stock", { 0.17, 0.29, 0.62 }, { 0, -0.03, 0.8 }),
			part("Magazine", { 0.13, 0.3, 0.25 }, { 0, -0.29, -0.12 }),
		}, 0.4, -0.82, -0.17),
	},
}

return SPECS
