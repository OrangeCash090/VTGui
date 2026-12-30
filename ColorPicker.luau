local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set = Utility.new, Utility.set
local stroke = Utility.stroke
local parseLabel = Utility.parseLabel
local isPress = Utility.isPress
local toVector2 = Utility.toVector2

local ColorPicker = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local PICKER_GAP = 4
local HUE_MARKER_THICKNESS = 3

local function hex(color)
	return string.format("#%02X%02X%02X",
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5))
end

local function colorClose(a, b)
	return math.abs(a.R - b.R) < 1e-4
		and math.abs(a.G - b.G) < 1e-4
		and math.abs(a.B - b.B) < 1e-4
end

local function rgbToHsv(color)
	local r, g, b = color.R, color.G, color.B

	local maximum = math.max(r, g, b)
	local minimum = math.min(r, g, b)
	local delta = maximum - minimum
	local h = 0

	if delta > 0 then
		if maximum == r then
			h = ((g - b) / delta) % 6
		elseif maximum == g then
			h = (b - r) / delta + 2
		else
			h = (r - g) / delta + 4
		end

		h /= 6
	end

	local s = if maximum == 0 then 0 else delta / maximum
	return h, s, maximum
end

local function hsvToRgb(h, s, v)
	h %= 1

	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p = v * (1 - s)
	local q = v * (1 - f * s)
	local t = v * (1 - (1 - f) * s)

	i %= 6

	if i == 0 then
		return v, t, p
	elseif i == 1 then
		return q, v, p
	elseif i == 2 then
		return p, v, t
	elseif i == 3 then
		return p, q, v
	elseif i == 4 then
		return t, p, v
	end

	return v, p, q
end

local function pickerLayer(parent, color, gradient)
	local frame = new("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, parent)

	if gradient then new("UIGradient", gradient, frame) end

	return frame
end

local function pickerHit(parent)
	return new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 5,
	}, parent)
end

local function hookPickerDrag(self, node, hit, dragId, onMove)
	hit.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if not self:_pressIsOurs(node.pressCtx, toVector2(input.Position)) then return end

		self:_beginDrag(dragId, input, onMove)
	end)
end

function ColorPicker:ColorButton(label, color, size)
	size = size or Vector2.new(self:_style("RowHeight"), self:_style("RowHeight"))

	local visible, key = parseLabel(label)
	local id = self:_id("colorbutton", key)

	local node = self:_place(id, function()
		local node = {}

		node.root = new("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			BackgroundColor3 = color,
			Size = UDim2.fromOffset(math.round(size.X), math.round(size.Y)),
		})

		stroke(node.root, self:_color("Border"))

		node.root.Activated:Connect(function()
			node.clicked = true
		end)

		return node
	end)

	set(node.root, "Size", UDim2.fromOffset(math.round(size.X), math.round(size.Y)))
	set(node.root, "BackgroundColor3", color)

	if node.hovered and visible ~= "" then
		self:SetTooltip(visible .. "  " .. hex(color))
	end

	return self:_takeClicked(node)
end

function ColorPicker:ColorEdit3(label, color)
	local visible, key = parseLabel(label)
	local id = self:_id("coloredit", key)
	local rowHeight = self:_style("RowHeight")

	local node = self:_place(id, function()
		local node = {}
		node.root, node.label = self:_field()

		node.control = self:_row(2)
		node.control.LayoutOrder = 1
		node.control.Parent = node.root

		node.swatch = self:_button({
			Text = "",
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromOffset(math.round(rowHeight), math.round(rowHeight)),
			LayoutOrder = 1,
		}, node.control)

		stroke(node.swatch, self:_color("Border"))

		node.swatch.Activated:Connect(function()
			node.pickerClicked = true
		end)

		node.value = self:_label("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromOffset(64, math.round(rowHeight)),
			LayoutOrder = 2,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, node.control)

		return node
	end)

	local changed = false
	local pickerLabel = "##colorpicker:" .. id

	if node.pickerClicked then
		node.pickerClicked = false

		if self:IsPopupOpen(pickerLabel) then
			self:_closePopup(self:_popupId(pickerLabel))
		else
			self:OpenPopup(pickerLabel)
		end
	end

	if self:BeginPopup(pickerLabel) then
		local pickedColor, pickerChanged = self:ColorPicker3("##picker", color)

		if pickerChanged then
			color = pickedColor
			changed = true
		end

		self:EndPopup()
	end

	set(node.swatch, "BackgroundColor3", color)
	set(node.value, "Text", hex(color))
	set(node.value, "TextColor3", self:_textColor())

	self:_setLabel(node.label, visible)

	return color, changed
