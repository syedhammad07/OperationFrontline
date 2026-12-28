--!strict
-- What an attachment does to a gun's plan before it is drawn: barrels grow,
-- shrink or thicken (and take the muzzle with them), stocks change kind, and
-- magazines change size. Things bolted on top of the plan (sights, muzzle
-- devices, grips) are drawn by GunDetail. Always returns a new plan.

local GunParts = require(script.Parent.GunParts)

local GunFit = {}

type ModelSpec = GunParts.ModelSpec
type PartSpec = GunParts.PartSpec
type Fitted = GunParts.Fitted
type Edit = (item: PartSpec) -> PartSpec?

-- How much of the barrel in front of the hand each one adds (or takes away).
local BARREL_REACH: { [string]: number } = {
	ShortBarrel = -0.45,
	SawnOff = -0.8,
	LongBarrel = 0.4,
	MatchBarrel = 0.22,
}
local BARREL_GIRTH: { [string]: number } = { HeavyBarrel = 1.35, MatchBarrel = 1.2 }
local LEAST_BARREL = 0.1 -- always this much showing in front of the handguard
local MOST_EXTRA = 0.5
local SHORT_SLIDE = 0.09 -- how much a pistol's short barrel takes off its slide
local CUT_STOCK = 0.4 -- what is left of a stock that is also the grip

local function resized(item: PartSpec, size: Vector3, offset: Vector3): PartSpec
	return { name = item.name, size = size, offset = offset }
end

-- Longer (or shorter) at the front; the back stays where it is.
local function reach(item: PartSpec, extra: number): PartSpec
	return resized(item, item.size + Vector3.new(0, 0, extra), item.offset - Vector3.new(0, 0, extra / 2))
end

-- Taller at the bottom; the top stays where it is.
local function drop(item: PartSpec, extra: number): PartSpec
	return resized(item, item.size + Vector3.new(0, extra, 0), item.offset - Vector3.new(0, extra / 2, 0))
end

local function edited(parts: { PartSpec }, edit: Edit): { PartSpec }
	local out = {}
	for _, item in parts do
		local result = edit(item)
		if result then
			table.insert(out, result)
		end
	end
	return out
end

local function front(item: PartSpec): number
	return item.offset.Z - item.size.Z / 2
end

-- A pistol's barrel is inside its slide: a short one trims the slide, a long
-- one sticks out of the front.
local function pistolBarrel(spec: ModelSpec, slide: PartSpec, fitted: Fitted): ({ PartSpec }, number)
	if fitted.ShortBarrel then
		return edited(spec.parts, function(item)
			return if item == slide then reach(item, -SHORT_SLIDE) else item
		end),
			SHORT_SLIDE
	elseif fitted.LongBarrel then
		local parts = table.clone(spec.parts)
		table.insert(parts, {
			name = "Barrel",
			size = Vector3.new(0.075, 0.075, 0.24),
			offset = Vector3.new(slide.offset.X, slide.offset.Y + 0.02, front(slide) - 0.08),
		})
		return parts, -0.2
	end
	return spec.parts, 0
end

-- The plan with its barrel changed, and how far back the muzzle moved.
local function withBarrel(spec: ModelSpec, fitted: Fitted): ({ PartSpec }, number)
	local change, girth = 0, 1
	for id, amount in BARREL_REACH do
		change = if fitted[id] then amount else change
	end
	for id, amount in BARREL_GIRTH do
		girth = if fitted[id] then amount else girth
	end
	local tube = GunParts.find(spec, "Barrel", "RightBarrel")
	if not tube then
		local slide = GunParts.find(spec, "Slide")
		if slide then
			return pistolBarrel(spec, slide, fitted)
		end
		return spec.parts, 0
	end
	if change == 0 and girth == 1 then
		return spec.parts, 0
	end
	local holder = GunParts.find(spec, "Handguard", "Pump", "Forend", "Cylinder", "Receiver", "Body")
	local showing = if holder then math.max(front(holder) - front(tube), LEAST_BARREL) else tube.size.Z
	local extra = math.clamp(showing * change, LEAST_BARREL - showing, MOST_EXTRA)
	local tip = front(tube) - extra
	local parts = edited(spec.parts, function(item)
		if string.find(item.name, "Barrel") then
			local longer = reach(item, extra)
			local s = longer.size
			return resized(longer, Vector3.new(s.X * girth, s.Y * girth, s.Z), longer.offset)
		elseif item.name == "Tube" and front(item) < tip + 0.06 then
			return reach(item, front(item) - (tip + 0.06)) -- never past the muzzle
		end
		return item
	end)
	return parts, -extra
