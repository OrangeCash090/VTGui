local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set = Utility.new, Utility.set
local parseLabel = Utility.parseLabel

local Display = {}

function Display:Text(text, color)
	text = tostring(text)

	local id = self:_id("text", "")
	local node = self:_place(id, function()
		return {
			root = self:_label("TextLabel", {
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
			}),
		}
	end)

	local ctx = self._context
	local row = ctx and ctx.row
	local aligned = row ~= nil and row.aligned == true
	local multiline = string.find(text, "\n", 1, true) ~= nil

	local height

	if aligned and not multiline then
		height = self:_style("RowHeight")
	elseif multiline then
		height = math.max(1, math.ceil(self:CalcTextSize(text).Y))
	else
		height = self:_textHeight()
	end

	set(node.root, "Text", text)
	set(node.root, "TextColor3", color or self:_textColor())
	set(node.root, "Size", UDim2.fromOffset(0, height))
end

function Display:TextDisabled(text) 
	self:Text(text, self:_color("TextDisabled"))
end

function Display:TextWrapped(text)
	text = tostring(text)
	local id = self:_id("text_wrapped", "")

	local node = self:_place(id, function()
		return {
			root = self:_label("TextLabel", {
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(1, 0, 0, 0),
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
			}),
		}
	end)

	local wrap = self:_wrapWidth()

	if wrap > 0 then
		local indent = (self._context.indent or 0) * self:_style("Indent")
		set(node.root, "Size", UDim2.fromOffset(math.round(math.max(16, wrap - indent)), 0))
	else
		set(node.root, "Size", UDim2.new(1, 0, 0, 0))
	end

	self:_setLabel(node.root, text)
end

function Display:Separator()
	local ctx = self._context

	if ctx then
		ctx.sameLine = false
		ctx.sameLineOffset = nil
	end

	local node = self:_place(self:_id("separator", ""), function()
		return {
			root = new("Frame", {
				BackgroundColor3 = self:_color("Border"),
				BorderSizePixel = 0,
			}),
		}
	end)

	set(node.root, "BackgroundColor3", self:_color("Border"))
	set(node.root, "Size", UDim2.new(1, 0, 0, 1))
end

function Display:Button(label, size)
	local visible, key = parseLabel(label)
	local id = self:_id("button", key)

	local explicit = nil
	if typeof(size) == "Vector2" then
		explicit = size
	elseif type(size) == "table" then
		explicit = size.Size
	end

	local options = if type(size) == "table" then size else {}
	local rowHeight = self:_style("RowHeight")

	local node = self:_place(id, function()
		local node = {
			root = self:_button({
				TextXAlignment = Enum.TextXAlignment.Center,
				AutomaticSize = if explicit then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
				Size = if explicit then UDim2.fromOffset(math.round(explicit.X), math.round(explicit.Y)) else UDim2.fromOffset(0, math.round(rowHeight)),
			}),
		}

		node.root.Activated:Connect(function()
			node.clicked = true
		end)

		self:_styleButton(node)

		if options.Color then
			node.style.baseColor = options.Color
			node.style.hoverColor = options.Color:Lerp(Color3.new(1, 1, 1), 0.12)
			node.style.activeColor = options.Color:Lerp(Color3.new(0, 0, 0), 0.12)
		end

		return node
	end)

	if explicit then
		set(node.root, "AutomaticSize", Enum.AutomaticSize.None)
		set(node.root, "Size", UDim2.fromOffset(math.round(explicit.X), math.round(explicit.Y)))
	else
		set(node.root, "AutomaticSize", Enum.AutomaticSize.X)
		set(node.root, "Size", UDim2.fromOffset(0, math.round(self:_style("RowHeight"))))
	end

	set(node.root, "Text", visible)
	return self:_takeClicked(node)
end

function Display:Image(name, size)
	size = size or Vector2.new(64, 64)

	local node = self:_place(self:_id("image", tostring(name)), function()
		local root = new("Frame", { BackgroundTransparency = 1 })
		return { root = root, image = self:_icon(root, { Size = UDim2.fromScale(1, 1) }) }
	end)

	set(node.root, "Size", UDim2.fromOffset(math.round(size.X), math.round(size.Y)))
	self:_setIcon(node.image, name)
end

function Display:ProgressBar(fraction, overlay, size)
	if typeof(overlay) == "Vector2" then
		size = overlay
		overlay = nil
	end

	size = size or Vector2.new(self:_contentWidth(), self:_style("RowHeight"))
	fraction = math.clamp(fraction or 0, 0, 1)

	local node = self:_place(self:_id("progress", ""), function()
		local node = {}

		node.root = new("Frame", {
			BorderSizePixel = 0,
			BackgroundColor3 = self:_color("Frame"),
			Size = UDim2.fromOffset(math.round(size.X), math.round(size.Y)),
		})

		node.fill = new("Frame", {
			BorderSizePixel = 0,
			BackgroundColor3 = self:_color("PlotHistogram"),
			Size = UDim2.fromScale(fraction, 1),
		}, node.root)

		node.value = self:_label("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, node.root)

		return node
	end)

	set(node.root, "Size", UDim2.fromOffset(math.round(size.X), math.round(size.Y)))
	set(node.root, "BackgroundColor3", self:_color("Frame"))
	set(node.fill, "BackgroundColor3", self:_color("PlotHistogram"))
	set(node.fill, "Size", UDim2.fromScale(fraction, 1))
	set(node.value, "Text", if overlay ~= nil
		then tostring(overlay)
		else string.format("%d%%", math.floor(fraction * 100 + 0.5)))
		
	set(node.value, "TextColor3", self:_textColor())
end

return Display
