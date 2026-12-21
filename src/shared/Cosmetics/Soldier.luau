--!strict
-- The soldier a player builds in Customise (docs/M7_LOOK_DESIGN.md): body,
-- face, skin tone, hair, facial hair and expression. Every option is free.
-- Faces, hair, beards and expressions are Roblox-made catalogue items; the
-- server only ever accepts the keys below, never an asset id from a client.
-- Every face was measured in Studio at 1.16 x 1.18 x 1.17 studs, so each is
-- the same headshot target.

local Soldier = {}

export type Body = "Man" | "Woman"
export type Slot = "body" | "face" | "skin" | "hair" | "facialHair" | "expression"

export type Look = {
	read body: string,
	read face: string,
	read skin: string,
	read hair: string,
	read facialHair: string,
	read expression: string,
}

export type Option = {
	read key: string,
	read name: string,
	read assetId: number?, -- catalogue item; nil = nothing (no hair, own expression)
	read body: Body?, -- faces: which body lists it; nil = both
	read beard: boolean?, -- faces with a beard built in
	read mood: number?, -- faces: the expression it comes with
	read rgb: { number }?, -- skin tones
}

local function freezeAll(list: { Option }): { Option }
	for _, option in list do
		table.freeze(option)
	end
	return table.freeze(list)
end

Soldier.BODIES = freezeAll({
	{ key = "Man", name = "Man" },
	{ key = "Woman", name = "Woman" },
})

Soldier.FACES = freezeAll({
	{ key = "Man", name = "Rookie", assetId = 10725826963, mood = 10725833199, body = "Man" },
	{ key = "Woman", name = "Rookie", assetId = 10725626210, mood = 10725638029, body = "Woman" },
	{ key = "ClassicMale", name = "Classic", assetId = 11180212350, mood = 11180270363, body = "Man" },
	{ key = "ClassicFemale", name = "Classic", assetId = 11159990982, mood = 11160023718, body = "Woman" },
	{ key = "Scar", name = "Scarred", assetId = 74295716469720, mood = 101654090668842, body = "Man" },
	{ key = "RedScar", name = "Red Scar", assetId = 74785198633210, mood = 101654090668842, body = "Man" },
	{
		key = "Daring",
		name = "Bearded",
		assetId = 97709344552035,
		mood = 79917079340265,
		body = "Man",
		beard = true,
	},
	{
		key = "DaringBlonde",
		name = "Blond Beard",
		assetId = 87840847758855,
		mood = 102294387193896,
		body = "Man",
		beard = true,
	},
	{ key = "Sly", name = "Sly", assetId = 75853796532602, mood = 129306210206691, body = "Man" },
	{ key = "Tired", name = "Tired", assetId = 107149502146344, body = "Man" },
	{ key = "Irritated", name = "Irritated", assetId = 120972839388604, mood = 80028792770592, body = "Man" },
	{ key = "Veteran", name = "Veteran", assetId = 84767188836438, mood = 93500821857204, body = "Man" },
	{ key = "BadNews", name = "Bad News", assetId = 96229607001945, mood = 132110660061380, body = "Man" },
	{ key = "Friendly", name = "Friendly", assetId = 13692975981, mood = 13692973305 },
	{ key = "Joyful", name = "Joyful", assetId = 12954264879, mood = 12954268123 },
	{ key = "Winner", name = "Winner", assetId = 11163789916, mood = 11163856931 },
})

