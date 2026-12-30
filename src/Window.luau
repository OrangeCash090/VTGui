local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set, list = Utility.new, Utility.set, Utility.list
local padding = Utility.padding
local parseLabel = Utility.parseLabel
local isPress = Utility.isPress
local inside = Utility.inside
local toVector2 = Utility.toVector2
local offset = Utility.offset

local Window = {}

local MIN_WINDOW_SIZE = Vector2.new(180, 80)

local CASCADE_START = 40
local CASCADE_STEP = 28

local TITLE_TEXT_GAP = 4
local CLOSE_BUTTON_GAP = 8

local GRIP_SIZE = 12
local GRIP_TRANSPARENCY = 0.8

local COLLAPSED_GLYPH = ">"
local EXPANDED_GLYPH = "v"
local CLOSE_GLYPH = "x"

local function queuedWindow(self)
	self._nextWindow = self._nextWindow or {}
	return self._nextWindow
end

local function applies(cond, isNew)
	return cond ~= "FirstUseEver" or isNew
end

function Window:SetNextWindowPos(position, cond)
	local queued = queuedWindow(self)
	queued.position = position
	queued.positionCond = cond or "Always"
end

function Window:SetNextWindowPosCenter(size)
	local queued = queuedWindow(self)
	queued.center = true
	queued.centerSize = size
end

function Window:SetNextWindowSize(size, cond)
	local queued = queuedWindow(self)
	queued.size = size
	queued.sizeCond = cond or "Always"
end

function Window:SetNextWindowCollapsed(collapsed, cond)
	local queued = queuedWindow(self)
	queued.collapsed = collapsed
	queued.collapsedCond = cond or "Always"
end

function Window:SetNextWindowFocus() 
	queuedWindow(self).focus = true 
end

function Window:GetWindowSize()
	local window = self:_windowState()
	return if window then window.size else Vector2.zero
end

