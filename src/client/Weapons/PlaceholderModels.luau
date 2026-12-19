--!strict
-- Grey-box first-person models built from plain blocks: no meshes, textures or
-- outside assets. Real models replace these in M4. Offsets are in studs,
-- relative to where the weapon is held (x right, y up, -z forward).

local PlaceholderModels = {}

export type PartSpec = {
	name: string,
	size: Vector3,
	offset: Vector3,
	color: Color3,
}

export type ModelSpec = {
	hold: CFrame, -- position relative to the camera when at rest
	adsHold: CFrame, -- position when aiming: the sight's top sits on the screen centre
	muzzle: Vector3, -- barrel tip, relative to the weapon (for flash and tracers)
	parts: { PartSpec },
}

local METAL = Color3.fromRGB(45, 47, 50)
local POLYMER = Color3.fromRGB(70, 66, 58)
local SLEEVE = Color3.fromRGB(85, 92, 80)
local GLOVE = Color3.fromRGB(35, 35, 35)

local function part(name: string, size: Vector3, offset: Vector3, color: Color3): PartSpec
	return { name = name, size = size, offset = offset, color = color }
end

local function withArms(parts: { PartSpec }, gripZ: number, supportZ: number): { PartSpec }
	local all = table.clone(parts)
	table.insert(
		all,
		part("RightArm", Vector3.new(0.35, 0.35, 1.6), Vector3.new(0.15, -0.35, gripZ + 0.8), SLEEVE)
	)
	table.insert(all, part("RightHand", Vector3.new(0.3, 0.3, 0.3), Vector3.new(0, -0.25, gripZ), GLOVE))
	table.insert(
		all,
		part("LeftArm", Vector3.new(0.35, 0.35, 1.8), Vector3.new(-0.45, -0.35, supportZ + 0.9), SLEEVE)
	)
	table.insert(all, part("LeftHand", Vector3.new(0.3, 0.3, 0.3), Vector3.new(-0.05, -0.2, supportZ), GLOVE))
	return all
end