end

function ColorPicker:ColorPicker3(label, color, options)
	options = options or {}

	local visible, key = parseLabel(label)
	local id = self:_id("colorpicker", key)
	local size = options.Size or Vector2.new(210, 140)
	local barWidth = options.BarWidth or 14

	local svWidth = math.max(40, math.floor(size.X - (barWidth + PICKER_GAP)))
	local height = math.floor(size.Y)
	local hueX = svWidth + PICKER_GAP
	local previewSize = height
	local previewX = hueX + barWidth + PICKER_GAP
	local controlWidth = previewX + previewSize

	local node = self:_place(id, function()
		local node = {}
		node.root, node.label = self:_field()

		node.control = new("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(controlWidth, height),
			LayoutOrder = 1,
		}, node.root)

		node.sv = new("Frame", {
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(svWidth, height),
		}, node.control)

		stroke(node.sv, self:_color("Border"))

		node.svBase = pickerLayer(node.sv, Color3.new(1, 0, 0))
		node.svWhite = pickerLayer(node.sv, WHITE, { Transparency = NumberSequence.new(0, 1) })
		node.svBlack = pickerLayer(node.sv, BLACK, { Rotation = 90, Transparency = NumberSequence.new(1, 0) })

		node.svMarker = new("Frame", {
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(9, 9),
			ZIndex = 4,
		}, node.sv)

		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, node.svMarker)
		stroke(node.svMarker, BLACK, 1)
		node.svHit = pickerHit(node.sv)

		hookPickerDrag(self, node, node.svHit, self:_cacheKey(id, "sv"), function(position)
			local width = math.max(1, node.sv.AbsoluteSize.X)
			local barHeight = math.max(1, node.sv.AbsoluteSize.Y)
			node.pendingS = math.clamp((position.X - node.sv.AbsolutePosition.X) / width, 0, 1)
			node.pendingV = 1 - math.clamp((position.Y - node.sv.AbsolutePosition.Y) / barHeight, 0, 1)
		end)

		node.hue = new("Frame", {
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(hueX, 0),
			Size = UDim2.fromOffset(barWidth, height),
		}, node.control)

		stroke(node.hue, self:_color("Border"))

		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
				ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
				ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
				ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
				ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
				ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
			}),
		}, node.hue)

		node.hueMarker = new("Frame", {
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, HUE_MARKER_THICKNESS),
			ZIndex = 4,
		}, node.hue)

		stroke(node.hueMarker, BLACK, 1)
		node.hueHit = pickerHit(node.hue)

		hookPickerDrag(self, node, node.hueHit, self:_cacheKey(id, "h"), function(position)
			local barHeight = math.max(1, node.hue.AbsoluteSize.Y)
			node.pendingH = math.clamp((position.Y - node.hue.AbsolutePosition.Y) / barHeight, 0, 1)
		end)

		node.previewBase = new("Frame", {
			BackgroundColor3 = Color3.fromRGB(190, 190, 190),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(previewX, 0),
			Size = UDim2.fromOffset(previewSize, previewSize),
		}, node.control)

		node.preview = new("Frame", {
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
		}, node.previewBase)

		stroke(node.preview, self:_color("Border"))

		return node
	end)

	if node.lastColor ~= color or node.h == nil then
		node.h, node.s, node.v = rgbToHsv(color)
		node.lastColor = color
	end

	local h, sat, v = node.h, node.s, node.v
	local hasPending = node.pendingH ~= nil or node.pendingS ~= nil or node.pendingV ~= nil

	h = node.pendingH or h
	sat = node.pendingS or sat
	v = node.pendingV or v
	node.pendingH, node.pendingS, node.pendingV = nil

	local changed = false

	if hasPending then
		local picked = Color3.new(hsvToRgb(h, sat, v))

		if not colorClose(picked, color) then
			color = picked
			changed = true
		end

		node.lastColor = color
	end

	node.h, node.s, node.v = h, sat, v

	set(node.svBase, "BackgroundColor3", Color3.new(hsvToRgb(h, 1, 1)))
	set(node.svMarker, "Position", UDim2.fromScale(sat, 1 - v))
	set(node.hueMarker, "Position", UDim2.fromOffset(0, math.floor((height - HUE_MARKER_THICKNESS) * h)))
	set(node.preview, "BackgroundColor3", color)

	self:_setLabel(node.label, visible)

	return color, changed
end

return ColorPicker