function Window:Begin(title, options)
	options = options or {}
	assert(not self._window, "windows cannot be nested")

	local theme = self.Theme
	local visible, key = parseLabel(title)
	local id = self:_id("window", key)
	local state = self._state[id]
	local isNew = state == nil

	if isNew then
		self._windows += 1
		self._topOrder += 1

		local offset = CASCADE_START + (self._windows - 1) * CASCADE_STEP

		state = {
			id = id,
			position = options.Position or Vector2.new(offset, offset),
			size = options.Size or Vector2.new(340, 360),
			collapsed = false,
			order = self._topOrder,
			closable = options.Closable == true,
			closeRequested = false,
		}

		self._state[id] = state
		self._focusWindowId = id
	elseif options.Closable ~= nil then
		state.closable = options.Closable == true
	end

	local WINDOW = self.WindowFlags
	local flags = self:_foldFlags(tonumber(options.Flags) or 0, options, WINDOW)
	state.flags = flags

	local function focus()
		self._focusWindowId = id
		self._topOrder += 1
		state.order = self._topOrder
	end

	local nextWindow = self._nextWindow
	self._nextWindow = nil

	local centerNext = nextWindow ~= nil and nextWindow.center == true
	local centerSize = nextWindow and nextWindow.centerSize

	if nextWindow then
		if nextWindow.position and applies(nextWindow.positionCond, isNew) then state.position = nextWindow.position end
		if nextWindow.size and applies(nextWindow.sizeCond, isNew) then state.size = nextWindow.size end
		if nextWindow.collapsed ~= nil and applies(nextWindow.collapsedCond, isNew) then state.collapsed = nextWindow.collapsed end
		if nextWindow.focus then focus() end
	end

	local node = self:_node(id, function()
		local node = {}

		node.root = new("Frame", {
			BackgroundColor3 = self:_color("Window"),
			BorderSizePixel = 0,
			Active = true,
			ClipsDescendants = true,
			ZIndex = state.order,
		}, self.Gui)

		node.stroke = new("UIStroke", {
			Color = self:_color("Border"),
			Thickness = theme.WindowBorder,
			Enabled = theme.WindowBorder > 0,
		}, node.root)

		node.titleBar = new("Frame", {
			BackgroundColor3 = self:_color("TitleBar"),
			BorderSizePixel = 0,
			Active = true,
			Size = UDim2.new(1, 0, 0, theme.RowHeight),
		}, node.root)

		node.collapse, node.collapseIcon = self:_square(node.titleBar, {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 0),
		})

		node.title = self:_label("TextLabel", {
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(theme.RowHeight + TITLE_TEXT_GAP, 0),
			Size = UDim2.new(1, -(theme.RowHeight * 2 + TITLE_TEXT_GAP + CLOSE_BUTTON_GAP), 0, theme.RowHeight),
		}, node.titleBar)

		node.close, node.closeIcon = self:_square(node.titleBar, {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
		})

		node.body = self:_scroller({
			ScrollBarImageTransparency = 0,
			Active = true,
		}, node.root)

		list(node.body, Enum.FillDirection.Vertical, theme.Spacing)
		padding(node.body, theme.Padding)

		node.grip = new("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			BackgroundColor3 = self:_color("ResizeGrip"),
			BackgroundTransparency = GRIP_TRANSPARENCY,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(GRIP_SIZE, GRIP_SIZE),
			ZIndex = 2,
		}, node.root)

		node.gripIcon = self:_icon(node.grip, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
		local pressCtx = { window = state }

		node.titleBar.InputBegan:Connect(function(input)
			if not isPress(input) or self:_hasFlag(state.flags, WINDOW.NoMove) then return end

			local position = toVector2(input.Position)
			if not self:_pressIsOurs(pressCtx, position) then return end

			local overClose = node.close.Visible
				and inside(node.close.AbsolutePosition, node.close.AbsoluteSize, position)
			local overCollapse = node.collapse.Visible
				and inside(node.collapse.AbsolutePosition, node.collapse.AbsoluteSize, position)

			if overClose or overCollapse then return end

			focus()

			local from = toVector2(input.Position)
			local position0 = state.position

			self:_beginDrag(id, input, function(now)
				state.position = position0 + (now - from)
			end)
		end)

		node.root.InputBegan:Connect(function(input)
			if isPress(input) and self:_pressIsOurs(pressCtx, toVector2(input.Position)) then focus() end
		end)

		node.grip.InputBegan:Connect(function(input)
			if not isPress(input) or self:_hasFlag(state.flags, WINDOW.NoResize) then return end

			local from = toVector2(input.Position)
			if not self:_pressIsOurs(pressCtx, from) then return end

			focus()

			local size0 = state.size

			self:_beginDrag(id, input, function(now)
				local delta = now - from
				state.size = Vector2.new(
					math.max(MIN_WINDOW_SIZE.X, size0.X + delta.X),
					math.max(MIN_WINDOW_SIZE.Y, size0.Y + delta.Y)
				)
			end)
		end)

		node.collapse.Activated:Connect(function()
			state.collapsed = not state.collapsed
		end)

		node.close.Activated:Connect(function()
			state.closeRequested = true
		end)

		return node
	end)

	state.node = node
	self._windowStates[state.id] = state

	local titleHeight = if self:_hasFlag(flags, WINDOW.NoTitleBar) then 0 else math.round(theme.RowHeight)
	local width = state.size.X
	local height = if state.collapsed then titleHeight else state.size.Y

	if centerNext then
		local size = centerSize

		if not size and not isNew then
			local actual = node.root.AbsoluteSize
			if actual.X > 0 and actual.Y > 0 then size = actual end
		end

		if not size then size = Vector2.new(width, height) end

		local screen = self:_screenSize()
		state.position = Vector2.new(
			math.max(0, (screen.X - size.X) / 2),
			math.max(0, (screen.Y - size.Y) / 2)
		)
	end

	set(node.root, "Position", offset(state.position.X, state.position.Y))
	set(node.root, "Size", offset(width, height))
	set(node.root, "ZIndex", state.order)
	set(node.root, "Active", not self:_hasFlag(flags, WINDOW.NoMouseInputs))
	set(node.root, "BackgroundColor3", self:_color("Window"))
	set(node.stroke, "Enabled", theme.WindowBorder > 0)
	set(node.stroke, "Color", self:_color("Border"))
	set(node.titleBar, "Visible", titleHeight > 0)
	set(node.titleBar, "Size", UDim2.new(1, 0, 0, titleHeight))
	set(node.titleBar, "BackgroundColor3", self:_color(
		if self._focusWindowId == id then "TitleBarActive" else "TitleBar"
	))

	local hasCollapse = titleHeight > 0 and not self:_hasFlag(flags, WINDOW.NoCollapse)
	local hasClose = titleHeight > 0 and state.closable

	set(node.collapse, "Visible", hasCollapse)

	local arrowShown = self:_setIcon(node.collapseIcon, if state.collapsed then "ArrowClosed" else "ArrowOpen")

	set(node.collapse, "Text", if arrowShown then "" elseif state.collapsed then COLLAPSED_GLYPH else EXPANDED_GLYPH)
	set(node.collapse, "TextColor3", self:_textColor())
	set(node.title, "Text", visible)
	set(node.title, "TextColor3", self:_textColor())

	local titleLeft = if hasCollapse then theme.RowHeight + TITLE_TEXT_GAP else theme.Padding
	local titleRight = if hasClose then theme.RowHeight + CLOSE_BUTTON_GAP else theme.Padding

	set(node.title, "Position", UDim2.fromOffset(titleLeft, 0))
	set(node.title, "Size", UDim2.new(1, -(titleLeft + titleRight), 0, theme.RowHeight))
	set(node.close, "Visible", hasClose)

	local closeShown = self:_setIcon(node.closeIcon, "Close")

	set(node.close, "Text", if closeShown then "" else CLOSE_GLYPH)
	set(node.close, "TextColor3", self:_textColor())

	local mouse = self._mouse.pos
	local closeHovered = hasClose
		and not self:_hasOpenPopups()
		and self:_windowAt(mouse) == state
		and inside(node.close.AbsolutePosition, node.close.AbsoluteSize, mouse)

	set(node.close, "BackgroundTransparency", if closeHovered then 0 else 1)

	if closeHovered then set(node.close, "BackgroundColor3", self:_color("HeaderHovered")) end

	set(node.body, "Visible", not state.collapsed)
	set(node.body, "Position", UDim2.fromOffset(0, titleHeight))
	set(node.body, "Size", UDim2.new(1, 0, 1, -titleHeight))
	set(node.body, "ScrollBarThickness", if self:_hasFlag(flags, WINDOW.NoScrollbar) then 0 else theme.ScrollbarSize)
	set(node.body, "ScrollingEnabled", not self:_hasFlag(flags, WINDOW.NoScrollWithMouse))
	set(node.body, "ScrollBarImageColor3", self:_color("ScrollbarGrab"))
	set(node.grip, "Visible", not state.collapsed and not self:_hasFlag(flags, WINDOW.NoResize))

	local gripShown = self:_setIcon(node.gripIcon, "ResizeGrip")
	set(node.grip, "BackgroundColor3", self:_color("ResizeGrip"))
	set(node.grip, "BackgroundTransparency", if gripShown then 1 else GRIP_TRANSPARENCY)

	self:_pushRegion({
		kind = "window",
		id = id,
		window = state,
		node = node,
		body = node.body,
		padding = theme.Padding,
		flags = flags,
		fallbackWidth = width,
	})

	local closed = state.closeRequested == true
	state.closeRequested = false

	return not state.collapsed, closed
end

function Window:End()
	self:_popContext("window")
end

return Window
