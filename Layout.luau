local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set, list = Utility.new, Utility.set, Utility.list
local inside, isPress, toVector2 = Utility.inside, Utility.isPress, Utility.toVector2
local offset = Utility.offset

local Layout = {}

local TEXT_CLASSES = {
	TextLabel = true,
	TextButton = true,
	TextBox = true,
}

function Layout:_place(id, build)
	local ctx = assert(self._context, "widgets must be between Begin and End")
	local row = ctx.row
	local spacingX = self:_style("SpacingX")

	if not (ctx.sameLine and row) then
		ctx.order += 1

		local autoWidth = ctx.autoWidth == true

		row = self:_node(self:_cacheKey(id, "row"), function()
			local frame = new("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = if autoWidth then Enum.AutomaticSize.XY else Enum.AutomaticSize.Y,
			})

			list(frame, Enum.FillDirection.Horizontal, spacingX)
			local padding = new("UIPadding", {}, frame)

			return { root = frame, padding = padding, count = 0, cursor = 0 }
		end)

		set(row.root, "LayoutOrder", ctx.order)
		set(row.root, "Parent", ctx.body)

		if not autoWidth then
			set(row.root, "Size", UDim2.fromOffset(self:_contentWidth(), 0))
		end

		set(row.padding, "PaddingLeft", UDim.new(0, math.round((ctx.indent or 0) * self:_style("Indent"))))

		row.count = 0
		row.cursor = 0
		row.aligned = ctx.alignText == true
		ctx.alignText = false
		ctx.row = row
	end

	local sameLineOffset = ctx.sameLineOffset
	ctx.sameLine = false
	ctx.sameLineOffset = nil

	if sameLineOffset then
		local gap = math.round(math.max(0, sameLineOffset - (row.cursor or 0) - spacingX))

		if gap > 0 then
			local spacer = self:_node(self:_cacheKey(id, "spacer"), function()
				return {
					root = new("Frame", {
						BackgroundTransparency = 1,
						Size = offset(gap, 0),
					}),
				}
			end)

			row.count += 1

			set(spacer.root, "LayoutOrder", row.count)
			set(spacer.root, "Parent", row.root)
			set(spacer.root, "Size", offset(gap, 0))

			row.cursor = sameLineOffset
		end
	end

	row.count += 1

	local node = self:_node(id, build)

	set(node.root, "LayoutOrder", row.count)
	set(node.root, "Parent", row.root)

	node.pressCtx = ctx
	node.width = self:_consumeItemWidth()

	if TEXT_CLASSES[node.root.ClassName] then
		set(node.root, "Font", self:_style("Font"))
		set(node.root, "TextSize", self:_style("TextSize"))
	end

	if not node._inputHooked then
		local root = node.inputRoot or node.root
		local className = root.ClassName

		if className == "TextButton" or className == "ImageButton" or root.Active then
			node._inputHooked = true

			root.InputBegan:Connect(function(input)
				if isPress(input) and self:_pressIsOurs(ctx, toVector2(input.Position)) then
					node.pressed = true
					self._activeId = id
				end
			end)

			root.InputEnded:Connect(function(input)
				if isPress(input) then
					node.pressed = false

					if self._activeId == id then self._activeId = nil end
				end
			end)
		end
	end

	node.hovered = self:_isItemHovered(node, id)

	if not self._mouse.down then node.pressed = false end
	if node.style then self:_applyNodeStyle(node) end

	row.cursor = (row.cursor or 0) + self:_measureWidth(node) + spacingX

	self._lastItem = {
		id = id,
		node = node,
		hovered = node.hovered,
		window = ctx.window,
		context = ctx,
	}

	return node
end

function Layout:_nodeContains(node, point)
	local minimum, size = node.root.AbsolutePosition, node.root.AbsoluteSize
	local hoverWidth = node.hoverWidth

	if hoverWidth and hoverWidth > size.X then
		size = Vector2.new(hoverWidth, size.Y)
	end

	return size.X > 0 and size.Y > 0 and inside(minimum, size, point)
end

function Layout:_measureWidth(node)
	local root = node.root
	local className = root.ClassName

	if className == "TextLabel" or className == "TextButton" or className == "TextBox" then
		local size = root.Size

		if root.AutomaticSize == Enum.AutomaticSize.None and size and size.X.Scale == 0 and size.X.Offset > 0 then
			return size.X.Offset
		end

		local text = tostring(root.Text or "")
		local width = Utility.textSize(text, self:_style("TextSize"), self:_style("Font")).X

		if className ~= "TextLabel" then
			width += self:_style("FramePadding") * 2
		end

		return math.ceil(width)
	end

	return root.AbsoluteSize.X
end

