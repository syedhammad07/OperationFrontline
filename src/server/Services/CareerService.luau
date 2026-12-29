--!strict
-- The player-facing side of progression (docs/M5_DESIGN.md):
--   * UnlockWeapon: spend Merits to unlock a gun before its level;
--   * OpenCrate: open a free supply crate (odds in Shared/Progression/Rewards);
--   * EquipCosmetic: put an owned skin on a gun, wear an owned outfit, or
--     equip headgear, a calling card, title, kill effect or charm (M6); the card, title
--     and effect are mirrored in player attributes for other clients;
--   * BuyCosmetic: spend Merits on a cosmetic that has a price (sight colours);
--   * SaveSettings: the player's settings (Shared/Settings), saved in the profile;
--   * Robux Merit packs and level skips (developer products,
--     Shared/Progression/MeritPacks and LevelSkips);
--   * the equipped outfit on every spawned character: uniform colours on the
--     body, the player's clothing removed, and a team-colour armband.
-- Every request is shape-checked (Validate), rate limited and then decided by
-- Career against the server's copy of the profile; the client only asks.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Career = require(ReplicatedStorage.Shared.Progression.Career)
local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)
local SoldierGear = require(ReplicatedStorage.Shared.Cosmetics.SoldierGear)
local SoldierKit = require(ReplicatedStorage.Shared.Cosmetics.SoldierKit)
local LevelSkips = require(ReplicatedStorage.Shared.Progression.LevelSkips)
local MeritPacks = require(ReplicatedStorage.Shared.Progression.MeritPacks)
local RateLimiter = require(ReplicatedStorage.Shared.Net.RateLimiter)
local Profile = require(ReplicatedStorage.Shared.Progression.Profile)
local Registry = require(ReplicatedStorage.Shared.Weapons.Registry)
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Settings = require(ReplicatedStorage.Shared.Settings.Settings)
local Soldier = require(ReplicatedStorage.Shared.Cosmetics.Soldier)
local Validate = require(ReplicatedStorage.Shared.Net.Validate)

local AnalyticsReporter = require(script.Parent.AnalyticsReporter)
local ProgressionService = require(script.Parent.ProgressionService)
local SoldierBuild = require(script.Parent.SoldierBuild)
local SoldierService = require(script.Parent.SoldierService)

local CareerService = {}

local ARMBAND_NAME = "Armband"
local CLOTHING_CLASSES = { "Shirt", "Pants", "ShirtGraphic" }

local unlockLimiter = RateLimiter.new({ capacity = 3, refillPerSecond = 0.5 })
local crateLimiter = RateLimiter.new({ capacity = 3, refillPerSecond = 1 })
local buyLimiter = RateLimiter.new({ capacity = 3, refillPerSecond = 0.5 })
local equipLimiter = RateLimiter.new({ capacity = 8, refillPerSecond = 2 })
-- The client sends settings a moment after the last change; this allows bursts.
local settingsLimiter = RateLimiter.new({ capacity = 4, refillPerSecond = 0.5 })
-- Each soldier change rebuilds a preview model (and the live character).
local soldierLimiter = RateLimiter.new({ capacity = 4, refillPerSecond = 1 })
local rng = Random.new()
local remotes: {
	unlock: RemoteEvent?,
	crate: RemoteEvent?,
	equip: RemoteEvent?,
	buy: RemoteEvent?,
	soldier: RemoteEvent?,
} =
	{}

local function allowed(limiter: RateLimiter.Limiter, player: Player): boolean
	return RateLimiter.tryConsume(limiter, tostring(player.UserId), Workspace:GetServerTimeNow())
end

-- Outfits -------------------------------------------------------------------

local function kitFor(player: Player): SoldierKit.Kit
	local profile = ProgressionService.profile(player)
	return SoldierKit.of(
		if profile then profile.equipped.outfit else Catalog.DEFAULT_OUTFIT,
		if profile then profile.equipped.headgear else ""
	)
end

local function isClothing(instance: Instance): boolean
	for _, class in CLOTHING_CLASSES do
		if instance:IsA(class) then
			return true
		end
	end
	return false
end

local function paintBody(character: Model, kit: SoldierKit.Kit)
	local colors = character:FindFirstChildOfClass("BodyColors")
	if not colors then
		colors = Instance.new("BodyColors")
		colors.Parent = character
	end
	local body = colors :: BodyColors
	local shirt, pants = kit.shirt, kit.pants
	body.TorsoColor3 = shirt
	body.LeftArmColor3 = shirt
	body.RightArmColor3 = shirt
	body.LeftLegColor3 = pants
	body.RightLegColor3 = pants
end

