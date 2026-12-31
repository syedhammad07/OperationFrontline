--!strict
-- The knife, the stick and the bottle: their balance against guns, who a blow
-- reaches, and the motion of a swing.

local roblox = require("@lune/roblox")
local Melee = require("../src/shared/Combat/Melee")
local MeleeMotion = require("../src/shared/Combat/MeleeMotion")
local Damage = require("../src/shared/Combat/Damage")
local PropSounds = require("../src/shared/Audio/PropSounds")
local T = require("./lib/TestKit")

local V = roblox.Vector3.new
local HERE, NORTH = V(0, 3, 0), V(0, 0, -1)
local knife, stick, bottle = Melee.ITEMS.CombatKnife, Melee.ITEMS.WoodenStick, Melee.ITEMS.GlassBottle

T.describe("Melee balance", function()
	T.it("never kills from the front in one blow", function()
		for _, item in Melee.ITEMS do
			T.equal(item.damage < Damage.PLAYER_HEALTH, true)
			T.equal(item.throwDamage < Damage.PLAYER_HEALTH, true)
		end
	end)

	T.it("kills from behind with the knife alone", function()
		T.equal(knife.behind >= Damage.PLAYER_HEALTH, true)
		T.equal(stick.behind < Damage.PLAYER_HEALTH, true)
		T.equal(bottle.behind < Damage.PLAYER_HEALTH, true)
	end)

	T.it("makes each one different: the knife quick, the stick long, the bottle spent", function()
		T.equal(knife.cooldown < bottle.cooldown and bottle.cooldown < stick.cooldown, true)
		T.equal(stick.range > knife.range and knife.range > bottle.range, true)
		T.equal(bottle.uses, 1)
		T.equal(knife.uses, nil)
		T.equal((stick.uses or 0) > 5, true)
	end)

	T.it("takes longer than any rifle to kill from the front", function()
		for _, item in Melee.ITEMS do
			local blows = math.ceil(Damage.PLAYER_HEALTH / item.damage)
			T.equal(item.windup + (blows - 1) * item.cooldown > 0.6, true)
		end
	end)

	T.it("lands the blow before the swing is over", function()
		for _, item in Melee.ITEMS do
			T.equal(item.windup > 0 and item.windup < item.cooldown / 2, true)
		end
	end)

	T.it("keeps names and sounds for every item", function()
		for id, item in Melee.ITEMS do
			T.equal(item.id, id)
			T.equal(Melee.nameOf(id), item.displayName)
			for _, kind in { "Swing", "Hit", "Wall" } do
				T.equal(PropSounds.has(kind .. item.sound), true)
			end
			T.equal(PropSounds.has("Grab" .. item.made) and PropSounds.has("Drop" .. item.made), true)
		end
		T.equal(Melee.nameOf("Mag44"), nil)
		T.equal(Melee.get(5), nil)
	end)
end)

T.describe("Melee reach", function()
	T.it("reaches someone in front, not past its range", function()
		T.equal(Melee.reaches(knife, HERE, NORTH, V(0, 3, -6)), true)
		T.equal(Melee.reaches(knife, HERE, NORTH, V(0, 3, -7.5)), false)
		T.equal(Melee.reaches(stick, HERE, NORTH, V(0, 3, -7.5)), true)
		T.equal(Melee.reaches(knife, HERE, NORTH, V(0, 3, -7.5), 1.2), true)
	end)

	T.it("does not reach behind or far to the side", function()
		T.equal(Melee.reaches(knife, HERE, NORTH, V(0, 3, 4)), false)
		T.equal(Melee.reaches(knife, HERE, NORTH, V(5, 3, -1)), false)
		T.equal(Melee.reaches(knife, HERE, NORTH, V(2, 3, -4)), true)
	end)

	T.it("reaches someone it is pressed against, whichever way", function()
		T.equal(Melee.reaches(knife, HERE, NORTH, V(0, 3, 1)), true)
	end)

	T.it("does not reach a floor above", function()
		T.equal(Melee.reaches(stick, HERE, NORTH, V(0, 12, -2)), false)
	end)

	T.it("reaches while looking up or down", function()
		T.equal(Melee.reaches(knife, HERE, V(0, -0.9, -0.43), V(0, 3, -4)), true)
	end)

	T.it("picks who the attacker looks at over who is a little closer", function()
		T.equal(Melee.choose(stick, HERE, NORTH, { V(3, 3, -3), V(0, 3, -5) }), 2)
		T.equal(Melee.choose(stick, HERE, NORTH, { V(0, 3, -3), V(0, 3, -6) }), 1)
		T.equal(Melee.choose(stick, HERE, NORTH, { V(0, 3, 6) }), nil)
		T.equal(Melee.choose(stick, HERE, NORTH, {}), nil)
	end)

	T.it("knows the back from the front", function()
		local target = V(0, 3, -4)
		T.equal(Melee.isBehind(HERE, target, V(0, 0, -1)), true)
		T.equal(Melee.isBehind(HERE, target, V(0, 0, 1)), false)
		T.equal(Melee.isBehind(HERE, target, V(1, 0, 0)), false)
		T.equal(Melee.damage(knife, true), 100)
		T.equal(Melee.damage(knife, false), 55)
	end)
end)