function Layout:_isItemHovered(node, id)
	local mouse = self._mouse.pos
	if not self:_nodeContains(node, mouse) then return false end

	local activeId = self._activeId
	if activeId and id and activeId ~= id then return false end

	local ctx = self._context
	if not ctx then return false end

	local topPopup = self:_topPopup()

	if topPopup then
		if ctx.popup ~= topPopup then return false end

		local popupNode = topPopup.node

		if popupNode then
			local pmin, psize = popupNode.root.AbsolutePosition, popupNode.root.AbsoluteSize
			if psize.X > 0 and not inside(pmin, psize, mouse) then return false end
		end

		return true
	end

	local body = ctx.body

	if body then
		local bmin, bsize = body.AbsolutePosition, body.AbsoluteSize
		if bsize.X > 0 and not inside(bmin, bsize, mouse) then return false end
	end

	if ctx.window then
		local top = self:_windowAt(mouse)
		if top and top ~= ctx.window then return false end
	end

	return true
end

function Layout:IsItemHovered()
	return self._lastItem ~= nil and self._lastItem.hovered == true
end

function Layout:_pressIsOurs(ctx, position)
	local topPopup = self:_topPopup()

	if topPopup then
		if ctx.popup ~= topPopup then return false end

		local popupNode = topPopup.node

		if popupNode and popupNode.root and popupNode.root.Parent then
			local minimum, size = popupNode.root.AbsolutePosition, popupNode.root.AbsoluteSize
			if size.X > 0 and size.Y > 0 and not inside(minimum, size, position) then return false end
		end

		return true
	end

	if ctx.window then 
		return self:_windowAt(position) == ctx.window 
	end

	return true
end

function Layout:_windowAt(position)
	local best, bestOrder = nil, nil

	for _, state in self._windowStates do
		local node = state.node

		if node and node.root and node.root.Parent then
			local minimum, size = node.root.AbsolutePosition, node.root.AbsoluteSize

			if size.X > 0 and inside(minimum, size, position) then
				if not bestOrder or state.order > bestOrder then
					best, bestOrder = state, state.order
				end
			end
		end
	end

	return best
end

function Layout:_screenSize()
	local size = self.Gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then return Vector2.new(1920, 1080) end

	return size
end

function Layout:SameLine(offset)
	local ctx = assert(self._context, "SameLine outside a window")

	ctx.sameLine = true
	ctx.sameLineOffset = offset
end

function Layout:Spacing() 
	self:Dummy(0, self:_style("Spacing"))
end

function Layout:Dummy(width, height)
	width = width or 0
	height = height or 0

	local id = self:_id("dummy", "")

	local node = self:_place(id, function()
		return {
			root = new("Frame", {
				BackgroundTransparency = 1,
				Size = offset(width, height),
			}),
		}
	end)

	set(node.root, "Size", offset(width, height))
end

function Layout:Indent(amount)
	local ctx = assert(self._context, "Indent outside a window")
	ctx.indent = (ctx.indent or 0) + (amount or 1)
end

function Layout:Unindent(amount)
	local ctx = assert(self._context, "Unindent outside a window")
	ctx.indent = math.max(0, (ctx.indent or 0) - (amount or 1))
end

function Layout:AlignTextToFramePadding()
	local ctx = assert(self._context, "AlignTextToFramePadding outside a window")

	if ctx.sameLine and ctx.row then
		ctx.row.aligned = true
	else
		ctx.alignText = true
	end
end

function Layout:GetContentRegionAvail()
	local ctx = self._context
	if not ctx or not ctx.body then return Vector2.zero end

	local indent = (ctx.indent or 0) * self:_style("Indent")
	return Vector2.new(math.max(1, self:_contentWidth() - indent), ctx.body.AbsoluteSize.Y)
end

function Layout:_availableWidth()
	local ctx = self._context
	if not ctx or not ctx.body then return 0 end

	local body = ctx.body
	local width

	if ctx.kind == "window" and ctx.window then
		width = ctx.window.size.X
	else
		width = body.AbsoluteSize.X
	end

	if body.ClassName == "ScrollingFrame" and body.AbsoluteSize.X > 0 and body.AbsoluteWindowSize.X > 0 then
		local scrollbar = body.AbsoluteSize.X - body.AbsoluteWindowSize.X
		if scrollbar > 0.5 then width -= scrollbar end
	end

	if width <= 0 then width = ctx.fallbackWidth end
	return width or 0
end

function Layout:_contentWidth()
	local ctx = self._context
	if not ctx or not ctx.body then return self:_style("ItemWidth") end

	local width = self:_availableWidth()

	if width <= 0 then
		if ctx.window then
			width = ctx.window.size.X
		else
			width = self:_style("ItemWidth")
		end
	end

	return math.max(1, math.floor(width - (ctx.padding or 0) * 2))
end

return Layout