-- A thin band on the left upper arm in the team's colour, so teams read at a
-- glance whatever the outfit. It never collides and raycasts pass through it.
local function fitArmband(player: Player, character: Model)
	local old = character:FindFirstChild(ARMBAND_NAME)
	if old then
		old:Destroy()
	end
	local arm = character:FindFirstChild("LeftUpperArm") or character:FindFirstChild("Left Arm")
	if not arm or not arm:IsA("BasePart") then
		return
	end
	local band = Instance.new("Part")
	band.Name = ARMBAND_NAME
	band.Size = Vector3.new(arm.Size.X * 1.08, arm.Size.Y * 0.22, arm.Size.Z * 1.08)
	band.Color = if player.Team then player.TeamColor.Color else Color3.new(1, 1, 1)
	band.Material = Enum.Material.SmoothPlastic
	band.CanCollide = false
	band.CanQuery = false
	band.CanTouch = false
	band.Massless = true
	band.CastShadow = false
	band.CFrame = arm.CFrame * CFrame.new(0, arm.Size.Y * 0.18, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = arm
	weld.Part1 = band
	weld.Parent = band
	band.Parent = character
end

local function dressCharacter(player: Player, character: Model)
	local kit = kitFor(player)
	for _, child in character:GetChildren() do
		if isClothing(child) then
			child:Destroy()
		end
	end
	paintBody(character, kit)
	SoldierBuild.apply(character)
	SoldierGear.fit(character, kit)
	fitArmband(player, character)
end

-- Soldiers (M7) -------------------------------------------------------------

local function soldierFor(player: Player): Soldier.Look
	local profile = ProgressionService.profile(player)
	return if profile then profile.equipped.soldier else Soldier.DEFAULT
end

-- The description a player spawns with (SpawnService).
function CareerService.describe(player: Player): HumanoidDescription?
	return SoldierService.describe(soldierFor(player), kitFor(player))
end

-- Puts the player's current soldier on their live character, if any.
local function refreshSoldier(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local ok, message = pcall(function()
		humanoid:ApplyDescriptionAsync(CareerService.describe(player) :: HumanoidDescription)
	end)
	if not ok then
		warn(`[CareerService] dressing {player.Name} as their soldier failed: {message}`)
	elseif player.Character == character then
		dressCharacter(player, character :: Model)
	end
end

local function onEquipSoldier(player: Player, raw: unknown)
	local look = Validate.equipSoldier(raw)
	local remote = remotes.soldier
	if not look or not remote or not allowed(soldierLimiter, player) then
		return
	end
	local changed = false
	local ok, message = ProgressionService.update(player, function(profile)
		local updated = Career.equipSoldier(profile, look)
		changed = updated ~= nil
		return updated, if updated then nil else "unchanged"
	end)
	local saved = ok or message == "unchanged"
	remote:FireClient(player, saved, if saved then nil else message)
	SoldierService.showPreview(
		player,
		if saved then soldierFor(player) else Soldier.sanitize(look),
		kitFor(player)
	)
	if changed then
		task.spawn(refreshSoldier, player)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	SoldierService.harden(character)
	-- The avatar's clothing and body colours can arrive after the character.
	character.ChildAdded:Connect(function(child)
		if isClothing(child) then
			task.defer(child.Destroy, child)
		elseif child:IsA("BodyColors") then
			task.defer(paintBody, character, kitFor(player))
		elseif child.Name == "Head" and child:IsA("BasePart") then
			-- Roblox swaps the head just after the character arrives, and a hat
			-- welded to the old one would fall off the map.
			task.defer(SoldierGear.fit, character, kitFor(player), false)
		end
	end)
	dressCharacter(player, character)
end

-- Requests ------------------------------------------------------------------

local function onUnlockWeapon(player: Player, rawWeaponId: unknown)
	local weaponId = Validate.unlockWeapon(rawWeaponId)
	local remote = remotes.unlock
	if not weaponId or not remote or not allowed(unlockLimiter, player) then
		return
	end
	local before = ProgressionService.profile(player)
	local ok, message = ProgressionService.update(player, function(profile)
		return Career.unlockWeapon(profile, weaponId)
	end)
	local after = ProgressionService.profile(player)
	if ok and before and after then
		AnalyticsReporter.merits(player, after.merits - before.merits, after.merits, "Shop", weaponId)
	end
	remote:FireClient(player, weaponId, ok, message)
end

local function onOpenCrate(player: Player)
	local remote = remotes.crate
	if not remote or not allowed(crateLimiter, player) then
		return
	end
	local result: Career.CrateResult? = nil
	local rarityRoll, itemRoll = rng:NextNumber(), rng:NextNumber()
	local ok, message = ProgressionService.update(player, function(profile)
		local updated, opened = Career.openCrate(profile, rarityRoll, itemRoll)
		result = opened
		return updated, if updated then nil else "no crates to open"
	end)
	remote:FireClient(player, if ok then result else nil, message)
end

-- Card, title, kill effect and gun skins (Skin_<weaponId>) as player
-- attributes, for other clients to draw.
local function publishCosmetics(player: Player)
	local profile = ProgressionService.profile(player)
	local equipped = if profile then profile.equipped else nil
	player:SetAttribute("Card", if equipped then equipped.card else Catalog.DEFAULT_CARD)
	player:SetAttribute("Title", if equipped then equipped.title else Catalog.DEFAULT_TITLE)
	player:SetAttribute(
		"KillEffect",
		if equipped and equipped.killEffect ~= "" then equipped.killEffect else nil
	)
	for _, config in Registry.all() do
		player:SetAttribute(`Skin_{config.id}`, if equipped then equipped.skins[config.id] else nil)
	end
end

local function onEquipCosmetic(player: Player, rawKind: unknown, rawId: unknown, rawWeaponId: unknown)
	local kind, id, weaponId = Validate.equipCosmetic(rawKind, rawId, rawWeaponId)
	local remote = remotes.equip
	if not kind or not id or not remote or not allowed(equipLimiter, player) then
		return
	end
	local ok, message = ProgressionService.update(player, function(profile)
		local updated
		if kind == "Outfit" then
			updated = Career.equipOutfit(profile, id)
		elseif kind == "Skin" then
			updated = Career.equipSkin(profile, weaponId :: string, if id == "" then nil else id)
		else
			updated = Career.equipItem(profile, kind :: Catalog.Kind, id)
		end
		return updated, if updated then nil else "you don't own that yet"
	end)
	remote:FireClient(player, ok, message)
	if ok and (kind == "Outfit" or kind == "Headgear") then
		SoldierService.showPreview(player, soldierFor(player), kitFor(player))
		if kind == "Headgear" then
			task.spawn(refreshSoldier, player) -- a hat also hides or brings back the hair
		elseif player.Character then
			dressCharacter(player, player.Character)
		end
	end
	if ok then
		publishCosmetics(player)
	end
end

local function onBuyCosmetic(player: Player, rawKind: unknown, rawId: unknown)
	local kind, id = Validate.buyCosmetic(rawKind, rawId)
	local remote = remotes.buy
	if not kind or not id or not remote or not allowed(buyLimiter, player) then
		return
	end
	local before = ProgressionService.profile(player)
	local ok, message = ProgressionService.update(player, function(profile)
		return Career.buyItem(profile, kind :: Catalog.Kind, id)
	end)
	local after = ProgressionService.profile(player)
	if ok and before and after then
		AnalyticsReporter.merits(player, after.merits - before.merits, after.merits, "Shop", `{kind}_{id}`)
	end
	remote:FireClient(player, ok, message)
end

local function onSaveSettings(player: Player, raw: unknown)
	if not Settings.isPlausible(raw) or not allowed(settingsLimiter, player) then
		return
	end
	local cleaned = Settings.clean(raw)
	ProgressionService.update(player, function(profile)
		return Profile.edit(profile, function(u)
			u.settings = cleaned
		end), nil
	end)
end

-- Robux ---------------------------------------------------------------------

local function processReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local pack = MeritPacks.forProduct(info.ProductId)
	local skip = LevelSkips.forProduct(info.ProductId)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not (pack or skip) or not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- retried when they rejoin
	end
	local before = ProgressionService.profile(player)
	local receiptId = tostring(info.PurchaseId)
	local decision = ProgressionService.grantPurchase(player, function(profile)
		local updated = if skip
			then Career.grantSkip(profile, receiptId, skip.levels)
			else Career.grantPurchase(profile, receiptId, (pack :: MeritPacks.Pack).merits)
		return updated
	end)
	local after = ProgressionService.profile(player)
	if before and after and after.merits > before.merits then
		local gained = after.merits - before.merits
		AnalyticsReporter.merits(
			player,
			gained,
			after.merits,
			"IAP",
			if skip then "LevelSkip" else "MeritPack"
		)
	end
	return decision
end

-- Players -------------------------------------------------------------------

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

local function onPlayerRemoving(player: Player)
	local key = tostring(player.UserId)
	RateLimiter.forget(unlockLimiter, key)
	RateLimiter.forget(crateLimiter, key)
	RateLimiter.forget(equipLimiter, key)
	RateLimiter.forget(buyLimiter, key)
	RateLimiter.forget(settingsLimiter, key)
	RateLimiter.forget(soldierLimiter, key)
	SoldierService.forget(player)
	AnalyticsReporter.forget(player)
end

function CareerService.start()
	remotes.unlock = Remotes.event("UnlockWeapon")
	remotes.crate = Remotes.event("OpenCrate")
	remotes.equip = Remotes.event("EquipCosmetic")
	Remotes.event("UnlockWeapon").OnServerEvent:Connect(onUnlockWeapon)
	Remotes.event("OpenCrate").OnServerEvent:Connect(onOpenCrate)
	Remotes.event("EquipCosmetic").OnServerEvent:Connect(onEquipCosmetic)
	remotes.buy = Remotes.event("BuyCosmetic")
	Remotes.event("BuyCosmetic").OnServerEvent:Connect(onBuyCosmetic)
	Remotes.event("SaveSettings").OnServerEvent:Connect(onSaveSettings)
	remotes.soldier = Remotes.event("EquipSoldier")
	Remotes.event("EquipSoldier").OnServerEvent:Connect(onEquipSoldier)
	MarketplaceService.ProcessReceipt = processReceipt
	-- The profile can load after the first spawn; dress again once it has.
	ProgressionService.onLoaded(function(player, profile)
		if profile.matches == 0 and player:GetAttribute("SaveStatus") ~= "Off" then
			AnalyticsReporter.newcomer(player)
		end
		publishCosmetics(player)
		if player.Character then
			task.spawn(refreshSoldier, player) -- their saved soldier, not the default
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return CareerService
