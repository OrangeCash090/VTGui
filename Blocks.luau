local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set, list = Utility.new, Utility.set, Utility.list
local padding = Utility.padding

local Blocks = {}

local BUTTON_CLASSES = {
	TextButton = true,
	ImageButton = true,
}

local function resolveAsset(asset)
	if type(asset) == "number" then
		return if asset > 0 then asset else nil
	end

	if type(asset) ~= "string" or #asset < 2 then
		return nil
	end

	local id = string.match(asset, "^/image/(%d+)$")
	if id then
		return asset, tonumber(id)
	end

	if string.sub(asset, 1, 1) == "/" then
		return asset
	end

	if string.match(asset, "^%d+$") then
		return tonumber(asset)
	end

	return nil
end

function Blocks:_label(class, props, parent)
	local base = {
		Font = self:_style("Font"),
		TextSize = self:_style("TextSize"),
		TextColor3 = self:_color("Text"),
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, math.round(self:_style("RowHeight"))),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "",
	}

	if BUTTON_CLASSES[class] then base.AutoButtonColor = false end

	for key, value in props do
		base[key] = value
	end

	return new(class, base, parent)
end

function Blocks:_button(props, parent)
	props.BackgroundTransparency = props.BackgroundTransparency or 0
	props.BackgroundColor3 = props.BackgroundColor3 or self:_color("Button")
	props.TextColor3 = props.TextColor3 or self:_color("Text")
	props.AutoButtonColor = false

	local button = self:_label("TextButton", props, parent)
	padding(button, self:_style("FramePadding"), 0)

	return button
end

function Blocks:_row(spacing)
	local root = new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
	})

	list(root, Enum.FillDirection.Horizontal, spacing or self:_style("Spacing"))
	return root
end

function Blocks:_field()
	local root = self:_row()
	local label = self:_label("TextLabel", { LayoutOrder = 2 }, root)

	return root, label
end

function Blocks:_scroller(props, parent)
	local base = {
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = self:_style("ScrollbarSize"),
		ScrollBarImageColor3 = self:_color("ScrollbarGrab"),
	}

	for key, value in props or {} do
		base[key] = value
	end

	return new("ScrollingFrame", base, parent)
end

function Blocks:_icon(parent, props)
	local ok, image = pcall(function()
		local base = { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 2 }

		for key, value in props do
			base[key] = value
		end

		return new("ImageLabel", base, parent)
	end)

	return if ok then image else nil
end

function Blocks:_setIcon(image, name)
	local asset, numericFallback = resolveAsset(self.Assets[name] or name)

	if image == nil or asset == nil then
		if image then set(image, "Visible", false) end
		return false
	end

	local shown = pcall(set, image, "Image", asset)

	if not shown and numericFallback ~= nil then
		shown = pcall(set, image, "Image", numericFallback)
	end

	set(image, "Visible", shown)
	return shown
end

function Blocks:_square(parent, props)
	props.AutomaticSize = Enum.AutomaticSize.None
	local side = math.round(self:_style("RowHeight"))
	props.Size = UDim2.fromOffset(side, side)

	local button = self:_label("TextButton", props, parent)
	return button, self:_icon(button, { Size = UDim2.fromScale(1, 1) })
end

function Blocks:_styleButton(node, base, hover, active)
	node.style = node.style or {}
	node.style.base = base or "Button"
	node.style.hover = hover or "ButtonHovered"
	node.style.active = active or "ButtonActive"
end

function Blocks:_applyNodeStyle(node)
	local style = node.style
	if not style then return end

	local root = style.root or node.root
	local color = style.baseColor or self:_color(style.base or "Button")

	if node.pressed then
		color = style.activeColor or self:_color(style.active or "ButtonActive")
	elseif node.hovered then
		color = style.hoverColor or self:_color(style.hover or "ButtonHovered")
	end

	set(root, "BackgroundColor3", color)
	set(root, "TextColor3", style.textColor or self:_color("Text"))

	if style.transparency ~= nil then set(root, "BackgroundTransparency", style.transparency) end
end

function Blocks:_textColor(disabled)
	return self:_color(if disabled then "TextDisabled" else "Text")
end

function Blocks:_setLabel(label, text, disabled)
	set(label, "Text", tostring(text))
	set(label, "TextColor3", self:_textColor(disabled))
end

function Blocks:_takeClicked(node)
	local clicked = node.clicked == true

	node.clicked = false
	return clicked
end

return Blocks
