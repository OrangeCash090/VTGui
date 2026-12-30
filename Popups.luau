local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set, list = Utility.new, Utility.set, Utility.list
local padding = Utility.padding
local stroke = Utility.stroke
local inside = Utility.inside
local offset = Utility.offset

local Popups = {}

local CURSOR_OFFSET = Vector2.new(16, 16)
local POPUP_FALLBACK_WIDTH = 240
local TOOLTIP_ID = "\0tooltip"

function Popups:_topPopup()
	local best = nil

	for _, state in self._popupStates do
		if state.open and (not best or state.z >= best.z) then best = state end
	end

	return best
end

function Popups:_hasOpenPopups()
	for _, state in self._popupStates do
		if state.open then return true end
	end

	return false
end

function Popups:_popupAcceptsPoint(position)
	for _, state in self._popupStates do
		if state.open then
			local node = state.node

			if node and node.root and node.root.Parent then
				local minimum, size = node.root.AbsolutePosition, node.root.AbsoluteSize
				if size.X > 0 and size.Y > 0 and inside(minimum, size, position) then return true end
			end

			local anchor = state.anchor

			if anchor then
				local size = anchor.max - anchor.min
				if size.X >= 0 and size.Y >= 0 and inside(anchor.min, size, position) then return true end
			end
		end
	end

	return false
end

function Popups:_closeAllPopups()
	for _, state in self._popupStates do
		state.open = false
		state.submitted = false
	end
end

function Popups:_closePopup(id)
	local state = self._popupStates[id]
	if state then state.open = false end
end

function Popups:_updateOverlays()
	for _, state in self._popupStates do
		if state.open and not state.submitted then
			state.open = false
		end

		if not state.open and state.node and state.node.root and state.node.root.Parent then
			set(state.node.root, "Visible", false)
		end
	end

	if not self._tooltipShown then
		local tooltip = self._nodes[TOOLTIP_ID]
		if tooltip and tooltip.root and tooltip.root.Parent then tooltip.root.Visible = false end
	end
end

function Popups:_clampToScreen(position, size)
	local screen = self:_screenSize()

	return Vector2.new(
		math.round(math.clamp(position.X, 2, math.max(2, screen.X - size.X - 4))),
		math.round(math.clamp(position.Y, 2, math.max(2, screen.Y - size.Y - 4)))
	)
end

function Popups:_popupPosition(state, options)
	local anchor = state.anchor
	if not anchor then return self._mouse.pos + CURSOR_OFFSET end

	local position

	if anchor.min.X == anchor.max.X and anchor.min.Y == anchor.max.Y then
		position = anchor.min
	else
		position = Vector2.new(anchor.min.X, anchor.max.Y + self:_style("Spacing"))
	end

	local width = options and options.MinWidth or state.minWidth or (state.lastSize and state.lastSize.X) or 0
	if width <= 0 then width = POPUP_FALLBACK_WIDTH end

	local height = state.lastSize and state.lastSize.Y or 0
	return self:_clampToScreen(position, Vector2.new(width, height))
end

function Popups:OpenPopup(label, options)
	options = options or {}

	self:_closeAllPopups()

	local id = self:_popupId(tostring(label))
	local state = self._popupStates[id]

	if not state then
		state = { id = id, open = false, lastSize = Vector2.zero, z = 0 }
		self._popupStates[id] = state
	end

	state.open = true
	state.submitted = true

	local item = self._lastItem

	if options.Anchor then
		state.anchor = options.Anchor
	elseif item and item.node and item.node.root then
		local minimum = item.node.root.AbsolutePosition
		state.anchor = { min = minimum, max = minimum + item.node.root.AbsoluteSize }
	else
		state.anchor = { min = self._mouse.pos, max = self._mouse.pos }
	end

	self._popupOrder += 1

	state.z = 500000 + self._popupOrder
	state.position = self:_popupPosition(state, options)
	state.minWidth = options.MinWidth

	return state
end

local function overlayFrame(self, props, paddingAmount)
	local root = new("Frame", props)

	stroke(root, self:_color("Border"))
	padding(root, paddingAmount)
	list(root, Enum.FillDirection.Vertical, self:_style("Spacing"))

	return root