end

local function withMagazine(parts: { PartSpec }, fitted: Fitted): { PartSpec }
	local wanted = fitted.ExtendedMag or fitted.DrumMag or fitted.FastMag or fitted.QuickPull
	if not wanted then
		return parts
	end
	return edited(parts, function(item)
		local s = item.size
		if item.name == "BeltBoxMagazine" and (fitted.ExtendedMag or fitted.DrumMag) then
			local deeper = drop(item, s.Y * 0.3)
			local width = if fitted.DrumMag then 1.5 else 1
			return resized(
				deeper,
				Vector3.new(s.X * width, deeper.size.Y, s.Z),
				deeper.offset - Vector3.new(s.X * (width - 1) / 2, 0, 0)
			)
		elseif item.name == "TopMagazine" and fitted.ExtendedMag then
			return resized(item, s + Vector3.new(0, 0, 0.22), item.offset + Vector3.new(0, 0, 0.11))
		elseif item.name == "DrumMagazine" and fitted.ExtendedMag then -- a deeper drum
			return resized(item, Vector3.new(s.X * 1.3, s.Y, s.Z), item.offset)
		elseif item.name == "PanMagazine" and fitted.ExtendedMag then -- a second layer of rounds
			return resized(item, s + Vector3.new(0.05, 0.02, 0.05), item.offset + Vector3.new(0, 0.01, 0))
		elseif item.name == "SideMagazine" and fitted.ExtendedMag then
			return resized(item, s + Vector3.new(0.2, 0, 0), item.offset - Vector3.new(0.1, 0, 0))
		elseif item.name == "HelicalMagazine" and fitted.ExtendedMag then
			return resized(item, s + Vector3.new(0.03, 0.03, 0.04), item.offset - Vector3.new(0, 0.015, 0))
		elseif item.name == "Tube" and fitted.ExtendedMag then
			return reach(item, 0.2)
		end
		return item
	end)
end

local function withStock(
	spec: ModelSpec,
	parts: { PartSpec },
	fitted: Fitted
): ({ PartSpec }, GunParts.Stock?)
	local kind = spec.look.stock
	if fitted.PistolStock then
		local grip = GunParts.find(spec, "Grip")
		local out = table.clone(parts)
		if grip then
			table.insert(out, {
				name = "Stock",
				size = Vector3.new(0.12, 0.26, 0.5),
				offset = Vector3.new(0, -0.14, grip.offset.Z + 0.42),
			})
		end
		return out, "Skeleton"
	elseif fitted.NoStock then
		local held = GunParts.find(spec, "Grip") ~= nil
		return edited(parts, function(item)
			if item.name ~= "Stock" then
				return item
			elseif held then
				return nil
			end
			local cut = item.size.Z * (1 - CUT_STOCK)
			return resized(
				item,
				item.size - Vector3.new(0, item.size.Y * 0.3, cut),
				item.offset + Vector3.new(0, item.size.Y * 0.08, -cut / 2)
			)
		end),
			kind
	elseif fitted.LightStock then
		if kind == "Wire" or kind == "Stub" then -- already the lightest: a smaller one
			return edited(parts, function(item)
				if item.name ~= "Stock" then
					return item
				end
				local s = item.size
				local shorter = if kind == "Wire" then s.Z * 0.3 else 0
				return resized(
					item,
					Vector3.new(s.X, s.Y * 0.75, s.Z - shorter),
					item.offset - Vector3.new(0, 0, shorter / 2)
				)
			end),
				kind
		end
		return parts, if kind == "Skeleton" then "Wire" else "Skeleton"
	end
	return parts, kind
end

function GunFit.apply(spec: ModelSpec, fitted: Fitted): ModelSpec
	if next(fitted) == nil then
		return spec
	end
	local parts, back = withBarrel(spec, fitted)
	parts = withMagazine(parts, fitted)
	local stocked, stock = withStock(spec, parts, fitted)
	local look = table.clone(spec.look)
	look.stock = stock
	if fitted.HeavyBarrel or fitted.MatchBarrel then
		local extras = table.clone(look.extras or {})
		extras.HeavyBarrel = true
		look.extras = extras
	end
	if fitted.LongBarrel and not GunParts.find(spec, "Barrel", "RightBarrel") then
		look.muzzle = "Bare"
	end
	return {
		hold = spec.hold,
		adsHold = spec.adsHold,
		muzzle = spec.muzzle + Vector3.new(0, 0, back),
		look = look,
		parts = stocked,
	}
end

return GunFit
