local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))
local new, set, list = Utility.new, Utility.set, Utility.list
local padding = Utility.padding
local stroke = Utility.stroke

local Containers = {}

local DEFAULT_CHILD_HEIGHT = 200

function Containers:BeginChild(id, size, options)
	local ctx = assert(self._context, "BeginChild outside a window")
	options = type(options) == "table" and options or { Border = options == true }

	local theme = self.Theme
	local childId = self:_id("child", tostring(id))
	ctx.sameLine = false

	local height = size and size.Y or (options.Size and options.Size.Y) or DEFAULT_CHILD_HEIGHT
	local width = size and size.X or (options.Size and options.Size.X)

	if width ~= nil and width <= 0 then width = nil end
	if height ~= nil and height <= 0 then height = DEFAULT_CHILD_HEIGHT end

	local paddingAmount = options.Padding or theme.Padding

	local node = self:_place(childId, function()
		local node = {}

		node.root = self:_scroller({
			BackgroundColor3 = self:_color("Child"),
			BackgroundTransparency = options.BackgroundTransparency or 0,
			Size = UDim2.fromOffset(math.round(width or self:_style("ItemWidth")), math.round(height)),
		})

		if options.Border ~= false then
			node.stroke = stroke(node.root, self:_color("Border"))
		end

		padding(node.root, paddingAmount)
		list(node.root, Enum.FillDirection.Vertical, theme.Spacing)
		return node
	end)

	set(node.root, "Size", if width
		then UDim2.fromOffset(math.round(width), math.round(height))
		else UDim2.new(1, 0, 0, math.round(height)))
	set(node.root, "BackgroundColor3", self:_color("Child"))

	if node.stroke then
		set(node.stroke, "Color", self:_color("Border"))
		set(node.stroke, "Enabled", options.Border ~= false)
	end

	local fallback = width or self:_contentWidth()

	self:_pushRegion({
		kind = "child",
		id = childId,
		window = ctx.window,
		node = node,
		padding = paddingAmount,
		fallbackWidth = fallback,
	})

	return true
end

function Containers:EndChild() 
	self:_popContext("child") 
end

function Containers:BeginGroup(id)
	local ctx = assert(self._context, "BeginGroup outside a window")
	local groupId = self:_id("group", tostring(id or ""))

	local node = self:_place(groupId, function()
		local root = new("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
		})

		list(root, Enum.FillDirection.Vertical, self:_style("Spacing"))
		return { root = root }
	end)

	self:_pushRegion({
		kind = "group",
		id = groupId,
		window = ctx.window,
		node = node,
		autoWidth = true,
	})
end

function Containers:EndGroup() 
	self:_popContext("group") 
end

return Containers
