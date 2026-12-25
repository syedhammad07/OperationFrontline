-- Makes the shaped pieces guns are built from (assets/GunShapes.rbxm), with
-- Studio's solid modelling. Not part of the game. Run it in Studio's edit mode
-- after changing a shape: require(thisModule)(parentFolder), then save the
-- folder as assets/GunShapes.rbxm.
-- Every shape fills a 4 x 4 x 4 box exactly, so the game can stretch it to any
-- size. Length runs along z and -z is the muzzle end, as in GunParts.

local PI = math.pi
local V = Vector3.new

-- Solid modelling only works on parts that are in the place.
local bench = Instance.new("Folder")

local function make(shape: Enum.PartType, size: Vector3, at: CFrame): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = at
	part.Anchored = true
	part.Parent = bench
	return part
end
local function box(x, y, z, w, h, d, turn: CFrame?)
	return make(Enum.PartType.Block, V(w, h, d), CFrame.new(x, y, z) * (turn or CFrame.identity))
end
-- Cylinders along z, y or x.
local function rod(x, y, z, diameter, length)
	return make(
		Enum.PartType.Cylinder,
		V(length, diameter, diameter),
		CFrame.new(x, y, z) * CFrame.Angles(0, PI / 2, 0)
	)
end
local function across(x, y, z, diameter, length)
	return make(Enum.PartType.Cylinder, V(length, diameter, diameter), CFrame.new(x, y, z))
end
local function upright(x, y, z, diameter, length)
	return make(
		Enum.PartType.Cylinder,
		V(length, diameter, diameter),
		CFrame.new(x, y, z) * CFrame.Angles(0, 0, PI / 2)
	)
end

-- Cuts that take a 45 degree corner `c` wide off the four edges along one axis.
local function corners(axis: string, c: number, hx: number?, hy: number?): { Part }
	local cuts = {}
	local w = c * math.sqrt(2)
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			local u, v = a * (hx or 2), b * (hy or 2)
			if axis == "z" then
				table.insert(cuts, box(u, v, 0, w, w, 5, CFrame.Angles(0, 0, PI / 4)))
			elseif axis == "y" then
				table.insert(cuts, box(u, 0, v, w, 5, w, CFrame.Angles(0, PI / 4, 0)))
			else
				table.insert(cuts, box(0, u, v, 5, w, w, CFrame.Angles(PI / 4, 0, 0)))
			end
		end
	end
	return cuts
