--!strict
-- Sound choices (GDD, Sound design): every weapon has its own recording or
-- pitch, gunfire dulls with distance to an echo, suppressors are quieter,
-- every surface in the maps has a sound, enemies' footsteps are louder than
-- team-mates', and every recording has a bundled fallback.

local Acoustics = require("../src/shared/Audio/Acoustics")
local PropSounds = require("../src/shared/Audio/PropSounds")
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
	T.it("gives every weapon a recording of its own, or one pitched clearly apart", function()
		local weapons = Registry.all()
		for _, packId in SoundBank.GUN_PACK_ORDER do
			for i, a in weapons do
				T.equal(SoundBank.hasVoice(a.id), true)
				local first = SoundBank.identity(a, packId)
				for j = i + 1, #weapons do
					local b = weapons[j]
					local second = SoundBank.identity(b, packId)
					local same = first.recording.id == second.recording.id
					if same and math.abs(first.pitch - second.pitch) < 0.1 then
						error(`{a.id} and {b.id} sound alike in {packId}`)
					end
				end
			end
		end
	end)

	T.it("keeps recordings near their natural speed, so guns sound like guns", function()
		for _, weapon in Registry.all() do
			local pitch = SoundBank.identity(weapon).pitch
			T.equal(pitch >= 0.8 and pitch <= 1.3, true)
		end
	end)

	T.it("cuts every shot short enough for automatic fire", function()
		for _, weapon in Registry.all() do
			for _, layer in SoundBank.shot(weapon, 10) do
				T.equal((layer.length or 9) <= 1.2, true)
			end
		end
	end)

	T.it("has a handling sound for every reload step, and a dry click", function()
		for _, kind in { "MagOut", "MagIn", "Rack", "Pump", "Shell", "Draw", "Dry" } do
			local layer = SoundBank.handling(kind :: any, "AssaultRifle")
			T.equal(layer.volume > 0 and layer.source ~= "", true)
		end
		T.equal(SoundBank.handling("MagIn", "Pistol").speed > SoundBank.handling("MagIn", "LMG").speed, true)
	end)

	T.it("falls back to a bundled sound for any recording that cannot load", function()
		local layers = SoundBank.shot(WARDEN, 10)
		table.insert(layers, SoundBank.impact("Metal", false))
		table.insert(layers, SoundBank.impact("Metal", true))
		table.insert(layers, SoundBank.handling("MagIn", "Pistol"))
		for _, layer in layers do
			local backup = SoundBank.backup(layer)
			T.equal(string.sub(backup.source, 1, 18), "rbxasset://sounds/")
			T.equal(backup.volume > 0, true)
		end
	end)

	T.it("adds a boom in Heavy, an edge in Retro and drops the tail in Muffled", function()
		T.equal(names(SoundBank.shot(WARDEN, 10, "Heavy")).Boom, true)
		T.equal(names(SoundBank.shot(WARDEN, 10, "Retro")).Edge, true)
		T.equal(
			(SoundBank.shot(WARDEN, 10, "Muffled")[1].length or 9)
				< (SoundBank.shot(WARDEN, 10)[1].length or 0),
			true
		)
		T.equal(
			totalVolume(SoundBank.shot(WARDEN, 10, "Muffled")) < totalVolume(SoundBank.shot(WARDEN, 10)),
			true
		)
		T.equal(#SoundBank.shot(WARDEN, 400, "Muffled"), 1) -- still heard far away
	end)

	T.it("plays the chosen hit and kill sounds, and every choice has a bundled source", function()
		for _, id in SoundBank.HIT_SOUND_ORDER do
			local layer = SoundBank.hit("Body", id, nil)
			T.equal(type(layer.source) == "string" and string.sub(layer.source, 1, 10) == "rbxasset:/", true)
			T.equal(SoundBank.hit("Head", id, nil).speed > layer.speed, true)
		end
		for _, id in SoundBank.KILL_SOUND_ORDER do
			local layer = SoundBank.hit("Kill", nil, id)
			T.equal(type(layer.source) == "string" and string.sub(layer.source, 1, 10) == "rbxasset:/", true)
		end
		T.equal(SoundBank.hit("Kill", nil, "Bass").source, SoundBank.SOURCES.bass)
	end)

	T.it("is sharp up close, dulled at mid range, and only an echo far away", function()
		local close = SoundBank.shot(WARDEN, 10)[1]
		local mid = SoundBank.shot(WARDEN, 150)[1]
		local far = SoundBank.shot(WARDEN, 400)
		T.equal(close.muffle, nil)
		T.equal((mid.muffle or 0) > 0, true)
		T.equal(names(far).Body, nil)
		T.equal(names(far).Tail, true)
		T.equal((far[1].muffle or 0) > (mid.muffle or 0), true)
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

local FLOORS = {
	"Concrete",
	"Marble",
	"Glass",
	"Metal",
	"Wood",
	"Sand",
	"Pebble",
	"Grass",
	"Snow",
	"Water",
}

T.describe("Surfaces and movement", function()
	T.it("knows every material the maps and effects use", function()
		for _, name in { "Concrete", "Glass", "Neon", "Sand", "Slate", "SmoothPlastic" } do
			T.equal(SoundBank.surface(name) ~= nil, true)
		end
		T.equal(SoundBank.surface("Sand"), "Dirt")
		T.equal(SoundBank.surface("Glass"), "Glass")
	end)

	T.it("knows the floors that used to pass for concrete", function()
		T.equal(SoundBank.surface("Pebble"), "Gravel")
		T.equal(SoundBank.surface("Snow"), "Snow")
		T.equal(SoundBank.surface("CeramicTiles"), "Tile")
		T.equal(SoundBank.surface("Plaster"), "Concrete")
	end)

	T.it("gives every surface its own footstep, with a stand-in for each", function()
		local seen: { [string]: string } = {}
		for _, name in FLOORS do
			local step = SoundBank.footstep(name, "Walk", false)
			local key = `{step.source}:{step.start}:{step.speed}`
			T.equal(seen[key], nil)
			seen[key] = name
			T.equal(SoundBank.backup(step).source ~= SoundBank.SOURCES.click, true)
		end
	end)

	T.it("never plays the same footstep twice running, and each is one step long", function()
		for _, name in FLOORS do
			for take = 1, 8 do
				local a = SoundBank.footstep(name, "Walk", false, take)
				local b = SoundBank.footstep(name, "Walk", false, take + 1)
				T.equal(a.source == b.source and a.start == b.start, false)
				T.equal((a.length or 9) <= 0.5, true)
			end
		end
	end)

	T.it("keeps even the quietest recording inside Roblox's volume limit", function()
		for _, name in FLOORS do
			for take = 1, 8 do
				local step = SoundBank.footstep(name, "Sprint", true, take)
				T.equal(step.volume < 10, true) -- 10 would mean it was cut off there
			end
		end
	end)

	T.it("strikes and glances differently by what a bullet hits", function()
		T.equal(
			SoundBank.impact("Metal", false, 1).source ~= SoundBank.impact("Metal", false, 2).source,
			true
		)
		T.equal(SoundBank.ricochet("Metal") ~= nil, true)
		T.equal(SoundBank.ricochet("Wood"), nil)
		T.equal(SoundBank.ricochet("Grass"), nil)
	end)

	T.it("throws up stones when sliding on loose ground only", function()
		T.equal(#SoundBank.slide("Pebble", false) > #SoundBank.slide("Concrete", false), true)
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
		local hard = totalVolume(SoundBank.land(60, "Concrete", false))
		T.equal(hard > totalVolume(SoundBank.land(15, "Concrete", false)), true)
	end)

	T.it("jumps and lands differently on every kind of floor", function()
		local jumps: { [string]: string } = {}
		local lands: { [string]: string } = {}
		for _, name in { "Plaster", "Metal", "Wood", "Glass", "Sand", "Grass", "Water" } do
			local jump = SoundBank.jump(name, false)[1]
			local floor = SoundBank.land(40, name, false)[2]
			local jumpKey, landKey = `{jump.source}:{jump.start}:{jump.speed}`, `{floor.source}:{floor.speed}`
			T.equal(jumps[jumpKey], nil)
			T.equal(lands[landKey], nil)
			jumps[jumpKey], lands[landKey] = name, name
		end
	end)

	T.it("makes an enemy's jump and landing louder than a team-mate's", function()
		T.equal(totalVolume(SoundBank.jump("Wood", true)) > totalVolume(SoundBank.jump("Wood", false)), true)
		T.equal(
			totalVolume(SoundBank.land(40, "Wood", true)) > totalVolume(SoundBank.land(40, "Wood", false)),
			true
		)
	end)
end)

T.describe("A soldier falling", function()
	T.it("is heavier than any landing", function()
		local fall = totalVolume(SoundBank.fall("Concrete"))
		T.equal(fall > totalVolume(SoundBank.land(60, "Concrete", false)), true)
	end)
end)

T.describe("Things breaking", function()
	local KINDS = { "Glass", "Pottery", "Wood", "Cardboard", "Produce" }

	T.it("gives each kind its own sound, none of them the window's", function()
		local seen: { [string]: string } = {}
		for _, kind in KINDS do
			local source = SoundBank.breaking(kind)[1].source
			T.equal(seen[source], nil)
			T.equal(source == SoundBank.glass().source, false)
			seen[source] = kind
		end
	end)

	T.it("still makes a noise for a kind it does not know", function()
		T.equal(#SoundBank.breaking("Jelly") > 0, true)
	end)

	T.it("has a bundled stand-in for every break, jump and landing", function()
		local click = SoundBank.SOURCES.click
		local groups = { SoundBank.land(40, "Wood", false), SoundBank.jump("Wood", false) }
		for _, kind in KINDS do
			table.insert(groups, SoundBank.breaking(kind))
		end
		for _, group in groups do
			for _, layer in group do
				if string.sub(layer.source, 1, 13) == "rbxassetid://" then
					T.equal(SoundBank.backup(layer).source ~= click, true)
				end
			end
		end
	end)
end)

T.describe("Things in hand, and doors", function()
	local HELD = { "Knife", "Stick", "Bottle" }

	T.it("has a swing, a hit and a miss into a wall for everything that swings", function()
		for _, name in HELD do
			for _, kind in { "Swing", "Hit", "Wall" } do
				T.equal(PropSounds.has(kind .. name), true)
			end
		end
	end)

	T.it("has a sound with a stand-in for doors, hands and drops", function()
		for _, kind in
			{ "DoorOpen", "DoorClose", "DoorHit", "GrabWood", "GrabGlass", "GrabMetal", "DropWood" }
		do
			local layers = PropSounds.get(kind)
			T.equal(#layers > 0, true)
			for _, layer in layers do
				T.equal(SoundBank.backup(layer).source ~= SoundBank.SOURCES.click, true)
			end
		end
		T.equal(#PropSounds.get("Trombone"), 0)
	end)
end)

T.describe("How a place answers back", function()
	local FAR = Acoustics.REACH
	local OPEN = { FAR, FAR, FAR, FAR, FAR, FAR }

	T.it("tells a room from a street, and a street from a field", function()
		T.equal(Acoustics.isInside(9, { 8, 8, 8, 8, 8, 8 }), true)
		T.equal(Acoustics.isInside(FAR, { 8, 8, 8, 8, 8, 8 }), false)
		T.equal(Acoustics.isInside(9, OPEN), false) -- under a tree or an awning
		local room, street, field =
			Acoustics.echo(9, { 8, 8, 8, 8, 8, 8 }),
			Acoustics.echo(FAR, { 9, 9, FAR, 9, 9, FAR }),
			Acoustics.echo(FAR, OPEN)
		T.equal(room.wet > street.wet and street.wet > field.wet, true)
	end)

	T.it("rings longer in a hall than in a small room, and never drowns the shot", function()
		local small = Acoustics.echo(9, { 6, 6, 6, 6, 6, 6 })
		local hall = Acoustics.echo(24, { 40, 40, 30, 30, 40, 40 })
		T.equal(hall.decay > small.decay, true)
		T.equal(hall.wet <= -6 and small.wet <= -6, true)
	end)
end)

T.describe("Bundled sources", function()
	T.it("keeps the interface and fallback sounds bundled with the client", function()
		for _, source in SoundBank.SOURCES :: { [string]: string } do
			T.equal(string.sub(source, 1, 18), "rbxasset://sounds/")
		end
	end)

	T.it("has a line for every announcement, including a draw", function()
		for _, kind in { "MatchStart", "OneMinute", "LeadTaken", "LeadLost", "Victory", "Defeat", "Draw" } do
			local text = SoundBank.announcement(kind :: SoundBank.Announcement)
			T.equal(type(text) == "string" and text ~= "", true)
		end
		T.equal((SoundBank.announcement("Draw")), "DRAW")
	end)

	T.it("calls a new level with notes that rise", function()
		local notes = SoundBank.levelUp()
		T.equal(#notes > 1, true)
		for index = 2, #notes do
			T.equal(notes[index].speed > notes[index - 1].speed, true)
			T.equal(notes[index].name ~= notes[index - 1].name, true)
		end
	end)

	T.it("tells hit, headshot and kill apart", function()
		local body, head, kill = SoundBank.hit("Body"), SoundBank.hit("Head"), SoundBank.hit("Kill")
		T.equal(body.speed ~= head.speed and head.speed ~= kill.speed and body.speed ~= kill.speed, true)
	end)
end)

return T.finish()
