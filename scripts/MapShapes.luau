--!nocheck
-- Cuts the shaped pieces the maps are finished with: window frames with
-- glazing bars, panelled doors, roll-up shutters, louvres, cornices, air
-- conditioners and street lanterns. Run in Studio's edit mode and save the
-- folder it fills as assets/MapShapes.rbxm:
--   require(MapShapes)(Instance.new("Folder"))
-- Every shape fills a 4 x 4 x 4 box and looks the same from the front and the
-- back, so MapKit can stretch it over the part it replaces: x is the width, y
-- the height and z the depth out of the wall. All made here with solid
-- modelling: no outside models, nothing uploaded.

local V = Vector3.new
local bench = Instance.new("Folder")

local function box(x0, x1, y0, y1, z0, z1)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = V(x1 - x0, y1 - y0, z1 - z0)
	part.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	part.Parent = bench
	return part
end

-- A slab with a grid of holes: `columns` and `rows` list the panes' edges.
local function grid(columns, rows, depth)
	local cuts = {}
	for _, x in columns do
		for _, y in rows do
			table.insert(cuts, box(x[1], x[2], y[1], y[2], -3, 3))
		end
	end
	local d = depth or 2
	return { box(-2, 2, -2, 2, -d, d) }, cuts
end

local SHAPES = {
	-- Two panes wide with a low transom: the ordinary window.
	WindowGrid = function()
		return grid({ { -1.62, -0.1 }, { 0.1, 1.62 } }, { { -1.62, 0.62 }, { 0.8, 1.66 } })
	end,
	-- Tall and narrow, three panes high.
	WindowTall = function()
		return grid({ { -1.55, -0.1 }, { 0.1, 1.55 } }, { { -1.7, -0.62 }, { -0.5, 0.56 }, { 0.68, 1.74 } })
	end,
	-- Wide, in three lights.
	WindowWide = function()
		return grid({ { -1.76, -0.66 }, { -0.54, 0.54 }, { 0.66, 1.76 } }, { { -1.6, 1.6 } })
	end,
	-- Two tall panels over two short ones, sunk into both faces.
	Door = function()
		local cuts = {}
		for _, side in { -1, 1 } do
			for _, x in { { -1.55, -0.18 }, { 0.18, 1.55 } } do
				table.insert(cuts, box(x[1], x[2], -0.35, 1.72, side * 2 - 0.9, side * 2 + 0.9))
				table.insert(cuts, box(x[1], x[2], -1.7, -0.65, side * 2 - 0.9, side * 2 + 0.9))
			end
		end
		return { box(-2, 2, -2, 2, -2, 2) }, cuts
	end,
	-- Slats with a gap under each, and a heavy bar at the foot.
	RollShutter = function()
		local cuts = {}
		for index = 0, 10 do
			local y = -1.55 + index * 0.32
			for _, side in { -1, 1 } do
				table.insert(cuts, box(-1.88, 1.88, y, y + 0.13, side * 2 - 1, side * 2 + 1))
			end
		end
		return { box(-2, 2, -2, 2, -2, 2) }, cuts
	end,
	-- A shutter: a frame round leaning slats, split by a middle rail.
	Louvre = function()
		local cuts = {}
		for _, side in { -1, 1 } do
			for index = 0, 9 do
				if index ~= 5 then
					local y = -1.72 + index * 0.345
					table.insert(cuts, box(-1.5, 1.5, y, y + 0.19, side * 2 - 1.2, side * 2 + 1.2))
				end
			end
		end
		return { box(-2, 2, -2, 2, -2, 2) }, cuts
	end,
	-- A stepped moulding running along x.
	Cornice = function()
		return {
			box(-2, 2, 1.1, 2, -2, 2),
			box(-2, 2, 0, 1.1, -1.5, 1.5),
			box(-2, 2, -1.2, 0, -1, 1),
			box(-2, 2, -2, -1.2, -1.35, 1.35),
		}, {}
	end,
	-- A plinth with a stepped top, running along x.
	Plinth = function()
		return { box(-2, 2, -2, 1.45, -2, 2), box(-2, 2, 1.45, 2, -1.2, 1.2) }, {}
	end,
	-- An outdoor unit: a deep round fan opening beside a grille.
	AirCon = function()
		local cuts = {}
		for _, side in { -1, 1 } do
			local fan = Instance.new("Part")
			fan.Shape = Enum.PartType.Cylinder
			fan.Size = V(1, 2.9, 2.9)
			fan.CFrame = CFrame.new(-0.4, 0, side * 2) * CFrame.Angles(0, math.pi / 2, 0)
			fan.Anchored = true
			fan.Parent = bench
			table.insert(cuts, fan)
			for index = -2, 2 do
				local y = index * 0.6
				table.insert(cuts, box(1.25, 1.8, y - 0.15, y + 0.15, side * 2 - 0.3, side * 2 + 0.3))
			end
		end
		return { box(-2, 2, -2, 2, -2, 2) }, cuts
	end,
	-- Two shelves of boxes, tins and bottles, seen through a shop front.
	Stock = function()
		local adds = { box(-2, 2, -2, -1.85, -2, 2), box(-2, 2, -0.1, 0.05, -2, 2) }
		local rows = {
			{ y = -1.85, tops = { -0.5, -0.75, -0.75, -1.1, -0.45, -0.45, -0.9, -0.6 } },
			{ y = 0.05, tops = { 1.2, 1.2, 0.8, 1.7, 1.7, 2, 0.95, 1.4 } },
		}
		for _, row in rows do
			for index, top in row.tops do
				local x = -2 + (index - 1) * 0.5
				local slim = if index % 3 == 0 then 0.12 else 0.02
				local set = if index % 2 == 0 then 1.7 else 1.2
				table.insert(adds, box(x + slim, x + 0.5 - slim, row.y, top, -set, set))
				if index % 3 == 0 then
					table.insert(adds, box(x + 0.19, x + 0.31, top, top + 0.15, -0.4, 0.4))
				end
			end
		end
		return adds, {}
	end,
	-- A shallow crate heaped with fruit.
	Produce = function()
		local adds = { box(-2, 2, -2, -0.6, -2, 2) }
		for column = -1, 1 do
			for row = -1, 1 do
				local fruit = box(-0.62, 0.62, -0.62, 0.62, -0.62, 0.62)
				local rise = if column == 0 and row == 0
					then 0.95
					elseif column == 0 or row == 0 then 0.35
					else -0.1
				fruit.CFrame = CFrame.new(column * 1.1, rise, row * 1.1)
					* CFrame.Angles(0.6 + column * 0.7, row * 0.9 + 0.4, 0.5 + column * row)
				table.insert(adds, fruit)
			end
		end
		-- One more on top, so the heap reaches the top of the cube.
		table.insert(adds, box(-0.45, 0.45, 0.8, 2, -0.45, 0.45))
		return adds, {}
	end,
	-- A balcony railing: uprights between two rails.
	Railing = function()
		local cuts = {}
		for index = 0, 9 do
			local x = -1.9 + index * 0.385
			table.insert(cuts, box(x, x + 0.3, -1.6, 1.7, -3, 3))
		end
		return { box(-2, 2, -2, 2, -2, 2) }, cuts
	end,
	-- Bars over a window.
	Grille = function()
		local columns, rows = {}, {}
		for index = 0, 4 do
			local x = -1.92 + index * 0.78
			table.insert(columns, { x, x + 0.7 })
		end
		for index = 0, 2 do
			local y = -1.92 + index * 1.29
			table.insert(rows, { y, y + 1.21 })
		end
		return grid(columns, rows)
	end,
	-- A clump of leaves: blocks turned every way, so its outline is ragged.
	Foliage = function()
		local adds = {}
		for index = 1, 9 do
			local turn = index * 2.4
			local out = if index == 9 then 0 else 0.62
			local lump = box(-1.05, 1.05, -1.05, 1.05, -1.05, 1.05)
			lump.CFrame = CFrame.new(math.cos(turn) * out, -0.7 + (index % 3) * 0.7, math.sin(turn) * out)
				* CFrame.Angles(index * 1.3, index * 0.8, index * 2.1)
			table.insert(adds, lump)
		end
		return adds, {}
	end,
	-- A palm frond: it leaves the trunk at +z, arches over and droops to -z,
	-- with its leaflets cut into both edges.
	Frond = function()
		local adds, cuts = {}, {}
		local at, pitch = CFrame.new(0, 0.6, 2), 0.5
		for index = 1, 6 do
			local wide = 2 * (1.15 - index * 0.14)
			local segment = box(-wide, wide, -0.07, 0.07, -0.42, 0.42)
			segment.CFrame = at * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -0.36)
			table.insert(adds, segment)
			for _, side in { -1, 1 } do
				local cut = box(-0.7, 0.7, -1, 1, -0.08, 0.08)
				cut.CFrame = segment.CFrame
					* CFrame.new(side * (wide - 0.2), 0, 0)
					* CFrame.Angles(0, side * -0.5, 0)
				table.insert(cuts, cut)
			end
			at = at * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -0.72) * CFrame.Angles(-pitch, 0, 0)
			pitch -= 0.34
		end
		return adds, cuts
	end,
	-- Three floors of four windows, for buildings beyond the edge of the map.
	WindowField = function()
		local adds = {}
		for column = 0, 3 do
			for row = 0, 2 do
				local x, y = -2 + column * 1.18, -2 + row * 1.5
				table.insert(adds, box(x, x + 0.46, y, y + 1, -2, 2))
			end
		end
		return adds, {}
	end,
	-- The cage of a street lantern: a cap, a base and four corner bars.
	Lantern = function()
		return { box(-2, 2, -2, 2, -2, 2) }, {
			box(-1.6, 1.6, -1.6, 1.1, -3, 3),
			box(-3, 3, -1.6, 1.1, -1.6, 1.6),
		}
	end,
}

return function(parent)
	local report = {}
	bench.Parent = workspace
	for name, recipe in SHAPES do
		local adds, cuts = recipe()
		local first = table.remove(adds, 1)
		local solid = if #adds > 0 then first:UnionAsync(adds) else first
		solid.Parent = bench
		if #cuts > 0 then
			solid = solid:SubtractAsync(cuts)
		end
		solid.Name = name
		solid.UsePartColor = true
		solid.CollisionFidelity = Enum.CollisionFidelity.Box
		solid.RenderFidelity = Enum.RenderFidelity.Automatic
		solid.Anchored = true
		solid.CFrame = CFrame.new()
		solid.Parent = parent
		bench:ClearAllChildren()
		table.insert(report, `{name} {solid.Size} tris {solid.TriangleCount}`)
	end
	bench:Destroy()
	table.sort(report)
	return table.concat(report, "\n")
end
