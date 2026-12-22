--!strict
-- The first thing a joining player sees: the game's name, a progress bar and
-- a tip, in place of Roblox's default loading screen. Lives in
-- ReplicatedFirst, so it runs before anything else has arrived and cannot use
-- the shared modules. It covers the freeze while the map and the game's
-- scripts arrive, and fades out once the client says it is ready.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ACCENT = Color3.fromRGB(255, 200, 60)
local BACKGROUND = Color3.fromRGB(12, 14, 16)
local TEXT = Color3.fromRGB(235, 235, 230)
local MUTED = Color3.fromRGB(160, 160, 155)
local READY_ATTRIBUTE = "ClientReady" -- set by Main.client once every screen exists
local TIMEOUT_SECONDS = 25 -- never trap a player behind this screen
local FADE_SECONDS = 0.35
local POLL_SECONDS = 0.1
local SETTLE_FRAMES = 3 -- let the first heavy frames pass under cover
local TIPS = {
	"Enemies have a red outline. Team-mates do not.",
	"Double-tap Shift for a burst of speed.",
	"Crouch while sprinting to slide.",
	"Every gun has its own recoil. Short bursts keep it on target.",
	"Health comes back 5 seconds after you were last hit.",
}

local player = Players.LocalPlayer

local function label(parent: Instance, text: string, size: number, y: number, color: Color3): TextLabel
	local created = Instance.new("TextLabel")
	created.BackgroundTransparency = 1
	created.AnchorPoint = Vector2.new(0.5, 0.5)
	created.Position = UDim2.new(0.5, 0, 0.5, y)
	created.Size = UDim2.new(0.9, 0, 0, size + 8)
	created.Font = Enum.Font.GothamBold
	created.TextSize = size
	created.TextColor3 = color
	created.Text = text
	created.Parent = parent
	return created
end

local gui = Instance.new("ScreenGui")
gui.Name = "JoinScreen"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
local cover = Instance.new("CanvasGroup")
cover.Name = "Cover"
cover.Size = UDim2.fromScale(1, 1)
cover.BackgroundColor3 = BACKGROUND
cover.BorderSizePixel = 0
cover.Parent = gui
label(cover, "OPERATION: FRONTLINE", 40, -40, TEXT)
local status = label(cover, "Connecting", 16, 44, MUTED)
status.Font = Enum.Font.GothamMedium
local tip = label(cover, TIPS[math.random(#TIPS)], 16, 110, MUTED)
tip.Font = Enum.Font.GothamMedium
local track = Instance.new("Frame")
track.Name = "Track"
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.new(0.5, 0, 0.5, 14)
track.Size = UDim2.fromOffset(320, 4)
track.BackgroundColor3 = Color3.fromRGB(50, 52, 56)
track.BorderSizePixel = 0
track.Parent = cover
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Size = UDim2.fromScale(0, 1)
fill.BackgroundColor3 = ACCENT
fill.BorderSizePixel = 0
fill.Parent = track
gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function progress(fraction: number, text: string)
	status.Text = text
	TweenService:Create(fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(fraction, 1) }):Play()
end

local startedAt = os.clock()
local function waitFor(done: () -> boolean)
	while not done() and os.clock() - startedAt < TIMEOUT_SECONDS do
		task.wait(POLL_SECONDS)
	end
end

progress(0.2, "Loading the map")
waitFor(function()
	return Workspace:FindFirstChild("Map") ~= nil
end)
progress(0.55, "Loading the game")
waitFor(function()
	return game:IsLoaded()
end)
progress(0.8, "Getting your loadout")
waitFor(function()
	return player:GetAttribute(READY_ATTRIBUTE) == true
end)
progress(1, "Ready")
for _ = 1, SETTLE_FRAMES do
	task.wait()
end
local fade = TweenService:Create(cover, TweenInfo.new(FADE_SECONDS), { GroupTransparency = 1 })
fade:Play()
fade.Completed:Wait()
gui:Destroy()
