--!strict
-- The view through a magnifying scope: a round window with a thin reticle and
-- black around it. Shown once the eye reaches the scope (WeaponController),
-- while the gun model itself is hidden. Built from plain frames, no images.

local Players = game:GetService("Players")

local ScopeOverlay = {}

local WINDOW = 0.92 -- of the screen's height
local BLACK = Color3.new(0, 0, 0)
local LINE = Color3.fromRGB(15, 15, 15)
local TIP = 0.03 -- of the window: the lit inner end of each line

type Elements = { gui: ScreenGui, window: Frame, ring: UIStroke, bars: { Frame }, lights: { Frame } }
local elements: Elements? = nil
local lit = Color3.fromRGB(255, 60, 50) -- the player's sight colour

local function frame(parent: Instance, name: string, color: Color3): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function build(): Elements
	local gui = Instance.new("ScreenGui")
	gui.Name = "ScopeOverlay"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -5 -- under the HUD
	gui.Enabled = false
	local window = frame(gui, "Window", BLACK)
	window.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = window
	local ring = Instance.new("UIStroke")
	ring.Color = BLACK
	ring.Parent = window
	for _, spec in
		{
			{ UDim2.new(0.44, 0, 0, 2), UDim2.fromScale(0.22, 0.5) },
			{ UDim2.new(0.44, 0, 0, 2), UDim2.fromScale(0.78, 0.5) },
			{ UDim2.new(0, 2, 0.44, 0), UDim2.fromScale(0.5, 0.22) },
			{ UDim2.new(0, 2, 0.44, 0), UDim2.fromScale(0.5, 0.78) },
		}
	do
		local line = frame(window, "Line", LINE)
		line.Size, line.Position = spec[1], spec[2]
	end
	local lights = {}
	for _, spec in
		{
			{ UDim2.new(TIP, 0, 0, 2), UDim2.fromScale(0.44 - TIP / 2, 0.5) },
			{ UDim2.new(TIP, 0, 0, 2), UDim2.fromScale(0.56 + TIP / 2, 0.5) },
			{ UDim2.new(0, 2, TIP, 0), UDim2.fromScale(0.5, 0.56 + TIP / 2) },
			{ UDim2.fromOffset(4, 4), UDim2.fromScale(0.5, 0.5) },
		}
	do
		local light = frame(window, "Light", lit)
		light.Size, light.Position = spec[1], spec[2]
		table.insert(lights, light)
	end
	local bars = {}
	for _, name in { "Left", "Right", "Top", "Bottom" } do
		table.insert(bars, frame(gui, name, BLACK))
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return { gui = gui, window = window, ring = ring, bars = bars, lights = lights }
end

-- Sizes the window to the screen; the ring hides the corners of its square
-- and the bars hide everything outside it.
local function fit(ui: Elements)
	local size = ui.gui.AbsoluteSize
	local side = math.floor(math.min(size.X, size.Y) * WINDOW)
	ui.window.Size = UDim2.fromOffset(side, side)
	local ring = math.ceil(side * 0.22)
	ui.ring.Thickness = ring
	local wide = math.max((size.X - side) / 2, 0)
	local tall = math.max((size.Y - side) / 2, 0)
	local left, right, top, bottom = ui.bars[1], ui.bars[2], ui.bars[3], ui.bars[4]
	for _, bar in { left, right } do
		bar.AnchorPoint = Vector2.new(if bar == left then 0 else 1, 0)
		bar.Position = UDim2.fromScale(if bar == left then 0 else 1, 0)
		bar.Size = UDim2.new(0, wide, 1, 0)
	end
	for _, bar in { top, bottom } do
		bar.AnchorPoint = Vector2.new(0, if bar == top then 0 else 1)
		bar.Position = UDim2.fromScale(0, if bar == top then 0 else 1)
		bar.Size = UDim2.new(1, 0, 0, tall)
	end
end

function ScopeOverlay.setColor(color: Color3)
	lit = color
	if elements then
		for _, light in elements.lights do
			light.BackgroundColor3 = color
		end
	end
end

function ScopeOverlay.set(shown: boolean)
	if not elements and not shown then
		return
	end
	local ui = elements or build()
	elements = ui
	if shown then
		fit(ui)
	end
	if ui.gui.Enabled ~= shown then
		ui.gui.Enabled = shown
	end
end

return ScopeOverlay
