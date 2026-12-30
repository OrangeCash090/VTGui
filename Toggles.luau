local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set = Utility.new, Utility.set
local parseLabel = Utility.parseLabel

local Toggles = {}

local ARROW_SIZE = 16
local ARROW_UP = "^"
local ARROW_DOWN = "v"

local TREE_PREFIX = {
	icon = "     ",
	open = "v  ",
	closed = ">  ",
}

local function comboHeader(self, parent)
	local rowHeight = self:_style("RowHeight")
	local framePadding = self:_style("FramePadding")

	local header = self:_label("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundColor3 = self:_color("Frame"),
		BackgroundTransparency = 0,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromOffset(math.round(self:_style("ItemWidth")), math.round(rowHeight)),
		LayoutOrder = 1,
	}, parent)

	local arrowSquare = new("Frame", {
		BackgroundColor3 = self:_color("Button"),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(math.round(rowHeight), math.round(rowHeight)),
		ZIndex = 1,
	}, header)

	local preview = self:_label("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.None,
		Position = UDim2.fromOffset(framePadding, 0),
		Size = UDim2.new(1, -(rowHeight + framePadding), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		ZIndex = 1,
	}, header)

	local arrowPosition = UDim2.new(1, -math.floor(rowHeight / 2), 0.5, 0)

	local arrowLabel = self:_label("TextLabel", {
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = arrowPosition,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		BackgroundTransparency = 1,
		ZIndex = 2,
		Text = ARROW_DOWN,
	}, header)

	local arrowImage = self:_icon(header, {
		Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = arrowPosition,
		ZIndex = 2,
	})

	return header, preview, arrowLabel, arrowImage, arrowSquare
end

function Toggles:Selectable(label, selected, options)
	options = options or {}

	local visible, key = parseLabel(label)
	local id = self:_id("selectable", key)
	local spanWidth = options.Width
	local fullWidth = not spanWidth
	local rowHeight = self:_style("RowHeight")

	local node = self:_place(id, function()
		local node = {}

		node.root = self:_button({
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			AutomaticSize = Enum.AutomaticSize.None,
			Size = if fullWidth
				then UDim2.new(1, 0, 0, math.round(rowHeight))
				else UDim2.fromOffset(math.round(spanWidth), math.round(rowHeight)),
		})

		node.hoverWidth = options.HoverWidth
		node.clicked = false

		node.root.Activated:Connect(function()
			node.clicked = true
		end)

		self:_styleButton(node, "Header", "HeaderHovered", "HeaderActive")
		node.style.transparency = 1

		return node
	end)

	node.hoverWidth = options.HoverWidth

	set(node.root, "Size", if fullWidth
		then UDim2.new(1, 0, 0, math.round(self:_style("RowHeight")))
		else UDim2.fromOffset(math.round(spanWidth), math.round(self:_style("RowHeight"))))
	set(node.root, "Text", visible)

	local active = selected or node.pressed
	set(node.root, "BackgroundTransparency", if active or node.hovered then 0 else 1)

	if active then
		set(node.root, "BackgroundColor3", self:_color("HeaderActive"))
	elseif node.hovered then
		set(node.root, "BackgroundColor3", self:_color("HeaderHovered"))
	end

	set(node.root, "TextColor3", self:_textColor())
	return self:_takeClicked(node)
end

function Toggles:Combo(label, index, items)
	local visible, key = parseLabel(label)
	local id = self:_id("combo", key)
	local rowHeight = self:_style("RowHeight")

	local node = self:_place(id, function()
		local node = {}
		node.root, node.label = self:_field()
		node.header, node.preview, node.arrowText, node.arrowImage, node.arrowSquare = comboHeader(self, node.root)

		node.header.Activated:Connect(function()
			node.clicked = true
		end)

		self:_styleButton(node, "Frame", "FrameHovered", "FrameHovered")
		node.style.root = node.header

		return node
	end)

	set(node.header, "Size", UDim2.fromOffset(math.round(node.width), math.round(rowHeight)))

	local popupLabel = "##combo:" .. id

	if self:_takeClicked(node) then
		local popupId = self:_popupId(popupLabel)

		if self._popupStates[popupId] and self._popupStates[popupId].open then
			self:_closePopup(popupId)
		else
			self:OpenPopup(popupLabel, { MinWidth = node.width })
		end
	end

	local changed = false
	local picked = nil

	if self:BeginPopup(popupLabel, { MinWidth = node.width }) then
		for i, item in items do
			if self:Selectable(tostring(item), i == index, { Width = node.width - self:_style("PopupPadding") * 2 }) then
				picked = i
			end
		end

		self:EndPopup()
	end

	if picked ~= nil then
		self:_closePopup(self:_popupId(popupLabel))

		if picked ~= index then
			index = picked
			changed = true
		end
	end

	local open = self:IsPopupOpen(popupLabel)

	set(node.arrowSquare, "BackgroundColor3", self:_color(
		if open or node.hovered then "ButtonHovered" else "Button"))

	local arrowShown = self:_setIcon(node.arrowImage, if open then "ArrowOpen" else "ArrowClosed")
	set(node.arrowText, "Visible", not arrowShown)
	set(node.arrowText, "Text", if open then ARROW_UP else ARROW_DOWN)
	set(node.arrowText, "TextColor3", self:_textColor())

	self:_setLabel(node.preview, tostring(items[index] or ""))
	self:_setLabel(node.label, visible)

	return index, changed
end

function Toggles:CollapsingHeader(label, defaultOpen)
	local ctx = assert(self._context, "widgets must be between Begin and End")
	local visible, key = parseLabel(label)
	local id = self:_id("header", key)

	local state = self:_stateFor(id, { open = false, initialized = false })

	if state.initialized ~= true then
		state.open = defaultOpen == true
		state.initialized = true
	end

	ctx.sameLine = false

	local node = self:_place(id, function()
		local node = {
			root = self:_button({
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.new(1, 0, 0, self:_style("RowHeight")),
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
		}

		node.icon = self:_icon(node.root, {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(0, 3),
		})

		node.root.Activated:Connect(function()
			state.open = not state.open
		end)

		self:_styleButton(node, "Header", "HeaderHovered", "HeaderActive")
		node.style.transparency = 0

		return node
	end)

	set(node.root, "Size", UDim2.new(1, 0, 0, self:_style("RowHeight")))

	local iconShown = self:_setIcon(node.icon, if state.open then "ArrowOpen" else "ArrowClosed")
	local prefix = if iconShown
		then TREE_PREFIX.icon
		elseif state.open
			then TREE_PREFIX.open
			else TREE_PREFIX.closed

	set(node.root, "TextColor3", self:_textColor())
	set(node.root, "Text", prefix .. visible)

	return state.open
end

return Toggles
