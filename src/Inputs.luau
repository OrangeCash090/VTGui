local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local set = Utility.set
local padding = Utility.padding
local parseLabel = Utility.parseLabel

local Inputs = {}

local function boxIsFocused(box)
	local ok, focused = pcall(function()
		return box.Parent ~= nil and box:IsFocused()
	end)

	return ok and focused
end

function Inputs:InputText(label, text, hint)
	local visible, key = parseLabel(label)
	local id = self:_id("input_text", key)
	local height = self:_style("RowHeight")

	local node = self:_place(id, function()
		local node = {}
		node.focused = false
		node.root, node.label = self:_field()

		local box = self:_label("TextBox", {
			BackgroundColor3 = self:_color("Frame"),
			BackgroundTransparency = 0,
			AutomaticSize = Enum.AutomaticSize.None,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			Size = UDim2.fromOffset(math.round(self:_style("ItemWidth")), math.round(height)),
			MultiLine = false,
			TextEditable = true,
			TextWrapped = false,
			LayoutOrder = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
		}, node.root)

		padding(box, self:_style("FramePadding"), 0)

		box.FocusLost:Connect(function(enter)
			node.focused = false
			node.blurFrame = self._frame
			node.pending = box.Text
			node.entered = enter

			if self._focusedTextBox == box then
				self._focusedTextBox = nil
			end
		end)

		box.Focused:Connect(function()
			node.focused = true
			self._focusedTextBox = box
		end)

		box:GetPropertyChangedSignal("Text"):Connect(function()
			if node.focused then node.pending = box.Text end
		end)

		node.box = box
		self._textBoxes[box] = true
		self._textBoxNodes[box] = node
		return node
	end)

	local changed = false

	if node.pending ~= nil then
		local candidate = node.pending
		node.pending = nil

		if candidate ~= text then
			text = candidate
			changed = true
		end
	end

	local entered = node.entered == true
	node.entered = false

	if not node.focused and node.blurFrame ~= self._frame and boxIsFocused(node.box) then
		node.focused = true
		self._focusedTextBox = node.box
	end

	if not node.focused then set(node.box, "Text", text) end

	set(node.box, "PlaceholderText", tostring(hint or ""))
	set(node.box, "Size", UDim2.fromOffset(math.round(node.width), math.round(height)))

	local focused = node.focused
	local background = self:_color(if focused then "FrameActive" elseif node.hovered then "FrameHovered" else "Frame")

	set(node.box, "BackgroundColor3", background)
	set(node.box, "TextColor3", self:_textColor())

	self:_setLabel(node.label, visible)

	return text, changed, entered
end

function Inputs:IsTextInputFocused()
	for box in self._textBoxes do
		if box.Parent == nil then
			self._textBoxes[box] = nil
			self._textBoxNodes[box] = nil

			if self._focusedTextBox == box then
				self._focusedTextBox = nil
			end
		else
			local node = self._textBoxNodes[box]

			if boxIsFocused(box) or (node ~= nil and node.focused == true) then
				self._focusedTextBox = box
				return true
			end
		end
	end

	return false
end

return Inputs
