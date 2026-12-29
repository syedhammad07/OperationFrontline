--!strict
-- A passport stamp, drawn in ink on paper: the city, its country and the map,
-- in that city's own colour and outline. Used by the passport page and by the
-- results screen, which presses a new one on after a win.

local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passport = require(ReplicatedStorage.Shared.Progression.Passport)

local AudioController = require(script.Parent.Parent.Audio.AudioController)
local UiKit = require(script.Parent.UiKit)

local StampMark = {}

StampMark.PAPER = Color3.fromRGB(214, 222, 216)
StampMark.PENCIL = Color3.fromRGB(104, 114, 110) -- printed words, and cities not won yet
StampMark.WIDTH, StampMark.HEIGHT = 132, 76
local PRESS = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local PRESS_FROM = 1.7 -- times its size, before it lands
local ROUNDING: { [Passport.Shape]: UDim } = {
	Box = UDim.new(0, 3),
	Round = UDim.new(0.5, 0),
	Ticket = UDim.new(0, 16),
}

-- Words on paper: no dark edge around the letters.
function StampMark.print(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	position: UDim2,
	textSize: number,
	colour: Color3
): TextLabel
	local label = UiKit.text(parent, name, size, position, textSize)
	label.TextStrokeTransparency = 1
	label.TextColor3 = colour
	label.Text = UiKit.escape(text)
	return label
end

local function outline(
	parent: GuiObject,
	shape: Passport.Shape,
	colour: Color3,
	thickness: number,
	fade: number
)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = ROUNDING[shape]
	corner.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = colour
	stroke.Thickness = thickness
	stroke.Transparency = fade
	stroke.Parent = parent
end

-- Draws one stamp centred on `position`. `fade` is 0 for fresh ink; older
-- stamps under a newer one are drawn fainter.
function StampMark.draw(
	parent: Instance,
	city: Passport.City,
	position: UDim2,
	rotation: number,
	fade: number
): Frame
	local ink = Color3.fromRGB(city.ink[1], city.ink[2], city.ink[3])
	local mark = Instance.new("Frame")
	mark.Name = "Stamp"
	mark.BackgroundTransparency = 1
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = position
	mark.Rotation = rotation
	mark.Size = UDim2.fromOffset(StampMark.WIDTH, StampMark.HEIGHT)
	mark.Parent = parent
	outline(mark, city.shape, ink, 3, fade)
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundTransparency = 1
	inner.Position = UDim2.fromOffset(5, 5)
	inner.Size = UDim2.new(1, -10, 1, -10)
	inner.Parent = mark
	outline(inner, city.shape, ink, 1, fade)
	if fade > 0 then
		return mark -- only the outline of an older stamp shows around the newest
	end
	StampMark.print(mark, "Country", city.country, UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 10), 12, ink)
	local name =
		StampMark.print(mark, "City", city.city, UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 23), 25, ink)
	name.Font = UiKit.FONT_DISPLAY
	StampMark.print(mark, "Map", city.map, UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 52), 12, ink)
	return mark
end

-- How many wins in this city, in the corner of its square ("x3").
function StampMark.count(parent: Instance, count: number)
	if count < 2 then
		return
	end
	local label = StampMark.print(
		parent,
		"Count",
		`x{UiKit.thousands(count)}`,
		UDim2.fromOffset(60, 20),
		UDim2.new(1, -66, 1, -22),
		17,
		Color3.fromRGB(40, 46, 44)
	)
	label.Font = UiKit.FONT_BOLD
	label.TextXAlignment = Enum.TextXAlignment.Right
end

-- Brings a stamp down on the paper, with a thud as it lands.
function StampMark.press(mark: Frame, delaySeconds: number)
	mark.Visible = false
	local scale = Instance.new("UIScale")
	scale.Scale = PRESS_FROM
	scale.Parent = mark
	task.delay(delaySeconds, function()
		if not mark:IsDescendantOf(game) then
			return -- the results were closed or replaced meanwhile
		end
		mark.Visible = true
		local tween = TweenService:Create(scale, PRESS, { Scale = 1 })
		tween.Completed:Once(function()
			AudioController.prop("WallStick")
		end)
		tween:Play()
	end)
end

return StampMark
