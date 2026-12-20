--!strict
-- Draws a calling card (docs/M6_DESIGN.md, Customisation): the banner in the
-- card's two colours and pattern, the player's name, their equipped title
-- under it in the title's colour, the card's motto and an optional level
-- badge. Used on the home screen, the Customise page and the "Killed by" card.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Cosmetics.Catalog)

local UiKit = require(script.Parent.UiKit)

local CardView = {}

export type Options = {
	cardId: string?,
	titleId: string?,
	name: string,
	level: number?,
}

local function rgb(triple: { number }?, fallback: Color3): Color3
	if not triple then
		return fallback
	end
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

local function stripe(parent: Instance, color: Color3, size: UDim2, position: UDim2, rotation: number)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 0.15
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = size
	f.Position = position
	f.Rotation = rotation
	f.Parent = parent
end

local function hardGradient(parent: Instance, a: Color3, b: Color3, rotation: number)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, a),
		ColorSequenceKeypoint.new(0.55, a),
		ColorSequenceKeypoint.new(0.551, b),
		ColorSequenceKeypoint.new(1, b),
	})
	gradient.Rotation = rotation
	gradient.Parent = parent
end

local function gridLine(parent: Instance, color: Color3, size: UDim2, position: UDim2)
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.BackgroundColor3 = color
	line.BackgroundTransparency = 0.5
	line.Size = size
	line.Position = position
	line.Parent = parent
end

local function pattern(banner: Frame, style: string, a: Color3, b: Color3)
	if style == "Split" or style == "Diagonal" then
		banner.BackgroundColor3 = Color3.new(1, 1, 1)
		hardGradient(banner, a, b, if style == "Diagonal" then 25 else 0)
		return
	end
	banner.BackgroundColor3 = a
	if style == "Stripes" then
		for index = 0, 3 do
			stripe(banner, b, UDim2.new(0, 14, 2, 0), UDim2.fromScale(0.62 + index * 0.1, 0.5), 25)
		end
	elseif style == "Chevron" then
		stripe(banner, b, UDim2.new(0, 22, 0.9, 0), UDim2.fromScale(0.82, 0.27), -40)
		stripe(banner, b, UDim2.new(0, 22, 0.9, 0), UDim2.fromScale(0.82, 0.73), 40)
	elseif style == "Grid" then
		for index = 1, 7 do
			gridLine(banner, b, UDim2.new(0, 2, 1, 0), UDim2.fromScale(0.45 + index * 0.075, 0))
		end
		for index = 1, 3 do
			gridLine(banner, b, UDim2.new(0.55, 0, 0, 2), UDim2.fromScale(0.45, index * 0.25))
		end
	end
end

local function levelBadge(banner: Frame, level: number)
	local badge = UiKit.text(banner, "Level", UDim2.fromOffset(44, 44), UDim2.new(0, 10, 0.5, -22), 20)
	badge.BackgroundTransparency = 0.3
	badge.BackgroundColor3 = Color3.new(0, 0, 0)
	badge.Font = UiKit.FONT_BOLD
	badge.Text = tostring(level)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = badge
end

-- Builds a card filling `parent` (any size; 360x90 reads best). Returns its frame.
function CardView.render(parent: GuiObject, options: Options): Frame
	local card = Catalog.get("Card", options.cardId or Catalog.DEFAULT_CARD)
		or Catalog.get("Card", Catalog.DEFAULT_CARD)
	local title = if options.titleId then Catalog.get("Title", options.titleId) else nil
	local a = rgb(card and card.colors.a, Color3.fromRGB(60, 66, 72))
	local b = rgb(card and card.colors.b, Color3.fromRGB(120, 126, 132))

	local banner = Instance.new("Frame")
	banner.Name = "Card"
	banner.Size = UDim2.fromScale(1, 1)
	banner.BorderSizePixel = 0
	banner.ClipsDescendants = true
	banner.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = banner
	pattern(banner, if card and card.style then card.style else "Solid", a, b)

	-- A dark wash on the left keeps the name readable on any pattern.
	local wash = Instance.new("Frame")
	wash.Name = "Wash"
	wash.BorderSizePixel = 0
	wash.BackgroundColor3 = Color3.new(0, 0, 0)
	wash.Size = UDim2.fromScale(0.75, 1)
	wash.Parent = banner
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new(0.35, 1)
	fade.Parent = wash

	local left = 12
	if options.level then
		levelBadge(banner, options.level)
		left = 62
	end
	local nameLabel = UiKit.text(
		banner,
		"Name",
		UDim2.new(1, -left - 8, 0, 26),
		UDim2.new(0, left, 0.5, -24),
		20,
		Enum.TextXAlignment.Left
	)
	nameLabel.Font = UiKit.FONT_BOLD
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Text = UiKit.escape(options.name)
	local titleLabel = UiKit.text(
		banner,
		"Title",
		UDim2.new(1, -left - 8, 0, 18),
		UDim2.new(0, left, 0.5, 2),
		14,
		Enum.TextXAlignment.Left
	)
	titleLabel.TextColor3 = rgb(title and title.colors.text, UiKit.MUTED)
	titleLabel.TextStrokeTransparency = 0.4
	titleLabel.Text = if title and title.text then UiKit.escape(string.upper(title.text)) else ""
	if card and card.text then
		local motto = UiKit.text(
			banner,
			"Motto",
			UDim2.new(1, -16, 0, 14),
			UDim2.new(0, 8, 1, -16),
			11,
			Enum.TextXAlignment.Right
		)
		motto.TextTransparency = 0.25
		motto.Text = `<i>{UiKit.escape(card.text)}</i>`
	end
	return banner
end

return CardView