-- Head colour (the arms wear the outfit's sleeves).
Soldier.SKINS = freezeAll({
	{ key = "Pale", name = "Pale", rgb = { 245, 214, 190 } },
	{ key = "Light", name = "Light", rgb = { 234, 192, 160 } },
	{ key = "Medium", name = "Medium", rgb = { 205, 150, 115 } },
	{ key = "Tan", name = "Tan", rgb = { 176, 124, 90 } },
	{ key = "Brown", name = "Brown", rgb = { 128, 86, 62 } },
	{ key = "Dark", name = "Dark", rgb = { 92, 62, 46 } },
})

Soldier.HAIR = freezeAll({
	{ key = "None", name = "Shaved" },
	{ key = "Brown", name = "Short Brown", assetId = 62692030 },
	{ key = "Brooding", name = "Brooding Black", assetId = 13655562 },
	{ key = "Spiked", name = "Black Spikes", assetId = 3814450142 },
	{ key = "Dashing", name = "Dashing Black", assetId = 915265974 },
	{ key = "CoolGuy", name = "Swept", assetId = 27171262 },
	{ key = "BedHair", name = "Bed Hair", assetId = 20372960 },
	{ key = "Pointy", name = "Pointy", assetId = 30332157 },
	{ key = "Samurai", name = "Top Knot", assetId = 21635620 },
	{ key = "Bob", name = "Short Bob", assetId = 2492675286 },
	{ key = "Braided", name = "Braids", assetId = 9244150641 },
	{ key = "Blonde", name = "Straight Blonde", assetId = 376526888 },
	{ key = "Auburn", name = "Straight Auburn", assetId = 3814481268 },
	{ key = "ShoulderBlonde", name = "Shoulder Blonde", assetId = 62678172 },
	{ key = "LongBrown", name = "Long Brown", assetId = 12819292 },
	{ key = "LongBlack", name = "Long Black", assetId = 1772372988 },
})

Soldier.FACIAL_HAIR = freezeAll({
	{ key = "None", name = "Clean Shaven" },
	{ key = "FullBeard", name = "Full Beard", assetId = 158066137 },
	{ key = "BlondeBeard", name = "Blond Beard", assetId = 323418594 },
	{ key = "Braided", name = "Braided Beard", assetId = 461491285 },
	{ key = "Goatee", name = "Pointed Beard", assetId = 3711336972 },
	{ key = "Moustache", name = "Moustache", assetId = 987022351 },
})

-- "Face" keeps the expression the chosen face comes with.
Soldier.EXPRESSIONS = freezeAll({
	{ key = "Face", name = "Natural" },
	{ key = "Smile", name = "Smile", assetId = 13692973305 },
	{ key = "Grin", name = "Grin", assetId = 12954268123 },
	{ key = "Confident", name = "Confident", assetId = 11163856931 },
	{ key = "Proud", name = "Proud", assetId = 102106667157830 },
	{ key = "Serious", name = "Serious", assetId = 101654090668842 },
	{ key = "Determined", name = "Determined", assetId = 79917079340265 },
	{ key = "Sly", name = "Sly", assetId = 129306210206691 },
	{ key = "Irritated", name = "Irritated", assetId = 80028792770592 },
	{ key = "Grim", name = "Grim", assetId = 132110660061380 },
	{ key = "Sad", name = "Sad", assetId = 101670914189776 },
})

Soldier.SLOTS = table.freeze({ "body", "face", "skin", "hair", "facialHair", "expression" }) :: { Slot }

local LISTS: { [Slot]: { Option } } = {
	body = Soldier.BODIES,
	face = Soldier.FACES,
	skin = Soldier.SKINS,
	hair = Soldier.HAIR,
	facialHair = Soldier.FACIAL_HAIR,
	expression = Soldier.EXPRESSIONS,
}

Soldier.DEFAULT = table.freeze({
	body = "Man",
	face = "Man",
	skin = "Light",
	hair = "Brown",
	facialHair = "None",
	expression = "Face",
}) :: Look

-- A woman starts with her own face and a short bob.
Soldier.WOMAN_DEFAULT = table.freeze({
	body = "Woman",
	face = "Woman",
	skin = "Light",
	hair = "Bob",
	facialHair = "None",
	expression = "Face",
}) :: Look

function Soldier.options(slot: Slot): { Option }
	return LISTS[slot]
end

function Soldier.option(slot: Slot, key: unknown): Option?
	local list = LISTS[slot]
	if not list or typeof(key) ~= "string" then
		return nil
	end
	for _, option in list do
		if option.key == key then
			return option
		end
	end
	return nil
end

-- The faces a body can wear: its own, then the ones for both.
function Soldier.facesFor(body: string): { Option }
	local own, shared = {}, {}
	for _, face in Soldier.FACES do
		if face.body == body then
			table.insert(own, face)
		elseif face.body == nil then
			table.insert(shared, face)
		end
	end
	for _, face in shared do
		table.insert(own, face)
	end
	return own
end

-- A valid look from anything. A missing or unknown field falls back to the
-- body's default; a face for the other body falls back to this body's
-- default face; a face with a beard built in drops any beard accessory.
function Soldier.sanitize(raw: unknown): Look
	local data: { [string]: unknown } = if typeof(raw) == "table" then raw :: any else {}
	local body = if Soldier.option("body", data.body) then data.body :: string else Soldier.DEFAULT.body
	local defaults: { [string]: string } = (
		if body == "Woman" then Soldier.WOMAN_DEFAULT else Soldier.DEFAULT
	) :: any
	local look: { [string]: string } = {}
	for _, slot in Soldier.SLOTS do
		local option = Soldier.option(slot, data[slot])
		look[slot] = if option then option.key else defaults[slot]
	end
	local face = Soldier.option("face", look.face) :: Option
	if face.body ~= nil and face.body ~= body then
		look.face = defaults.face
		face = Soldier.option("face", look.face) :: Option
	end
	if face.beard then
		look.facialHair = "None"
	end
	return table.freeze(look) :: any
end

-- A random look (bots).
function Soldier.random(rng: Random): Look
	local function pick(list: { Option }): string
		return list[rng:NextInteger(1, #list)].key
	end
	local body = pick(Soldier.BODIES)
	return Soldier.sanitize({
		body = body,
		face = pick(Soldier.facesFor(body)),
		skin = pick(Soldier.SKINS),
		hair = pick(Soldier.HAIR),
		facialHair = if body == "Man" and rng:NextNumber() < 0.4 then pick(Soldier.FACIAL_HAIR) else "None",
		expression = if rng:NextNumber() < 0.6 then "Face" else pick(Soldier.EXPRESSIONS),
	})
end

-- One string per distinct look (cache key).
function Soldier.key(look: Look): string
	return `{look.body}/{look.face}/{look.skin}/{look.hair}/{look.facialHair}/{look.expression}`
end

-- The catalogue ids a valid look wears (nil where nothing is worn).
function Soldier.assets(look: Look): { head: number, mood: number?, hair: number?, facialHair: number? }
	local face = Soldier.option("face", look.face) :: Option
	local expression = Soldier.option("expression", look.expression) :: Option
	local hair = Soldier.option("hair", look.hair) :: Option
	local beard = Soldier.option("facialHair", look.facialHair) :: Option
	return {
		head = face.assetId :: number,
		mood = if expression.assetId then expression.assetId else face.mood,
		hair = hair.assetId,
		facialHair = if face.beard then nil else beard.assetId,
	}
end

function Soldier.skinRgb(look: Look): { number }
	return (Soldier.option("skin", look.skin) :: Option).rgb :: { number }
end

return Soldier
