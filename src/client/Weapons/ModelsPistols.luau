--!strict
-- Sidearms: the plan of each (see PlaceholderModels). Offsets are in studs from
-- where the gun is held: x right, y up, -z forward.

local GunParts = require(script.Parent.GunParts)
local ModelKit = require(script.Parent.ModelKit)

local part, withArms = ModelKit.part, ModelKit.withArms
local BLACK = ModelKit.BLACK
local GUNMETAL = ModelKit.GUNMETAL
local STEEL = ModelKit.STEEL
local TAN = ModelKit.TAN
local WOOD = ModelKit.WOOD
local DARK_WOOD = ModelKit.DARK_WOOD

local SPECS: { [string]: GunParts.ModelSpec } = {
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
	-- A big-bore classic: bright steel, walnut panels, an outside hammer.
	Pike45 = {
		hold = CFrame.new(0.42, -0.48, -1.1),
		adsHold = CFrame.new(0, -0.17, -1.05),
		muzzle = Vector3.new(0, 0, -0.46),
		look = {
			body = STEEL,
			furniture = DARK_WOOD,
			wood = true,
			extras = { ExposedHammer = true, SteelMagazine = true },
		},
		parts = withArms({
			part("Slide", { 0.17, 0.2, 0.86 }, { 0, 0, -0.03 }),
			part("Frame", { 0.15, 0.12, 0.76 }, { 0, -0.15, 0.02 }),
			part("Grip", { 0.15, 0.46, 0.24 }, { 0, -0.37, 0.27 }),
			part("Magazine", { 0.1, 0.45, 0.14 }, { 0, -0.41, 0.3 }),
		}, 0.27, 0.22),
	},
	-- A pocket revolver with a barrel no longer than a thumb.
	Gavel357 = {
		hold = CFrame.new(0.4, -0.46, -1.1),
		adsHold = CFrame.new(0, -0.17, -1.05),
		muzzle = Vector3.new(0, 0.03, -0.4),
		look = { body = BLACK, furniture = WOOD, muzzle = "Bare", wood = true },
		parts = withArms({
			part("Barrel", { 0.12, 0.14, 0.44 }, { 0, 0.03, -0.18 }),
			part("Cylinder", { 0.22, 0.22, 0.27 }, { 0, -0.03, 0.11 }),
			part("Frame", { 0.13, 0.18, 0.2 }, { 0, -0.04, 0.34 }),
			part("Grip", { 0.14, 0.38, 0.21 }, { 0, -0.29, 0.39 }),
		}, 0.36, 0.31),
	},
	-- A hand cannon with a ribbed slide as deep as a brick.
	Colossus50 = {
		hold = CFrame.new(0.44, -0.5, -1.15),
		adsHold = CFrame.new(0, -0.21, -1.08),
		muzzle = Vector3.new(0, 0.01, -0.62),
		look = { body = GUNMETAL, furniture = BLACK, extras = { TopRib = true, ExposedHammer = true } },
		parts = withArms({
			part("Slide", { 0.2, 0.24, 1.06 }, { 0, 0.01, -0.09 }),
			part("Frame", { 0.18, 0.13, 0.88 }, { 0, -0.16, -0.02 }),
			part("Grip", { 0.17, 0.48, 0.27 }, { 0, -0.39, 0.3 }),
			part("Magazine", { 0.12, 0.47, 0.16 }, { 0, -0.43, 0.33 }),
		}, 0.3, 0.25),
	},
	-- An antique: the magazine sits in front of the trigger, the grip is a knob.
	Quill7 = {
		hold = CFrame.new(0.42, -0.48, -1.12),
		adsHold = CFrame.new(0, -0.18, -1.05),
		muzzle = Vector3.new(0, 0.03, -0.92),
		look = {
			body = GUNMETAL,
			furniture = WOOD,
			muzzle = "Bare",
			wood = true,
			extras = { BoltPistol = true, ExposedHammer = true, SteelMagazine = true },
		},
		parts = withArms({
			part("Frame", { 0.15, 0.22, 0.72 }, { 0, -0.02, 0.02 }),
			part("Barrel", { 0.085, 0.085, 0.62 }, { 0, 0.03, -0.61 }),
			part("Magazine", { 0.12, 0.3, 0.22 }, { 0, -0.24, -0.22 }),
			part("Grip", { 0.14, 0.4, 0.2 }, { 0, -0.31, 0.3 }),
		}, 0.28, 0.23),
	},
	-- A burst pistol with a ported block on its nose and a grip for the other hand.
	Trident9 = {
		hold = CFrame.new(0.42, -0.49, -1.12),
		adsHold = CFrame.new(0, -0.17, -1.05),
		muzzle = Vector3.new(0, 0, -0.52),
		look = { body = BLACK, furniture = TAN, extras = { SlideBrake = true, VerticalForegrip = true } },
		parts = withArms({
			part("Slide", { 0.17, 0.2, 0.82 }, { 0, 0, -0.01 }),
			part("Frame", { 0.16, 0.12, 0.76 }, { 0, -0.15, 0 }),
			part("Grip", { 0.15, 0.45, 0.24 }, { 0, -0.36, 0.26 }),
			part("Magazine", { 0.1, 0.5, 0.15 }, { 0, -0.44, 0.29 }),
		}, 0.26, -0.24, -0.26),
	},
}

return SPECS