end

function Popups:_submitPopup(state, options)
	options = options or {}

	state.submitted = true
	state.minWidth = options.MinWidth or state.minWidth

	local node = self:_node(state.id, function()
		local root = overlayFrame(self, {
			BackgroundColor3 = self:_color("Popup"),
			BorderSizePixel = 0,
			AutomaticSize = if state.minWidth then Enum.AutomaticSize.Y else Enum.AutomaticSize.XY,
			Size = if state.minWidth then UDim2.fromOffset(math.round(state.minWidth), 0) else UDim2.fromOffset(0, 0),
			Active = true,
			ZIndex = state.z,
			Visible = true,
		}, self:_style("PopupPadding"))

		return { root = root }
	end)

	set(node.root, "Parent", self.Gui)
	node.root.Visible = true

	if state.node and state.node.root and state.node.root.Parent then
		state.lastSize = state.node.root.AbsoluteSize
	end

	state.position = self:_popupPosition(state, { MinWidth = state.minWidth })
	set(node.root, "ZIndex", state.z)
	set(node.root, "Position", offset(state.position.X, state.position.Y))

	state.node = node

	self:_pushRegion({
		kind = "popup",
		id = state.id,
		window = self:_windowState(),
		node = node,
		padding = self:_style("PopupPadding"),
		autoWidth = state.minWidth == nil,
		popup = state,
		fallbackWidth = state.minWidth or POPUP_FALLBACK_WIDTH,
	})

	return true
end

function Popups:BeginPopup(label, options)
	local id = self:_popupId(tostring(label))
	local state = self._popupStates[id]

	if not state or not state.open then return false end
	return self:_submitPopup(state, options)
end

function Popups:EndPopup()
	local ctx = self:_popContext("popup")
	local state = ctx.popup

	if state and state.node then state.lastSize = state.node.root.AbsoluteSize end
end

function Popups:CloseCurrentPopup()
	for i = #self._contexts, 1, -1 do
		local ctx = self._contexts[i]

		if ctx.kind == "popup" then
			if ctx.popup then ctx.popup.open = false end
			return
		end
	end
end

function Popups:IsPopupOpen(label)
	local state = self._popupStates[self:_popupId(tostring(label))]
	return state ~= nil and state.open == true
end

function Popups:BeginPopupContextItem(label)
	label = label or "##context"

	if self:IsPopupOpen(label) then return self:BeginPopup(label) end

	local mouse = self._mouse
	local item = self._lastItem

	if mouse.rightClicked and item and item.node and item.node.root
		and self:_nodeContains(item.node, mouse.rightClickPos) then
		local clickPos = mouse.rightClickPos

		self:_closeAllPopups()
		self:OpenPopup(label, { Anchor = { min = clickPos, max = clickPos } })

		return self:BeginPopup(label)
	end

	return false
end

function Popups:BeginTooltip()
	local node = self:_node(TOOLTIP_ID, function()
		local root = overlayFrame(self, {
			BackgroundColor3 = self:_color("Popup"),
			BorderSizePixel = 0,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromOffset(0, 0),
			Active = false,
			ZIndex = 600000,
		}, self:_style("TooltipPadding"))

		return { root = root }
	end)

	set(node.root, "Parent", self.Gui)
	set(node.root, "Visible", true)

	local position = self:_clampToScreen(self._mouse.pos + CURSOR_OFFSET, node.root.AbsoluteSize)

	set(node.root, "Position", offset(position.X, position.Y))
	set(node.root, "ZIndex", 600000)

	self:_pushRegion({
		kind = "tooltip",
		id = TOOLTIP_ID,
		window = self:_windowState(),
		node = node,
		padding = self:_style("TooltipPadding"),
		autoWidth = true,
		fallbackWidth = POPUP_FALLBACK_WIDTH,
	})

	self._tooltipShown = true
end

function Popups:EndTooltip() 
	self:_popContext("tooltip") 
end

function Popups:SetTooltip(text)
	self:BeginTooltip()
	self:Text(text)
	self:EndTooltip()
end

function Popups:SetItemTooltip(text) 
	if self:IsItemHovered() then 
		self:SetTooltip(text) 
	end 
end

return Popups
