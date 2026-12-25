--!strict
-- The plan of every gun: where its main parts go, how it is held, and the look
-- that makes it itself. GunDetail turns a plan into the finished model; nothing
-- here is a mesh or an uploaded asset. Offsets are in studs, relative to where
-- the weapon is held (x right, y up, -z forward). No plan copies a real gun.

local GunParts = require(script.Parent.GunParts)

local PlaceholderModels = {}

export type PartSpec = GunParts.PartSpec
export type ModelSpec = GunParts.ModelSpec

local BLACK = Color3.fromRGB(62, 63, 66)
local GUNMETAL = Color3.fromRGB(88, 90, 94)
local STEEL = Color3.fromRGB(150, 152, 156)
local TAN = Color3.fromRGB(158, 134, 98)
local OLIVE = Color3.fromRGB(92, 98, 68)
local WOOD = Color3.fromRGB(134, 80, 42)
local DARK_WOOD = Color3.fromRGB(96, 56, 34)
local BRASS = Color3.fromRGB(190, 134, 78)

local function part(name: string, size: { number }, offset: { number }): PartSpec
	return {
		name = name,
		size = Vector3.new(size[1], size[2], size[3]),
		offset = Vector3.new(offset[1], offset[2], offset[3]),
	}
end

-- Adds the hands: the right on the grip, the left under the barrel.
local function withArms(parts: { PartSpec }, gripZ: number, supportZ: number, supportY: number?): { PartSpec }
	local all = table.clone(parts)
	table.insert(all, part("RightHand", { 0.3, 0.3, 0.3 }, { 0, -0.25, gripZ }))
	table.insert(all, part("LeftHand", { 0.3, 0.3, 0.3 }, { -0.05, supportY or -0.2, supportZ }))
	return all
end

local SPECS: { [string]: ModelSpec } = {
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
	-- The service pistol.
	P9Service = {
		hold = CFrame.new(0.42, -0.48, -1.1),
		adsHold = CFrame.new(0, -0.16, -1.05),
		muzzle = Vector3.new(0, 0, -0.42),
		look = { body = GUNMETAL, furniture = BLACK },
		parts = withArms({
			part("Slide", { 0.16, 0.19, 0.78 }, { 0, 0, 0 }),
			part("Frame", { 0.15, 0.11, 0.66 }, { 0, -0.14, 0.03 }),
			part("Grip", { 0.15, 0.45, 0.24 }, { 0, -0.36, 0.25 }),
			part("Magazine", { 0.1, 0.44, 0.14 }, { 0, -0.4, 0.28 }), -- inside the grip
		}, 0.25, 0.2),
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
	-- A big silver revolver with dark wooden grips.
	Mag44 = {
		hold = CFrame.new(0.42, -0.48, -1.15),
		adsHold = CFrame.new(0, -0.17, -1.1),
		muzzle = Vector3.new(0, 0.03, -0.82),
		look = {
			body = STEEL,
			furniture = DARK_WOOD,
			metal = STEEL,
			muzzle = "Bare",
			wood = true,
			extras = { UnderLug = true },
		},
		parts = withArms({
			part("Barrel", { 0.12, 0.14, 0.86 }, { 0, 0.03, -0.38 }),
			part("Cylinder", { 0.23, 0.23, 0.3 }, { 0, -0.03, 0.12 }),
			part("Frame", { 0.13, 0.19, 0.2 }, { 0, -0.04, 0.36 }),
			part("Grip", { 0.15, 0.44, 0.22 }, { 0, -0.32, 0.42 }),
		}, 0.38, 0.33),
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
	-- A machine pistol: ported slide and a magazine far too long for it.
	HornetMP = {
		hold = CFrame.new(0.42, -0.48, -1.1),
		adsHold = CFrame.new(0, -0.17, -1.05),
		muzzle = Vector3.new(0, 0, -0.5),
		look = { body = STEEL, furniture = BLACK, extras = { SlidePorts = true, SteelMagazine = true } },
		parts = withArms({
			part("Slide", { 0.17, 0.2, 0.95 }, { 0, 0, -0.03 }),
			part("Frame", { 0.16, 0.12, 0.8 }, { 0, -0.15, 0 }),
			part("Grip", { 0.15, 0.45, 0.24 }, { 0, -0.36, 0.27 }),
			part("LongMagazine", { 0.11, 0.42, 0.18 }, { 0, -0.76, 0.35 }),
		}, 0.27, 0.22),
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
}

-- Ids with a model, for the test that every weapon in the registry has one.
function PlaceholderModels.ids(): { string }
	local ids = {}
	for id in SPECS do
		table.insert(ids, id)
	end
	return ids
end

function PlaceholderModels.get(id: string): ModelSpec
	local spec = SPECS[id]
	if not spec then
		error(`no placeholder model for weapon {id}`, 2)
	end
	return spec
end

return PlaceholderModels