T.describe("Melee throw", function()
	T.it("lets everything be thrown, and never kills a fresh soldier with one", function()
		for _, item in Melee.ITEMS do
			T.equal(item.throwDamage > 0, true)
			T.equal(math.ceil(Damage.PLAYER_HEALTH / item.throwDamage) >= 2, true)
		end
		T.equal(knife.throwDamage > bottle.throwDamage and bottle.throwDamage > stick.throwDamage, true)
	end)

	T.it("breaks the bottle, wears the stick and leaves the knife as it was", function()
		T.equal(Melee.landed(bottle.uses), 0)
		T.equal(Melee.landed(stick.uses), (stick.uses :: number) - 1)
		T.equal(Melee.landed(1), 0)
		T.equal(Melee.landed(0), 0)
		T.equal(Melee.landed(knife.uses), nil)
	end)

	T.it("hits a standing soldier 25 studs away when aimed straight at them", function()
		local seconds = 25 / Melee.THROW_SPEED
		T.equal(Melee.THROW_GRAVITY * seconds * seconds / 2 < 3, true)
	end)

	T.it("comes down before it is cleared away, however high it is thrown", function()
		T.equal(2 * Melee.THROW_SPEED / Melee.THROW_GRAVITY <= Melee.THROW_SECONDS + 1e-6, true)
	end)
end)

T.describe("Melee throw past a soldier", function()
	local soldier = V(0, 3, -10)

	T.it("meets someone between whose legs a ray would pass", function()
		T.near(Melee.meets(V(0, 1, -8), V(0, 0.9, -12), soldier) :: number, 0.5, 1e-6)
	end)

	T.it("passes beside, above and short of them", function()
		T.equal(Melee.meets(V(1.5, 3, -8), V(1.5, 3, -12), soldier), nil)
		T.equal(Melee.meets(V(0, 6.5, -8), V(0, 6.5, -12), soldier), nil)
		T.equal(Melee.meets(V(0, 3, 0), V(0, 3, -4), soldier), nil)
	end)
end)

T.describe("Melee motion", function()
	local FIELDS = { "x", "y", "z", "pitch", "yaw", "roll" }

	T.it("starts and ends every swing at rest", function()
		for _, move in { "Stab", "Slash", "Swing", "Smash", "Throw" } do
			for _, at in { 0, 1, 2, -1 } do
				local pose: any = MeleeMotion.pose(move, at)
				for _, field in FIELDS do
					T.near(pose[field], 0, 1e-6)
				end
			end
		end
	end)

	T.it("never jumps between frames", function()
		for _, move in { "Stab", "Slash", "Swing", "Smash", "Throw" } do
			local before: any = MeleeMotion.pose(move, 0)
			for step = 1, 200 do
				local pose: any = MeleeMotion.pose(move, step / 200)
				for _, field in FIELDS do
					T.equal(math.abs(pose[field] - before[field]) < 0.12, true)
				end
				before = pose
			end
		end
	end)

	T.it("has the hand well forward when the blow lands", function()
		for id, item in Melee.ITEMS do
			local pose = MeleeMotion.pose(MeleeMotion.moveFor(id, 1), item.windup / item.cooldown)
			T.equal(pose.z < -0.3, true)
			T.equal(MeleeMotion.pose("Throw", item.windup / item.cooldown).z < -0.3, true)
		end
	end)

	T.it("varies the knife and stays still for a move it does not know", function()
		T.equal(MeleeMotion.moveFor("CombatKnife", 1) ~= MeleeMotion.moveFor("CombatKnife", 2), true)
		T.equal(MeleeMotion.pose("", 0.3).z, 0)
	end)
end)

return T.finish()