local SPECS: { [string]: ModelSpec } = {
	WardenM5 = {
		hold = CFrame.new(0.55, -0.6, -1.4),
		adsHold = CFrame.new(0, -0.27, -1.1), -- sight top is 0.27 above the receiver centre
		muzzle = Vector3.new(0, 0.05, -1.55),
		parts = withArms({
			part("Receiver", Vector3.new(0.22, 0.32, 1.4), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.09, 0.09, 0.9), Vector3.new(0, 0.05, -1.1), METAL),
			part("Handguard", Vector3.new(0.2, 0.22, 0.7), Vector3.new(0, 0, -0.75), POLYMER),
			part("Magazine", Vector3.new(0.16, 0.5, 0.28), Vector3.new(0, -0.38, -0.2), POLYMER),
			part("Grip", Vector3.new(0.16, 0.38, 0.2), Vector3.new(0, -0.3, 0.35), POLYMER),
			part("Stock", Vector3.new(0.18, 0.28, 0.6), Vector3.new(0, -0.05, 0.95), POLYMER),
			part("Sight", Vector3.new(0.08, 0.1, 0.25), Vector3.new(0, 0.22, -0.1), METAL),
		}, 0.35, -0.75),
	},
	Vexa9 = {
		hold = CFrame.new(0.5, -0.55, -1.25),
		adsHold = CFrame.new(0, -0.24, -1.0),
		muzzle = Vector3.new(0, 0.04, -1.0),
		parts = withArms({
			part("Receiver", Vector3.new(0.2, 0.3, 1.0), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.08, 0.08, 0.4), Vector3.new(0, 0.04, -0.7), METAL),
			part("Magazine", Vector3.new(0.12, 0.55, 0.18), Vector3.new(0, -0.4, -0.15), POLYMER),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.28, 0.25), POLYMER),
			part("Stock", Vector3.new(0.1, 0.22, 0.55), Vector3.new(0, -0.02, 0.75), METAL),
			part("Sight", Vector3.new(0.07, 0.09, 0.2), Vector3.new(0, 0.19, -0.05), METAL),
		}, 0.25, -0.5),
	},
	HammerLMG = {
		hold = CFrame.new(0.6, -0.68, -1.5),
		adsHold = CFrame.new(0, -0.32, -1.2),
		muzzle = Vector3.new(0, 0.05, -2.0),
		parts = withArms({
			part("Receiver", Vector3.new(0.28, 0.38, 1.6), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.12, 0.12, 1.1), Vector3.new(0, 0.05, -1.35), METAL),
			part("BoxMagazine", Vector3.new(0.35, 0.4, 0.4), Vector3.new(-0.05, -0.4, -0.1), POLYMER),
			part("Grip", Vector3.new(0.16, 0.38, 0.2), Vector3.new(0, -0.32, 0.4), POLYMER),
			part("Stock", Vector3.new(0.2, 0.32, 0.65), Vector3.new(0, -0.05, 1.05), POLYMER),
			part("Bipod", Vector3.new(0.3, 0.1, 0.1), Vector3.new(0, -0.15, -1.3), METAL),
			part("Sight", Vector3.new(0.08, 0.12, 0.3), Vector3.new(0, 0.26, -0.1), METAL),
		}, 0.4, -0.9),
	},
	Halberd338 = {
		hold = CFrame.new(0.55, -0.62, -1.5),
		adsHold = CFrame.new(0, -0.38, -0.9), -- eye behind the scope block
		muzzle = Vector3.new(0, 0.04, -2.2),
		parts = withArms({
			part("Receiver", Vector3.new(0.2, 0.28, 1.5), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.09, 0.09, 1.4), Vector3.new(0, 0.04, -1.45), METAL),
			part("Scope", Vector3.new(0.16, 0.16, 0.9), Vector3.new(0, 0.3, -0.15), METAL),
			part("Bolt", Vector3.new(0.18, 0.06, 0.06), Vector3.new(0.15, 0.08, 0.2), METAL),
			part("Grip", Vector3.new(0.15, 0.35, 0.2), Vector3.new(0, -0.27, 0.4), POLYMER),
			part("Stock", Vector3.new(0.18, 0.32, 0.75), Vector3.new(0, -0.08, 1.05), POLYMER),
			part("Magazine", Vector3.new(0.14, 0.22, 0.25), Vector3.new(0, -0.22, -0.15), METAL),
		}, 0.4, -0.85),
	},
	Breaker12 = {
		hold = CFrame.new(0.55, -0.62, -1.4),
		adsHold = CFrame.new(0, -0.22, -1.1),
		muzzle = Vector3.new(0, 0.06, -1.7),
		parts = withArms({
			part("Receiver", Vector3.new(0.22, 0.3, 1.0), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.12, 0.12, 1.2), Vector3.new(0, 0.06, -1.1), METAL),
			part("Tube", Vector3.new(0.1, 0.1, 1.0), Vector3.new(0, -0.08, -1.0), METAL),
			part("Pump", Vector3.new(0.18, 0.18, 0.4), Vector3.new(0, -0.08, -0.85), POLYMER),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.28, 0.35), POLYMER),
			part("Stock", Vector3.new(0.18, 0.3, 0.65), Vector3.new(0, -0.06, 0.85), POLYMER),
			part("Bead", Vector3.new(0.04, 0.04, 0.04), Vector3.new(0, 0.15, -1.6), METAL),
		}, 0.35, -0.85),
	},
	P9Service = {
		hold = CFrame.new(0.45, -0.55, -1.2),
		adsHold = CFrame.new(0, -0.16, -1.15), -- front sight top is 0.16 above the slide centre
		muzzle = Vector3.new(0, 0, -0.4),
		parts = withArms({
			part("Slide", Vector3.new(0.16, 0.2, 0.75), Vector3.zero, METAL),
			part("Frame", Vector3.new(0.15, 0.12, 0.6), Vector3.new(0, -0.15, 0.03), POLYMER),
			part("Grip", Vector3.new(0.15, 0.45, 0.24), Vector3.new(0, -0.35, 0.25), POLYMER),
			part("FrontSight", Vector3.new(0.04, 0.06, 0.04), Vector3.new(0, 0.13, -0.33), METAL),
		}, 0.25, 0.2),
	},
	KR7 = {
		hold = CFrame.new(0.55, -0.62, -1.4),
		adsHold = CFrame.new(0, -0.28, -1.1),
		muzzle = Vector3.new(0, 0.05, -1.6),
		parts = withArms({
			part("Receiver", Vector3.new(0.22, 0.34, 1.3), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.1, 0.1, 0.95), Vector3.new(0, 0.05, -1.1), METAL),
			part("Handguard", Vector3.new(0.22, 0.2, 0.6), Vector3.new(0, 0, -0.7), POLYMER),
			part("CurvedMagazine", Vector3.new(0.16, 0.55, 0.3), Vector3.new(0, -0.4, -0.25), METAL),
			part("Grip", Vector3.new(0.16, 0.38, 0.2), Vector3.new(0, -0.3, 0.35), POLYMER),
			part("Stock", Vector3.new(0.16, 0.3, 0.65), Vector3.new(0, -0.06, 0.95), POLYMER),
			part("Sight", Vector3.new(0.08, 0.11, 0.2), Vector3.new(0, 0.23, -0.15), METAL),
		}, 0.35, -0.7),
	},
	RidgebackBR = {
		hold = CFrame.new(0.55, -0.6, -1.4),
		adsHold = CFrame.new(0, -0.3, -1.1),
		muzzle = Vector3.new(0, 0.05, -1.7),
		parts = withArms({
			part("Receiver", Vector3.new(0.22, 0.32, 1.45), Vector3.zero, POLYMER),
			part("Barrel", Vector3.new(0.09, 0.09, 1.0), Vector3.new(0, 0.05, -1.2), METAL),
			part("Handguard", Vector3.new(0.21, 0.22, 0.75), Vector3.new(0, 0, -0.8), POLYMER),
			part("Magazine", Vector3.new(0.15, 0.42, 0.26), Vector3.new(0, -0.34, -0.2), POLYMER),
			part("Grip", Vector3.new(0.16, 0.38, 0.2), Vector3.new(0, -0.3, 0.35), POLYMER),
			part("Stock", Vector3.new(0.18, 0.3, 0.6), Vector3.new(0, -0.04, 0.95), POLYMER),
			part("Sight", Vector3.new(0.1, 0.14, 0.3), Vector3.new(0, 0.25, -0.1), METAL),
		}, 0.35, -0.8),
	},
	Kestrel45 = {
		hold = CFrame.new(0.5, -0.56, -1.25),
		adsHold = CFrame.new(0, -0.25, -1.0),
		muzzle = Vector3.new(0, 0.04, -1.1),
		parts = withArms({
			part("Receiver", Vector3.new(0.22, 0.32, 1.05), Vector3.zero, POLYMER),
			part("Barrel", Vector3.new(0.09, 0.09, 0.45), Vector3.new(0, 0.04, -0.75), METAL),
			part("Magazine", Vector3.new(0.13, 0.48, 0.2), Vector3.new(0, -0.37, -0.1), POLYMER),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.28, 0.28), POLYMER),
			part("Stock", Vector3.new(0.14, 0.26, 0.55), Vector3.new(0, -0.03, 0.78), POLYMER),
			part("Sight", Vector3.new(0.07, 0.09, 0.2), Vector3.new(0, 0.2, -0.05), METAL),
		}, 0.28, -0.5),
	},
	Marshal14 = {
		hold = CFrame.new(0.55, -0.62, -1.5),
		adsHold = CFrame.new(0, -0.36, -0.95),
		muzzle = Vector3.new(0, 0.04, -2.0),
		parts = withArms({
			part("Receiver", Vector3.new(0.2, 0.3, 1.4), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.09, 0.09, 1.2), Vector3.new(0, 0.04, -1.3), METAL),
			part("Scope", Vector3.new(0.14, 0.14, 0.7), Vector3.new(0, 0.28, -0.1), METAL),
			part("Magazine", Vector3.new(0.14, 0.32, 0.24), Vector3.new(0, -0.3, -0.15), METAL),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.28, 0.4), POLYMER),
			part("Stock", Vector3.new(0.18, 0.32, 0.7), Vector3.new(0, -0.07, 1.0), POLYMER),
		}, 0.4, -0.85),
	},
	Raptor12 = {
		hold = CFrame.new(0.55, -0.62, -1.4),
		adsHold = CFrame.new(0, -0.24, -1.1),
		muzzle = Vector3.new(0, 0.06, -1.6),
		parts = withArms({
			part("Receiver", Vector3.new(0.24, 0.32, 1.1), Vector3.zero, POLYMER),
			part("Barrel", Vector3.new(0.12, 0.12, 1.05), Vector3.new(0, 0.06, -1.05), METAL),
			part("BoxMagazine", Vector3.new(0.18, 0.4, 0.32), Vector3.new(0, -0.34, -0.15), POLYMER),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.28, 0.35), POLYMER),
			part("Stock", Vector3.new(0.18, 0.3, 0.6), Vector3.new(0, -0.06, 0.85), POLYMER),
			part("Rail", Vector3.new(0.08, 0.06, 0.5), Vector3.new(0, 0.19, -0.05), METAL),
		}, 0.35, -0.8),
	},
	Mag44 = {
		hold = CFrame.new(0.45, -0.55, -1.2),
		adsHold = CFrame.new(0, -0.17, -1.15),
		muzzle = Vector3.new(0, 0.02, -0.55),
		parts = withArms({
			part("Barrel", Vector3.new(0.12, 0.14, 0.6), Vector3.new(0, 0.02, -0.25), METAL),
			part("Cylinder", Vector3.new(0.2, 0.2, 0.25), Vector3.new(0, -0.02, 0.1), METAL),
			part("Frame", Vector3.new(0.14, 0.16, 0.3), Vector3.new(0, -0.05, 0.25), METAL),
			part("Grip", Vector3.new(0.15, 0.42, 0.22), Vector3.new(0, -0.32, 0.35), POLYMER),
			part("FrontSight", Vector3.new(0.04, 0.06, 0.04), Vector3.new(0, 0.12, -0.5), METAL),
		}, 0.3, 0.25),
	},
	-- M5 additions
	CorsairC8 = {
		hold = CFrame.new(0.52, -0.58, -1.3),
		adsHold = CFrame.new(0, -0.26, -1.05),
		muzzle = Vector3.new(0, 0.05, -1.3),
		parts = withArms({
			part("Receiver", Vector3.new(0.21, 0.3, 1.2), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.09, 0.09, 0.6), Vector3.new(0, 0.05, -0.95), METAL),
			part("Handguard", Vector3.new(0.2, 0.2, 0.5), Vector3.new(0, 0, -0.65), POLYMER),
			part("Magazine", Vector3.new(0.15, 0.48, 0.26), Vector3.new(0, -0.36, -0.2), POLYMER),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.28, 0.32), POLYMER),
			part("Stock", Vector3.new(0.14, 0.26, 0.5), Vector3.new(0, -0.04, 0.85), POLYMER),
			part("Sight", Vector3.new(0.08, 0.1, 0.22), Vector3.new(0, 0.21, -0.1), METAL),
		}, 0.32, -0.6),
	},
	HornetMP = {
		hold = CFrame.new(0.45, -0.55, -1.2),
		adsHold = CFrame.new(0, -0.17, -1.1),
		muzzle = Vector3.new(0, 0, -0.45),
		parts = withArms({
			part("Slide", Vector3.new(0.17, 0.22, 0.8), Vector3.zero, METAL),
			part("Frame", Vector3.new(0.16, 0.12, 0.65), Vector3.new(0, -0.15, 0.03), POLYMER),
			part("Grip", Vector3.new(0.15, 0.45, 0.24), Vector3.new(0, -0.35, 0.25), POLYMER),
			part("LongMagazine", Vector3.new(0.11, 0.35, 0.18), Vector3.new(0, -0.7, 0.25), METAL),
			part("FrontSight", Vector3.new(0.04, 0.06, 0.04), Vector3.new(0, 0.14, -0.36), METAL),
		}, 0.25, 0.2),
	},
	WispPDW = {
		hold = CFrame.new(0.5, -0.56, -1.25),
		adsHold = CFrame.new(0, -0.25, -1.0),
		muzzle = Vector3.new(0, 0.04, -1.05),
		parts = withArms({
			part("Receiver", Vector3.new(0.24, 0.3, 1.0), Vector3.zero, POLYMER),
			part("Barrel", Vector3.new(0.08, 0.08, 0.4), Vector3.new(0, 0.04, -0.7), METAL),
			part("TopMagazine", Vector3.new(0.16, 0.08, 0.8), Vector3.new(0, 0.19, 0.05), POLYMER),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.28, 0.2), POLYMER),
			part("Stock", Vector3.new(0.18, 0.28, 0.4), Vector3.new(0, -0.03, 0.7), POLYMER),
			part("Sight", Vector3.new(0.07, 0.09, 0.15), Vector3.new(0, 0.28, -0.25), METAL),
		}, 0.22, -0.45),
	},
	Twinbore10 = {
		hold = CFrame.new(0.55, -0.62, -1.4),
		adsHold = CFrame.new(0, -0.2, -1.1),
		muzzle = Vector3.new(0, 0.06, -1.65),
		parts = withArms({
			part("Receiver", Vector3.new(0.24, 0.26, 0.6), Vector3.zero, METAL),
			part("LeftBarrel", Vector3.new(0.1, 0.1, 1.2), Vector3.new(-0.055, 0.06, -0.9), METAL),
			part("RightBarrel", Vector3.new(0.1, 0.1, 1.2), Vector3.new(0.055, 0.06, -0.9), METAL),
			part("Forend", Vector3.new(0.2, 0.12, 0.5), Vector3.new(0, -0.06, -0.7), POLYMER),
			part("Grip", Vector3.new(0.15, 0.34, 0.2), Vector3.new(0, -0.24, 0.3), POLYMER),
			part("Stock", Vector3.new(0.18, 0.3, 0.75), Vector3.new(0, -0.08, 0.75), POLYMER),
			part("Bead", Vector3.new(0.04, 0.04, 0.04), Vector3.new(0, 0.14, -1.45), METAL),
		}, 0.3, -0.7),
	},
	Drover44 = {
		hold = CFrame.new(0.55, -0.6, -1.45),
		adsHold = CFrame.new(0, -0.2, -1.1),
		muzzle = Vector3.new(0, 0.05, -1.75),
		parts = withArms({
			part("Receiver", Vector3.new(0.2, 0.28, 0.8), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.09, 0.09, 1.3), Vector3.new(0, 0.05, -1.05), METAL),
			part("Tube", Vector3.new(0.08, 0.08, 1.1), Vector3.new(0, -0.05, -0.95), METAL),
			part("Lever", Vector3.new(0.05, 0.22, 0.3), Vector3.new(0, -0.24, 0.15), METAL),
			part("Forend", Vector3.new(0.18, 0.14, 0.5), Vector3.new(0, -0.04, -0.65), POLYMER),
			part("Stock", Vector3.new(0.18, 0.32, 0.8), Vector3.new(0, -0.1, 0.75), POLYMER),
			part("FrontSight", Vector3.new(0.04, 0.06, 0.04), Vector3.new(0, 0.13, -1.65), METAL),
		}, 0.3, -0.7),
	},
	Tribune762 = {
		hold = CFrame.new(0.57, -0.64, -1.45),
		adsHold = CFrame.new(0, -0.3, -1.1),
		muzzle = Vector3.new(0, 0.05, -1.8),
		parts = withArms({
			part("Receiver", Vector3.new(0.24, 0.36, 1.5), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.11, 0.11, 1.0), Vector3.new(0, 0.05, -1.3), METAL),
			part("Handguard", Vector3.new(0.24, 0.24, 0.8), Vector3.new(0, 0, -0.85), POLYMER),
			part("Magazine", Vector3.new(0.17, 0.42, 0.3), Vector3.new(0, -0.36, -0.2), METAL),
			part("Grip", Vector3.new(0.16, 0.38, 0.2), Vector3.new(0, -0.3, 0.38), POLYMER),
			part("Stock", Vector3.new(0.18, 0.32, 0.7), Vector3.new(0, -0.06, 1.05), POLYMER),
			part("Sight", Vector3.new(0.09, 0.12, 0.24), Vector3.new(0, 0.25, -0.1), METAL),
		}, 0.38, -0.85),
	},
	KiteB9 = {
		hold = CFrame.new(0.52, -0.58, -1.3),
		adsHold = CFrame.new(0, -0.3, -0.95),
		muzzle = Vector3.new(0, 0.05, -1.45),
		parts = withArms({
			part("Body", Vector3.new(0.24, 0.34, 1.6), Vector3.new(0, 0, 0.1), POLYMER),
			part("Barrel", Vector3.new(0.09, 0.09, 0.6), Vector3.new(0, 0.05, -1.05), METAL),
			part("Magazine", Vector3.new(0.15, 0.42, 0.26), Vector3.new(0, -0.36, 0.6), POLYMER),
			part("Grip", Vector3.new(0.15, 0.36, 0.2), Vector3.new(0, -0.3, -0.2), POLYMER),
			part("CarryOptic", Vector3.new(0.12, 0.14, 0.4), Vector3.new(0, 0.25, -0.1), METAL),
		}, -0.2, -0.75),
	},
	Bastion50 = {
		hold = CFrame.new(0.6, -0.7, -1.55),
		adsHold = CFrame.new(0, -0.42, -0.9),
		muzzle = Vector3.new(0, 0.05, -2.5),
		parts = withArms({
			part("Receiver", Vector3.new(0.28, 0.36, 1.6), Vector3.zero, METAL),
			part("Barrel", Vector3.new(0.14, 0.14, 1.5), Vector3.new(0, 0.05, -1.55), METAL),
			part("MuzzleBrake", Vector3.new(0.22, 0.18, 0.25), Vector3.new(0, 0.05, -2.35), METAL),
			part("Scope", Vector3.new(0.18, 0.18, 0.95), Vector3.new(0, 0.34, -0.15), METAL),
			part("Magazine", Vector3.new(0.2, 0.38, 0.32), Vector3.new(0, -0.36, -0.1), METAL),
			part("Grip", Vector3.new(0.16, 0.38, 0.2), Vector3.new(0, -0.3, 0.45), POLYMER),
			part("Stock", Vector3.new(0.2, 0.36, 0.8), Vector3.new(0, -0.08, 1.15), POLYMER),
		}, 0.45, -0.95),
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
