--!strict
-- Finish and MapKit.car: rough walls come out smooth, streets keep their
-- texture, and parked cars are painted instead of photo-textured.

local roblox = require("@lune/roblox")
local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

local Finish, MapKit = MapChecks.Finish, MapChecks.MapKit
local Material, V = roblox.Enum.Material, roblox.Vector3.new

local function smoothed(material: any, size: any, name: string?): any
	local map = roblox.Instance.new("Model")
	local part = roblox.Instance.new("Part")
	part.Size = size
	part.Name = name or "Part"
	part.Material = material
	part.Color = roblox.Color3.fromRGB(150, 80, 60)
	part.Parent = map
	Finish.smooth(map)
	return part
end

T.describe("Finish.smooth", function()
	T.it("paints a brick wall smooth and quiets its colour", function()
		local wall = smoothed(Material.Brick, V(20, 12, 1))
		T.equal(wall.Material.Name, "SmoothPlastic")
		T.equal(wall.Color.R < 150 / 255, true)
	end)
	T.it("smooths plaster too, a shade darker to look the same", function()
		local wall = smoothed(Material.Plaster, V(20, 12, 1))
		T.equal(wall.Material.Name, "SmoothPlastic")
		T.equal(math.abs(wall.Color.R - 0.86 * 150 / 255) < 0.01, true)
	end)
	T.it("smooths a wide flat ledge, which is no street", function()
		T.equal(smoothed(Material.Limestone, V(40, 1, 40), "Parapet").Material.Name, "SmoothPlastic")
	end)
	T.it("leaves a street and a wooden door alone", function()
		T.equal(smoothed(Material.Cobblestone, V(40, 1, 40)).Material.Name, "Cobblestone")
		T.equal(smoothed(Material.WoodPlanks, V(6, 8, 0.4)).Material.Name, "WoodPlanks")
	end)
end)

T.describe("MapKit.car", function()
	local function parked(base: any, paint: any?): any
		local map = roblox.Instance.new("Model")
		MapKit.car(map, base, 90, paint)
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
		local textured, lamps = 0, 0
		for _, item in car:GetDescendants() do
			textured += if item:IsA("SurfaceAppearance") then 1 else 0
			lamps += if item.Name == "Headlamp" or item.Name == "TailLamp" then 1 else 0
		end
		T.equal(textured, 1)
		T.equal(lamps, 4)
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

T.describe("MapKit.van", function()
	T.it("gives the roller door plain paint", function()
		local map = roblox.Instance.new("Model")
		MapKit.van(map, V(0, 0, 0), 0)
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
