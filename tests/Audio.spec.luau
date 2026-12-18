--!strict
-- Sound choices (GDD, Sound design): every weapon has its own voice, gunfire
-- fades from three layers to a distant tail, suppressors are quieter, every
-- surface in the maps has a sound, enemies' footsteps are louder than
-- team-mates', and all sources are the client's bundled placeholders.

local Registry = require("../src/shared/Weapons/Registry")
local SoundBank = require("../src/shared/Audio/SoundBank")
local T = require("./lib/TestKit")

local WARDEN = Registry.get("WardenM5") :: any

local function totalVolume(layers: { SoundBank.Layer }): number
	local sum = 0
	for _, layer in layers do
		sum += layer.volume
	end
	return sum
end

local function names(layers: { SoundBank.Layer }): { [string]: boolean }
	local set = {}
	for _, layer in layers do
		set[layer.name] = true
	end
	return set
end

T.describe("Weapon voices", function()
	T.it("gives every weapon a pitch at least 0.05 away from any other weapon's", function()
		local weapons = Registry.all()
		for i, a in weapons do
			for j = i + 1, #weapons do
				local b = weapons[j]
				local gap = math.abs(SoundBank.identity(a).pitch - SoundBank.identity(b).pitch)
				if gap < 0.05 then
					error(`{a.id} and {b.id} sound alike (pitch gap {gap})`)
				end
			end
		end
	end)

	T.it("plays click, body and tail up close, body and tail at mid range, tail only far away", function()
		local close = names(SoundBank.shot(WARDEN, 10))
		T.equal(close.Mechanism and close.Body and close.Tail, true)
		local mid = names(SoundBank.shot(WARDEN, 150))
		T.equal(mid.Mechanism, nil)
		T.equal(mid.Body and mid.Tail, true)
		local far = names(SoundBank.shot(WARDEN, 400))
		T.equal(far.Body, nil)
		T.equal(far.Tail, true)
	end)

	T.it("gets quieter with distance", function()
		local close = totalVolume(SoundBank.shot(WARDEN, 10))
		local mid = totalVolume(SoundBank.shot(WARDEN, 150))
		local far = totalVolume(SoundBank.shot(WARDEN, 400))
		T.equal(close > mid and mid > far, true)
	end)

	T.it("makes a suppressed shot quieter, with no tail, and silent from far away", function()
		local suppressed = table.clone(WARDEN)
		suppressed.suppressed = true
		local layers = SoundBank.shot(suppressed, 10)
		T.equal(names(layers).Tail, nil)
		T.equal(totalVolume(layers) < totalVolume(SoundBank.shot(WARDEN, 10)), true)
		T.equal(#SoundBank.shot(suppressed, 400), 0)
	end)

	T.it("makes the sniper louder than the pistol", function()
		local sniper = SoundBank.identity(Registry.get("Halberd338") :: any)
		local pistol = SoundBank.identity(Registry.get("P9Service") :: any)
		T.equal(sniper.volume > pistol.volume, true)
	end)
end)

T.describe("Surfaces and movement", function()
	T.it("knows every material the maps and effects use", function()
		for _, name in { "Concrete", "Glass", "Neon", "Sand", "Slate", "SmoothPlastic" } do
			T.equal(SoundBank.surface(name) ~= nil, true)
		end
		T.equal(SoundBank.surface("Sand"), "Dirt")
		T.equal(SoundBank.surface("Glass"), "Glass")
	end)

	T.it("gives each of the seven surfaces its own footstep", function()
		local seen: { [number]: string } = {}
		for _, name in { "Concrete", "Metal", "Wood", "Glass", "Sand", "Grass", "Water" } do
			local step = SoundBank.footstep(name, "Walk", false)
			local key = step.speed * 1000 + (if step.source == SoundBank.SOURCES.water then 1 else 0)
			T.equal(seen[key], nil)
			seen[key] = name
		end
	end)

	T.it("makes enemy footsteps louder than a team-mate's, and crouching quietest", function()
		local friend = SoundBank.footstep("Concrete", "Walk", false)
		local enemy = SoundBank.footstep("Concrete", "Walk", true)
		T.equal(enemy.volume > friend.volume, true)
		T.equal(
			SoundBank.footstep("Concrete", "Crouch", false).volume < friend.volume
				and friend.volume < SoundBank.footstep("Concrete", "Sprint", false).volume,
			true
		)
	end)

	T.it("lands harder from a longer fall", function()
		T.equal(SoundBank.land(60).volume > SoundBank.land(10).volume, true)
	end)
end)

T.describe("Placeholder sources", function()
	T.it("only uses sounds bundled with the Roblox client", function()
		for _, source in SoundBank.SOURCES :: { [string]: string } do
			T.equal(string.sub(source, 1, 18), "rbxasset://sounds/")
		end
		T.equal(SoundBank.PLACEHOLDER, true)
	end)

	T.it("has a line for every announcement, including a draw", function()
		for _, kind in { "MatchStart", "OneMinute", "LeadTaken", "LeadLost", "Victory", "Defeat", "Draw" } do
			local text = SoundBank.announcement(kind :: SoundBank.Announcement)
			T.equal(type(text) == "string" and text ~= "", true)
		end
		T.equal((SoundBank.announcement("Draw")), "DRAW")
	end)

	T.it("tells hit, headshot and kill apart", function()
		local body, head, kill = SoundBank.hit("Body"), SoundBank.hit("Head"), SoundBank.hit("Kill")
		T.equal(body.speed ~= head.speed and head.speed ~= kill.speed and body.speed ~= kill.speed, true)
	end)
end)

return T.finish()
