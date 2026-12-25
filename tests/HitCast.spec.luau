--!strict
-- HitCast: bullets and bot sight lines stop at heads and limbs (which Roblox
-- Humanoids make non-solid) but pass through non-solid decoration. The world
-- here is a fake: parts sit along the X axis and the fake Raycast returns the
-- first one inside the segment that is not filtered out.

local roblox = require("@lune/roblox")
local HitCast = require("../src/shared/Combat/HitCast")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new

local function model(hasHumanoid: boolean): any
	return {
		IsA = function(_, class: string)
			return class == "Model"
		end,
		FindFirstChildOfClass = function(_, class: string)
			return if class == "Humanoid" and hasHumanoid then {} else nil
		end,
	}
end

local function folder(): any
	return {
		IsA = function(_, _class: string)
			return false
		end,
	}
end

local character = model(true)
local prop = model(false)
local mapFolder = folder()

local function part(name: string, x: number, canCollide: boolean, parent: any): any
	return { Name = name, X = x, CanCollide = canCollide, Parent = parent }
end

local function world(parts: { any }): (any, { number })
	local calls = { 0 }
	local fake = {
		Raycast = function(_, from: any, direction: any, params: any)
			calls[1] += 1
			local best, bestX = nil, math.huge
			for _, p in parts do
				if
					not params.filtered[p]
					and p.X > from.X
					and p.X <= from.X + direction.X
					and p.X < bestX
				then
					best, bestX = p, p.X
				end
			end
			return if best then { Instance = best, Position = V(best.X, 0, 0) } else nil
		end,
	}
	return fake, calls
end

local function params(): any
	return {
		RespectCanCollide = true,
		filtered = {},
		AddToFilter = function(self: any, instance: any)
			self.filtered[instance] = true
		end,
	}
end

T.describe("HitCast.stops", function()
	T.it("stops at a non-solid head on a character", function()
		T.equal(HitCast.stops(part("Head", 0, false, character)), true)
	end)
	T.it("stops at solid map geometry", function()
		T.equal(HitCast.stops(part("Wall", 0, true, mapFolder)), true)
	end)
	T.it("passes non-solid decoration, even inside a model", function()
		T.equal(HitCast.stops(part("Glass", 0, false, mapFolder)), false)
		T.equal(HitCast.stops(part("Sign", 0, false, prop)), false)
	end)
	T.it("passes a part with no parent", function()
		T.equal(HitCast.stops(part("Loose", 0, false, nil)), false)
	end)
end)

T.describe("HitCast.cast", function()
	T.it("hits a head that a CanCollide-respecting ray would miss", function()
		local head = part("Head", 20, false, character)
		local fake = world({ head })
		local result = HitCast.cast(fake, V(0, 0, 0), V(100, 0, 0), params())
		T.equal(result and result.Instance, head)
	end)

	T.it("switches RespectCanCollide off", function()
		local p = params()
		HitCast.cast(world({}), V(0, 0, 0), V(100, 0, 0), p)
		T.equal(p.RespectCanCollide, false)
	end)

	T.it("goes through glass to the head behind it", function()
		local glass = part("Glass", 10, false, mapFolder)
		local head = part("Head", 20, false, character)
		local p = params()
		local result = HitCast.cast(world({ glass, head }), V(0, 0, 0), V(100, 0, 0), p)
		T.equal(result and result.Instance, head)
		T.equal(p.filtered[glass], true) -- reused params skip it next frame
	end)

	T.it("stops at a wall in front of the head", function()
		local wall = part("Wall", 15, true, mapFolder)
		local head = part("Head", 20, false, character)
		local result = HitCast.cast(world({ wall, head }), V(0, 0, 0), V(100, 0, 0), params())
		T.equal(result and result.Instance, wall)
	end)

	T.it("returns nil when only decoration lies within range", function()
		local glass = part("Glass", 10, false, mapFolder)
		local head = part("Head", 120, false, character) -- beyond the range
		T.equal(HitCast.cast(world({ glass, head }), V(0, 0, 0), V(100, 0, 0), params()), nil)
	end)

	T.it("gives up after MAX_PASSES non-solid parts", function()
		local parts = {}
		for i = 1, HitCast.MAX_PASSES + 2 do
			table.insert(parts, part(`Glass{i}`, i, false, mapFolder))
		end
		table.insert(parts, part("Head", 50, false, character))
		local fake, calls = world(parts)
		T.equal(HitCast.cast(fake, V(0, 0, 0), V(100, 0, 0), params()), nil)
		T.equal(calls[1], HitCast.MAX_PASSES)
	end)
end)

T.describe("HitCast.pastArms", function()
	local function landed(parts: { any }): any
		local fake = world(parts)
		local p = params()
		local first = HitCast.cast(fake, V(0, 0, 0), V(100, 0, 0), p)
		return HitCast.pastArms(fake, first, V(100, 0, 0), p).Instance
	end

	T.it("credits the chest behind both arms", function()
		local chest = part("UpperTorso", 22, true, character)
		local arms = { part("LeftLowerArm", 20, false, character), part("RightHand", 21, false, character) }
		T.equal(landed({ arms[1], arms[2], chest }), chest)
	end)
	T.it("stays on the arm when nothing of that soldier is behind it", function()
		local arm = part("LeftLowerArm", 20, false, character)
		T.equal(landed({ arm, part("Wall", 21, true, mapFolder) }), arm)
		T.equal(landed({ arm }), arm)
	end)
	T.it("never jumps to a different soldier", function()
		local arm = part("LeftLowerArm", 20, false, character)
		T.equal(landed({ arm, part("Head", 21, false, model(true)) }), arm)
	end)
	T.it("leaves a chest, head or wall hit alone", function()
		local head = part("Head", 20, false, character)
		T.equal(landed({ head }), head)
	end)
end)

T.describe("HitCast.isLeg", function()
	T.it("knows a soldier's legs from their arms, body and the scenery", function()
		T.equal(HitCast.isLeg(part("LeftFoot", 20, false, character)), true)
		T.equal(HitCast.isLeg(part("RightUpperLeg", 20, false, character)), true)
		T.equal(HitCast.isLeg(part("LeftHand", 20, false, character)), false)
		T.equal(HitCast.isLeg(part("UpperTorso", 20, false, character)), false)
		T.equal(HitCast.isLeg(part("LeftFoot", 20, false, mapFolder)), false)
	end)
end)

return T.finish()
