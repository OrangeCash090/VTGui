local Core = {}

function Core:_hasFlag(flags, bit) 
	return math.floor(flags / bit) % 2 == 1 
end

function Core:_foldFlags(base, value, named)
	local flags = base or 0

	if type(value) == "number" then
		flags = value
	elseif type(value) == "table" then
		for name, bit in named do
			if value[name] == true and not self:_hasFlag(flags, bit) then
				flags += bit
			end
		end
	end

	return flags
end

function Core:_pushContext(ctx)
	ctx.savedItem = self._lastItem
	local parent = self._context

	if parent and parent.popup and ctx.popup == nil then ctx.popup = parent.popup end

	table.insert(self._contexts, ctx)
	self._context = ctx

	if ctx.kind == "window" then self._window = ctx end

	return ctx
end

function Core:_pushRegion(options)
	local node = options.node

	return self:_pushContext({
		kind = options.kind,
		id = options.id,
		window = options.window,
		node = node,
		body = options.body or (node and node.root),
		padding = options.padding or 0,
		autoWidth = options.autoWidth == true,
		indent = options.indent or 0,
		order = options.order or 0,
		row = options.row,
		sameLine = options.sameLine == true,
		fallbackWidth = options.fallbackWidth,
		flags = options.flags,
		popup = options.popup,
	})
end

function Core:_popContext(kind)
	local ctx = self._contexts[#self._contexts]
	assert(ctx, "End() without a matching Begin()")

	if kind then assert(ctx.kind == kind, "expected End for " .. kind .. ", got " .. tostring(ctx.kind)) end

	table.remove(self._contexts)
	self._context = self._contexts[#self._contexts]
	self._lastItem = ctx.savedItem

	self._window = nil

	for i = #self._contexts, 1, -1 do
		if self._contexts[i].kind == "window" then
			self._window = self._contexts[i]
			break
		end
	end

	return ctx
end

function Core:_windowState()
	local ctx = self._context
	return if ctx then ctx.window else nil
end

function Core:PushID(value) 
	table.insert(self._ids, tostring(value)) 
end

function Core:PopID() 
	assert(table.remove(self._ids), "PopID without PushID") 
end

function Core:_cacheKey(...)
	local count = select("#", ...)
	local parts = {}

	for i = 1, count do
		parts[i] = tostring(select(i, ...))
	end

	return table.concat(parts, "\0")
end

function Core:_scope()
	local ctx = self._context
	return (ctx and ctx.id or "") .. "\0" .. table.concat(self._ids, "\0")
end

function Core:_id(kind, key)
	local id = self:_cacheKey(self:_scope(), kind, key)

	local count = (self._used[id] or 0) + 1
	self._used[id] = count

	return if count > 1 then self:_cacheKey(id, count) else id
end

function Core:_popupId(key) 
	return self:_cacheKey(self:_scope(), "popup", key)
end

function Core:_node(id, build)
	local node = self._nodes[id]

	if not node then
		node = build(id)
		self._nodes[id] = node
	end

	node.frame = self._frame
	return node
end

function Core:_stateFor(id, default)
	local state = self._state[id]

	if not state then
		state = default
		self._state[id] = state
	end

	return state
end

function Core:_sweep()
	for id, node in self._nodes do
		if node.frame ~= self._frame then
			if self._drag and self._drag.id == id then self._drag = nil end
			if self._activeId == id then self._activeId = nil end

			if node.box ~= nil and self._textBoxes ~= nil then
				self._textBoxes[node.box] = nil
				self._textBoxNodes[node.box] = nil

				if self._focusedTextBox == node.box then
					self._focusedTextBox = nil
				end
			end

			if node.root and node.root.Parent then node.root:Destroy() end

			self._nodes[id] = nil
		end
	end
end

return Core
