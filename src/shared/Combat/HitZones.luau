--!strict
-- Maps R15 body part names to damage zones (GDD, Mechanics > Damage).
-- Anything not listed as head or torso counts as a limb.

local Damage = require("./Damage")

local HitZones = {}

local ZONES = table.freeze({
	Head = "Head",
	UpperTorso = "Torso",
	LowerTorso = "Stomach",
	HumanoidRootPart = "Torso",
	Torso = "Torso", -- R6 rigs, in case one appears
} :: { [string]: Damage.HitZone })

local DOWNGRADE: { [Damage.HitZone]: Damage.HitZone } =
	{ Head = "Torso", Torso = "Limb", Stomach = "Limb", Limb = "Limb" }
local HEIGHT_TOLERANCE = 0.35 -- studs above or below the claimed part

function HitZones.forPartName(name: string): Damage.HitZone
	return ZONES[name] or "Limb"
end

-- The zone the server credits (review H3). The client names the part it hit;
-- if the hit's height above the target's rewound root does not fall within
-- that part (plus a tolerance), the claim drops one zone. Never upgrades.
-- hitLocal = hit position minus root; partOffset = part centre minus root.
function HitZones.resolve(
	partName: string,
	hitLocal: Vector3,
	partOffset: Vector3,
	partSize: Vector3
): Damage.HitZone
	local zone = HitZones.forPartName(partName)
	local half = partSize.Y / 2 + HEIGHT_TOLERANCE
	if math.abs(hitLocal.Y - partOffset.Y) <= half then
		return zone
	end
	return DOWNGRADE[zone]
end

return HitZones
