--!strict
-- Finish and Vehicles: walls come out calm, streets keep their texture, and
-- parked vehicles are painted instead of photo-textured.

local roblox = require("@lune/roblox")
local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

local Finish, Vehicles = MapChecks.Finish, MapChecks.Vehicles
local Material, V = roblox.Enum.Material, roblox.Vector3.new

local function surfaced(material: any, size: any, name: string?, color: any?): any
	local map = roblox.Instance.new("Model")
	local part = roblox.Instance.new("Part")
	part.Size = size
	part.Name = name or "Part"
	part.Material = material
	part.Color = color or roblox.Color3.fromRGB(150, 80, 60)
	part.Parent = map
	Finish.surface(map)
	return part
end

T.describe("Finish.surface", function()
	T.it("keeps a brick wall brick, and a brick chip plain", function()
		T.equal(surfaced(Material.Brick, V(20, 12, 1)).Material.Name, "Brick")
		T.equal(surfaced(Material.Brick, V(1, 1, 1)).Material.Name, "SmoothPlastic")
	end)
	T.it("turns rough concrete and stone into soft plaster of the same colour", function()
		for _, material in { Material.Concrete, Material.Limestone, Material.Slate } do
			local wall = surfaced(material, V(20, 12, 1))
			T.equal(wall.Material.Name, "Plaster")
			T.equal(math.abs(wall.Color.R - 150 / 255) < 0.01, true)
		end
	end)
	T.it("treats a wide flat ledge as wall, not street", function()
		T.equal(surfaced(Material.Limestone, V(40, 1, 40), "Parapet").Material.Name, "Plaster")
	end)
	T.it("paints pale timber and window frames, and leaves dark timber its grain", function()
		local white = roblox.Color3.fromRGB(230, 230, 224)
		T.equal(surfaced(Material.Wood, V(4, 4, 0.5), "Panel", white).Material.Name, "SmoothPlastic")
		T.equal(surfaced(Material.Wood, V(4, 4, 0.5), "WindowFrame").Material.Name, "SmoothPlastic")
		T.equal(surfaced(Material.Wood, V(4, 4, 0.5), "Table").Material.Name, "Wood")
	end)
	T.it("leaves a street and a plank door alone", function()
		T.equal(surfaced(Material.Cobblestone, V(40, 1, 40)).Material.Name, "Cobblestone")
		T.equal(surfaced(Material.WoodPlanks, V(6, 8, 0.4)).Material.Name, "WoodPlanks")
	end)
end)

T.describe("Vehicles.car", function()
	local function parked(base: any, paint: any?): any
		local map = roblox.Instance.new("Model")
		Vehicles.car(map, base, 90, paint)
		return map:GetChildren()[1]
	end
	local function bodyOf(car: any): any
		for _, part in car:GetChildren() do
			if part:GetAttribute("Surface") == "Metal" then
				return part
			end
		end
		return error("no painted body")
	end

	T.it("paints the body, keeps the wheels' texture and fits lamps", function()
		local car = parked(V(0, 0, 0), roblox.Color3.fromRGB(10, 200, 30))
		local body = bodyOf(car)
		T.equal(math.abs(body.Color.G - 200 / 255) < 0.01, true)
		T.equal(body:FindFirstChildWhichIsA("SurfaceAppearance"), nil)
		local textured, lamps, plates = 0, 0, 0
		for _, item in car:GetDescendants() do
			textured += if item:IsA("SurfaceAppearance") then 1 else 0
			lamps += if item.Name == "Headlamp" or item.Name == "TailLamp" then 1 else 0
			plates += if item.Name == "NumberPlate" then 1 else 0
		end
		T.equal(textured, 1)
		T.equal(lamps, 4)
		T.equal(plates, 2)
	end)
	T.it("does not paint a street of cars all one colour", function()
		local seen, count = {}, 0
		for x = 0, 100, 20 do
			local key = tostring(bodyOf(parked(V(x, 0, 0))).Color)
			if not seen[key] then
				seen[key] = true
				count += 1
			end
		end
		T.equal(count >= 3, true)
	end)
end)

T.describe("Vehicles.van", function()
	T.it("gives the roller door plain paint", function()
		local map = roblox.Instance.new("Model")
		Vehicles.van(map, V(0, 0, 0), 0)
		local plain, seams = 0, 0
		for _, item in map:GetDescendants() do
			if item:IsA("BasePart") and item.Size.Z < 0.1 then
				T.equal(#item:GetChildren(), 0)
				T.equal(item.Material.Name, "SmoothPlastic")
				plain += 1
			end
			seams += if item.Name == "VanSeam" then 1 else 0
		end
		T.equal(plain, 1)
		T.equal(seams, 4)
	end)
end)

return T.finish()
