--!strict
-- The shape of a soldier's body. Roblox's plain R15 arms are a stud thick,
-- five times as wide as the rifle they carry, and hid most of it (KI-068). This
-- narrows the arms and legs around their bones. Lengths, joints and heights
-- stay as they are, so reach, animations and movement do not change, and every
-- soldier gets the same body, so hitboxes stay fair.

local SoldierBuild = {}

local DONE_ATTRIBUTE = "OF_Slim"
local ARM, HAND, LEG, FOOT = 0.6, 0.62, 0.8, 0.86 -- of the plain width

local WIDTHS: { [string]: number } = {}
for _, side in { "Left", "Right" } do
	WIDTHS[`{side}UpperArm`] = ARM
	WIDTHS[`{side}LowerArm`] = ARM * 0.92 -- a little taper towards the wrist
	WIDTHS[`{side}Hand`] = HAND
	WIDTHS[`{side}UpperLeg`] = LEG
	WIDTHS[`{side}LowerLeg`] = LEG * 0.94
	WIDTHS[`{side}Foot`] = FOOT
end

-- Roblox scales a character again as it enters the world, from the original
-- measurements it keeps beside each limb and joint; those must change too.
local function rescale(owner: Instance, name: string, scale: Vector3)
	local original = owner:FindFirstChild(name)
	if original and original:IsA("Vector3Value") then
		original.Value *= scale
	end
end

local function narrow(limb: BasePart, width: number)
	local scale = Vector3.new(width, 1, width)
	limb.Size *= scale
	rescale(limb, "OriginalSize", scale)
	-- The joints hang on these: moving them with the surface keeps the
	-- shoulder against the torso and the forearm under the upper arm.
	for _, child in limb:GetChildren() do
		if child:IsA("Attachment") then
			child.CFrame = child.CFrame.Rotation + child.Position * scale
			rescale(child, "OriginalPosition", scale)
		end
	end
end

-- Safe to call again on the same character.
function SoldierBuild.apply(character: Model)
	if character:GetAttribute(DONE_ATTRIBUTE) then
		return
	end
	character:SetAttribute(DONE_ATTRIBUTE, true)
	for name, width in WIDTHS do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			narrow(limb, width)
		end
	end
end

return SoldierBuild
