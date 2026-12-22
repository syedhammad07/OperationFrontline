--!strict
-- Covers the screen while the server swaps maps, so players see the next
-- map's name instead of buildings vanishing and the floor dropping away. The
-- server sets LoadingMap on the match folder for as long as the swap takes.

local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent.UiKit)

local MapCurtain = {}

local ATTRIBUTE = "LoadingMap"
local ORDER = 60 -- above every match screen and the home screen
local FADE_IN = TweenInfo.new(0.2)
local FADE_OUT = TweenInfo.new(0.5)
local HOLD_SECONDS = 0.5 -- the last parts arrive just after the server is done

function MapCurtain.start()
	local gui = UiKit.screen("MapCurtain", ORDER)
	gui.Enabled = false
	local cover = Instance.new("CanvasGroup")
	cover.Name = "Cover"
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = Color3.fromRGB(12, 14, 16)
	cover.BorderSizePixel = 0
	cover.GroupTransparency = 1
	cover.Parent = gui
	local small = UiKit.text(cover, "Small", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0.5, -42), 16)
	small.Text = "NEXT MAP"
	small.TextColor3 = UiKit.MUTED
	local name = UiKit.text(cover, "MapName", UDim2.new(1, 0, 0, 52), UDim2.new(0, 0, 0.5, -20), 44)
	name.Font = UiKit.FONT_BOLD

	task.spawn(function()
		local match = UiKit.matchFolder()
		if not match then
			return -- the test range has no maps to change
		end
		local folder: Instance = match
		local change = 0
		local function sync()
			change += 1
			local mine = change
			local map = folder:GetAttribute(ATTRIBUTE)
			if typeof(map) == "string" then
				name.Text = UiKit.escape(string.upper(map))
				gui.Enabled = true
				TweenService:Create(cover, FADE_IN, { GroupTransparency = 0 }):Play()
			elseif gui.Enabled then
				task.wait(HOLD_SECONDS)
				if change ~= mine then
					return
				end
				local fade = TweenService:Create(cover, FADE_OUT, { GroupTransparency = 1 })
				fade:Play()
				fade.Completed:Wait()
				if change == mine then
					gui.Enabled = false
				end
			end
		end
		folder:GetAttributeChangedSignal(ATTRIBUTE):Connect(sync)
		sync()
	end)
end

return MapCurtain
