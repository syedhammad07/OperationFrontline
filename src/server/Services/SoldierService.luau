--!strict
-- Soldier characters from a look (docs/M7_LOOK_DESIGN.md):
--   * describe: the HumanoidDescription players spawn with: the look's head,
--     hair, facial hair and expression, the uniform's colours, the head in
--     the skin tone, and the same body and scales for everyone;
--   * harden: hair and beards never collide or take a bullet, so a shot
--     through them reaches the Head; flying debris passes through the body;
--   * model: a ready-built soldier (bots), from a small cache of templates;
--   * showPreview: the model a player sees in Customise, parented to
--     ReplicatedStorage.SoldierPreviews under the player's UserId.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(ReplicatedStorage.Shared.Combat.CollisionGroups)
local Soldier = require(ReplicatedStorage.Shared.Cosmetics.Soldier)
local SoldierGear = require(ReplicatedStorage.Shared.Cosmetics.SoldierGear)
local SoldierKit = require(ReplicatedStorage.Shared.Cosmetics.SoldierKit)

local SoldierBuild = require(script.Parent.SoldierBuild)

local SoldierService = {}

type Kit = SoldierKit.Kit

local PREVIEW_FOLDER = "SoldierPreviews"
local CACHE_LIMIT = 24

PhysicsService:RegisterCollisionGroup(CollisionGroups.SOLDIERS)
PhysicsService:RegisterCollisionGroup(CollisionGroups.DEBRIS)
PhysicsService:CollisionGroupSetCollidable(CollisionGroups.SOLDIERS, CollisionGroups.DEBRIS, false)
PhysicsService:CollisionGroupSetCollidable(CollisionGroups.DEBRIS, CollisionGroups.DEBRIS, false)

local templates: { [string]: Model } = {}
local templateCount = 0
local previewGeneration: { [Player]: number } = {}

local function rgb(triple: { number }): Color3
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

function SoldierService.describe(look: Soldier.Look, kit: Kit): HumanoidDescription
	local assets = Soldier.assets(look)
	local description = Instance.new("HumanoidDescription")
	description.Head = assets.head
	description.MoodAnimation = assets.mood or 0
	-- Under a hat or a mask, hair and beards would stick through.
	description.HairAccessory = if assets.hair and not SoldierKit.hidesHair(kit)
		then tostring(assets.hair)
		else ""
	description.FaceAccessory = if assets.facialHair and not SoldierKit.hidesBeard(kit)
		then tostring(assets.facialHair)
		else ""
	description.HeadColor = rgb(Soldier.skinRgb(look))
	description.TorsoColor = kit.shirt
	description.LeftArmColor = kit.shirt
	description.RightArmColor = kit.shirt
	description.LeftLegColor = kit.pants
	description.RightLegColor = kit.pants
	-- One body for everyone: hitboxes differ only by the head mesh, and every
	-- face was measured at the same size.
	description.HeightScale = 1
	description.WidthScale = 1
	description.DepthScale = 1
	description.HeadScale = 1
	description.BodyTypeScale = 0
	description.ProportionScale = 0
	return description
end

local function hardenPart(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	instance.CollisionGroup = CollisionGroups.SOLDIERS
	if instance.Parent and instance.Parent:IsA("Accessory") then
		instance.CanQuery = false
		instance.CanTouch = false
		instance.CanCollide = false
		instance.Massless = true
	end
end

function SoldierService.harden(character: Model)
	for _, descendant in character:GetDescendants() do
		hardenPart(descendant)
	end
	character.DescendantAdded:Connect(hardenPart)
end

local function template(look: Soldier.Look, kit: Kit): Model
	local key = `{Soldier.key(look)}|{SoldierKit.key(kit)}`
	local cached = templates[key]
	if cached then
		return cached
	end
	local built = Players:CreateHumanoidModelFromDescriptionAsync(
		SoldierService.describe(look, kit),
		Enum.HumanoidRigType.R15
	)
	SoldierBuild.apply(built)
	SoldierGear.fit(built, kit)
	if templateCount >= CACHE_LIMIT then
		for oldKey, old in templates do
			old:Destroy()
			templates[oldKey] = nil
			templateCount -= 1
			break
		end
	end
	templates[key] = built
	templateCount += 1
	return built
end

-- A new soldier model (yields the first time a look is built).
function SoldierService.model(look: Soldier.Look, kit: Kit): Model
	local clone = template(look, kit):Clone()
	SoldierService.harden(clone)
	return clone
end

-- A freshly built model has never been stepped by physics, so each
-- accessory's handle still sits at the origin: move it to where its weld
-- holds it. Needed before anchoring (the preview), where no weld ever runs.
local function seatAccessories(model: Model)
	for _, accessory in model:GetChildren() do
		local handle = if accessory:IsA("Accessory") then accessory:FindFirstChild("Handle") else nil
		local weld = handle and handle:FindFirstChildWhichIsA("JointInstance")
		if not handle or not handle:IsA("BasePart") or not weld then
			continue
		end
		if weld.Part0 == handle and weld.Part1 then
			handle.CFrame = weld.Part1.CFrame * weld.C1 * weld.C0:Inverse()
		elseif weld.Part1 == handle and weld.Part0 then
			handle.CFrame = weld.Part0.CFrame * weld.C0 * weld.C1:Inverse()
		end
	end
end

local function previewFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild(PREVIEW_FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = PREVIEW_FOLDER
		folder.Parent = ReplicatedStorage
	end
	return folder :: Folder
end

-- Rebuilds the player's preview model. Only the newest request lands.
function SoldierService.showPreview(player: Player, look: Soldier.Look, kit: Kit)
	local mine = (previewGeneration[player] or 0) + 1
	previewGeneration[player] = mine
	task.spawn(function()
		local ok, result = pcall(SoldierService.model, look, kit)
		if not ok then
			warn(`[SoldierService] preview for {player.Name} failed: {result}`)
			return
		end
		local model = result :: Model
		if previewGeneration[player] ~= mine or player.Parent ~= Players then
			model:Destroy()
			return
		end
		seatAccessories(model)
		for _, descendant in model:GetDescendants() do
			-- Kept (disabled) for the mood animation the client plays.
			if descendant:IsA("BaseScript") then
				descendant.Enabled = false
			elseif descendant:IsA("BasePart") then
				descendant.Anchored = true
			end
		end
		model.Name = tostring(player.UserId)
		model:SetAttribute("Look", Soldier.key(look))
		local folder = previewFolder()
		local old = folder:FindFirstChild(model.Name)
		if old then
			old:Destroy()
		end
		model.Parent = folder
	end)
end

function SoldierService.forget(player: Player)
	previewGeneration[player] = nil
	local folder = ReplicatedStorage:FindFirstChild(PREVIEW_FOLDER)
	local old = folder and folder:FindFirstChild(tostring(player.UserId))
	if old then
		old:Destroy()
	end
end

return SoldierService