end
local function join(...: { Part }): { Part }
	local all = {}
	for _, list in { ... } do
		table.move(list, 1, #list, #all + 1, all)
	end
	return all
end

local SHAPES: { [string]: () -> ({ BasePart }, { BasePart }, { BasePart }?) } = {}

-- Bodies: cut corners along the length, and softer versions with cut ends.
SHAPES.Bevel = function()
	return { box(0, 0, 0, 4, 4, 4) }, corners("z", 0.9)
end
SHAPES.Soft = function()
	return { box(0, 0, 0, 4, 4, 4) }, join(corners("z", 0.5), corners("x", 0.3), corners("y", 0.3))
end
SHAPES.SoftLong = function() -- for long parts: the end cuts are thin so they stay in proportion
	return { box(0, 0, 0, 4, 4, 4) }, join(corners("z", 0.7), corners("x", 0.12), corners("y", 0.12))
end
SHAPES.Round = function() -- flat top and bottom, half round sides stretched to fit
	return { box(0, 0, 0, 4, 2, 4), rod(0, 0, 0, 4, 4) }, {}
end

-- Tubes.
SHAPES.Tube = function()
	return { rod(0, 0, 0, 4, 4) }, { rod(0, 0, 0, 3.3, 5) }
end
SHAPES.Ring = function() -- a scope ring or barrel band with a cut edge
	return { rod(0, 0, 0, 4, 2.6), rod(0, 0, 0, 3.8, 4) }, { rod(0, 0, 0, 3.1, 5) }
end
SHAPES.Grooved = function() -- grip rings all along a cylinder
	local cuts = {}
	for i = 0, 6 do
		local z = -1.71 + i * 0.57
		local ring = make(Enum.PartType.Block, V(5, 5, 0.26), CFrame.new(0, 0, z))
		table.insert(cuts, ring)
	end
	local solid, core = rod(0, 0, 0, 4, 4), rod(0, 0, 0, 3.6, 4)
	return { solid }, cuts, { core }
end
SHAPES.Knurl = function() -- a knob: grooves along its length
	local cuts = {}
	for i = 0, 11 do
		local turn = CFrame.Angles(0, 0, i * PI / 6)
		table.insert(cuts, make(Enum.PartType.Block, V(0.4, 0.5, 3.4), turn * CFrame.new(0, 2, 0)))
	end
	return { rod(0, 0, 0, 4, 4) }, cuts
end
SHAPES.Fluted = function()
	local cuts = {}
	for i = 0, 5 do
		local at = CFrame.Angles(0, 0, i * PI / 3 + PI / 6)
			* CFrame.new(0, 2.25, 0.1)
			* CFrame.Angles(0, PI / 2, 0)
		table.insert(cuts, make(Enum.PartType.Cylinder, V(3.4, 1.1, 1.1), at))
	end
	return { rod(0, 0, 0, 4, 4) }, cuts
end

-- Accessory rails, in three lengths so the teeth keep their size.
local function rail(teeth: number)
	return function()
		local cuts = {}
		local pitch = 4 / teeth
		for i = 1, teeth - 1 do
			table.insert(cuts, box(0, 1.35, -2 + i * pitch, 5, 2, pitch * 0.42))
		end
		for _, side in { -1, 1 } do -- narrower at the foot, cut corners above
			table.insert(cuts, box(side * 2, -1.35, 0, 1.4, 1.5, 5))
			table.insert(cuts, box(side * 2.05, 2.05, 0, 1.1, 1.1, 5, CFrame.Angles(0, 0, PI / 4)))
		end
		return { box(0, 0, 0, 4, 4, 4) }, cuts
	end
end
SHAPES.Rail4 = rail(4)
SHAPES.Rail8 = rail(8)
SHAPES.Rail14 = rail(14)

-- Handguards.
SHAPES.SlotGuard = function() -- eight sided and hollow, with long slots right through
	local cuts = join(corners("z", 1.15), { rod(0, 0, 0, 3.05, 5) })
	for i = 0, 3 do
		local z = -1.42 + i * 0.95
		table.insert(cuts, box(0, 0, z, 5, 0.62, 0.62))
		table.insert(cuts, across(0, 0, z - 0.31, 0.62, 5))
		table.insert(cuts, across(0, 0, z + 0.31, 0.62, 5))
		table.insert(cuts, box(0, -1.5, z, 0.62, 1.6, 0.8))
		for _, side in { -1, 1 } do
			local turn = CFrame.Angles(0, 0, side * PI / 4)
			table.insert(cuts, make(Enum.PartType.Block, V(0.5, 2, 0.7), turn * CFrame.new(0, 1.9, z)))
		end
	end
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.HoleTube = function() -- a round jacket drilled all the way
	local cuts = { rod(0, 0, 0, 3.3, 5) }
	for i = 0, 2 do
		local z = -1.2 + i * 1.2
		for k = 0, 2 do
			local at = CFrame.Angles(0, 0, k * PI / 3) * CFrame.new(0, 0, z + (k % 2) * 0.5 - 0.25)
			table.insert(cuts, make(Enum.PartType.Cylinder, V(5, 0.8, 0.8), at))
		end
	end
	return { rod(0, 0, 0, 4, 4) }, cuts
end
SHAPES.Forend = function() -- a wooden or moulded fore-end: round below, finger groove, tapered nose
	local cuts = join(corners("z", 0.45), {
		box(0, -2.4, -2.1, 5, 1.6, 2.4, CFrame.Angles(0.5, 0, 0)),
	})
	for _, side in { -1, 1 } do
		table.insert(cuts, rod(side * 2.1, 0.55, 0.3, 0.75, 3))
		table.insert(cuts, box(side * 2.35, -2.35, 0, 2.6, 2.6, 5, CFrame.Angles(0, 0, PI / 4)))
	end
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end

-- Pistol grips: finger swells in front, a curved back, a flared foot.
SHAPES.Grip = function()
	local cuts = join(corners("y", 0.75), {
		box(0, 1.5, 2.55, 5, 2.4, 1.8, CFrame.Angles(-0.42, 0, 0)),
	})
	for _, y in { 1.05, 0.0, -1.05 } do
		table.insert(cuts, across(0, y, -2.32, 1.15, 5))
	end
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.GripPlate = function() -- a chequered side panel
	local cuts = corners("x", 0.7)
	for i = -2, 2 do
		for _, lean in { 0.7, -0.7 } do
			table.insert(cuts, box(0, 0, i * 1.1, 5, 9, 0.2, CFrame.Angles(lean, 0, 0)))
		end
	end
	local core = box(0, 0, 0, 3.4, 3.4, 3.4)
	return { box(0, 0, 0, 4, 4, 4) }, cuts, { core }
end
SHAPES.Guard = function() -- a trigger guard loop
	return { box(0, 0, 0, 4, 4, 4) },
		join(corners("x", 0.9), { box(0, 0.75, 0, 5, 4.6, 3.1), box(0, -0.2, 0, 5, 2.7, 3.3) })
end
SHAPES.Trigger = function()
	return { across(0, 0, 0.0, 4, 4) }, { across(0, 0, -1.6, 3.9, 5) }, {
		box(0, 1.4, 0.9, 4, 1.2, 2.2),
		box(0, 0, 0.2, 0.2, 4, 0.2),
	}
end

-- Magazines.
SHAPES.Magazine = function() -- straight: pressed ribs and a thick lip
	local cuts = join(corners("y", 0.35))
	for _, side in { -1, 1 } do
		for _, z in { -1.05, 0.0, 1.05 } do
			table.insert(cuts, box(side * 2.05, -0.35, z, 0.55, 3, 0.55))
		end
	end
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.CurvedMagazine = function() -- a slice of a ring, ribbed along the curve
	-- Centre of the curve lies in front (-z) and level with the lips.
	local centre, outer, inner = -7.1, 8.9, 6.55
	local cuts = { across(0, 2, centre, inner * 2, 6) }
	for _, side in { -1, 1 } do
		for _, r in { 7.15, 7.75, 8.35 } do
			local thin = 0.13
			local groove = across(side * 2.05, 2, centre, (r + thin) * 2, 0.5):SubtractAsync({
				across(side * 2.05, 2, centre, (r - thin) * 2, 1),
			})
			table.insert(cuts, groove :: any)
		end
	end
	-- Only the part between the lips and the foot is kept.
	table.insert(cuts, box(0, 7, 0, 30, 10, 40))
	table.insert(cuts, box(0, -7, 0, 30, 10, 40))
	return { across(0, 2, centre, outer * 2, 4) }, cuts
end

-- Stocks, seen from the side: -z meets the receiver, +z the shoulder.
SHAPES.StockSolid = function() -- the comb runs straight, the toe line rises to a slim wrist
	local cuts = join(corners("z", 0.55), {
		box(0, -2.75, -2.2, 5, 3.4, 5.2, CFrame.Angles(0.42, 0, 0)),
	})
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.StockSlide = function() -- a carbine stock: cheek tube on top, a triangle below with a window
	local cuts = join({
		box(0, -2.5, -2.3, 5, 3.6, 4.6, CFrame.Angles(0.72, 0, 0)),
		box(0, -0.35, 0.75, 5, 0.75, 1.5),
		across(0, -0.35, 0.0, 0.75, 5),
		across(0, -0.35, 1.45, 0.75, 5),
	})
	for _, side in { -1, 1 } do
		table.insert(cuts, box(side * 2.1, -1.4, 0, 1.6, 2.6, 5))
		table.insert(cuts, box(side * 2, 2, 0, 1, 1, 5, CFrame.Angles(0, 0, PI / 4)))
	end
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.StockFrame = function() -- an open frame
	local cuts = join(corners("z", 0.35), {
		box(0, -2.9, -1.9, 5, 3.4, 5.6, CFrame.Angles(0.5, 0, 0)),
	})
	local hole = box(0, 0.05, 0.35, 5, 1.9, 2.3):SubtractAsync({
		box(0, -1.35, -1, 6, 2, 4, CFrame.Angles(0.5, 0, 0)),
	})
	table.insert(cuts, hole :: any)
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.StockThumb = function() -- one piece with a thumb hole behind the grip
	local cuts = join(corners("z", 0.5), {
		across(0, -0.2, -1.05, 1.5, 5),
		box(0, -0.2, -0.55, 5, 1.5, 1),
		across(0, -0.2, -0.05, 1.5, 5),
		box(0, -2.6, 0.2, 5, 1.6, 2.2, CFrame.Angles(0.12, 0, 0)),
	})
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.Pad = function() -- a rubber butt pad: rounded, with a grooved face
	local cuts = join(corners("z", 0.8), {})
	for i = -3, 3 do
		table.insert(cuts, box(0, i * 0.52, 2, 5, 0.2, 0.9))
	end
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end

-- Muzzles.
SHAPES.Birdcage = function()
	local cuts = { rod(0, 0, 0, 2.1, 5) }
	for i = 0, 2 do
		table.insert(
			cuts,
			make(
				Enum.PartType.Block,
				V(0.62, 5, 2.3),
				CFrame.Angles(0, 0, i * PI / 3) * CFrame.new(0, 0, -0.55)
			)
		)
	end
	return { rod(0, 0, 0, 4, 4) }, cuts
end
SHAPES.Brake = function() -- side ports, bored through
	local cuts = join(corners("z", 0.9), { rod(0, 0, 0, 1.7, 5) })
	for _, z in { -1.1, 0.05, 1.2 } do
		table.insert(cuts, box(0, 0, z, 5, 2.3, 0.6, CFrame.Angles(0, 0, 0)))
	end
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.Bored = function() -- a plain can or barrel end with a hole down it
	return { rod(0, 0, 0, 4, 3.4), rod(0, 0, 0, 3.6, 4) }, { rod(0, 0, -1.2, 1.5, 2.4) }
end

-- Pistols.
SHAPES.Slide = function() -- slab sides, a flat top, slanted grip cuts at the back and front
	local cuts = join({}, {})
	for _, side in { -1, 1 } do
		table.insert(cuts, box(side * 2.05, 2.05, 0, 1.3, 1.3, 5, CFrame.Angles(0, 0, PI / 4)))
		for i = 0, 5 do
			table.insert(
				cuts,
				box(side * 2, -0.1, 0.95 + i * 0.16, 0.35, 3.2, 0.075, CFrame.Angles(-0.16, 0, 0))
			)
		end
		for i = 0, 3 do
			table.insert(
				cuts,
				box(side * 2, -0.1, -1.72 + i * 0.16, 0.35, 3.2, 0.075, CFrame.Angles(-0.16, 0, 0))
			)
		end
	end
	table.insert(cuts, box(1.2, 1.1, -0.35, 2, 1.9, 0.75)) -- the ejection port
	return { box(0, 0, 0, 4, 4, 4) }, cuts
end
SHAPES.Drum = function() -- a revolver's cylinder: flutes outside, six chambers
	local cuts = {}
	for i = 0, 5 do
		local a = i * PI / 3
		table.insert(cuts, rod(math.sin(a) * 1.25, math.cos(a) * 1.25, 0, 0.75, 5))
		table.insert(cuts, rod(math.sin(a + PI / 6) * 2.2, math.cos(a + PI / 6) * 2.2, -0.9, 0.95, 2.6))
	end
	return { rod(0, 0, 0, 4, 4) }, cuts
end

-- Sights.
SHAPES.Window = function() -- a sight housing: rounded frame around a clear view
	return { box(0, 0, 0, 4, 4, 4) }, join(corners("z", 0.7), { box(0, 0.05, 0, 3.2, 3.1, 5) })
end

local function build(name: string, recipe): BasePart
	local adds, cuts, extra = recipe()
	local solid: any = adds[1]
	if #adds > 1 then
		table.remove(adds, 1)
		solid = solid:UnionAsync(adds)
		solid.Parent = bench
	end
	if #cuts > 0 then
		solid = solid:SubtractAsync(cuts)
		solid.Parent = bench
	end
	if extra then
		solid = solid:UnionAsync(extra)
		solid.Parent = bench
	end
	return solid
end

return function(parent: Instance): string
	local report = {}
	bench.Parent = workspace
	for name, recipe in SHAPES do
		local ok, solid = pcall(build, name, recipe)
		if not ok then
			table.insert(report, `{name} FAILED {solid}`)
			continue
		end
		-- A solid keeps the turn of its first part; cutting it out of an upright
		-- box makes every one upright.
		solid = box(0, 0, 0, 9, 9, 9):IntersectAsync({ solid })
		solid.Name = name
		solid.UsePartColor = true
		solid.SmoothingAngle = 40
		solid.RenderFidelity = Enum.RenderFidelity.Precise
		solid.CollisionFidelity = Enum.CollisionFidelity.Box
		solid.Anchored = true
		solid.CanCollide = false
		local size = solid.Size
		table.insert(
			report,
			`{name} {math.round(size.X * 100) / 100} {math.round(size.Y * 100) / 100} {math.round(
				size.Z * 100
			) / 100} tris {solid.TriangleCount}`
		)
		solid.CFrame = CFrame.identity
		solid.Parent = parent
		bench:ClearAllChildren()
		task.wait()
	end
	bench:Destroy()
	table.sort(report)
	return table.concat(report, "\n")
end
