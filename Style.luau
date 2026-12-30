local Utility = require(script.Parent:FindFirstChild("Utility") or error("VTGui: Utility module not found", 0))

local Style = {}
local textHeightCache = {}

local function resolveKey(names, key)
	return names[key] or key
end

local function stackValue(stack, key)
	for i = #stack, 1, -1 do
		local entry = stack[i]
		if entry.key == key then return entry.value end
	end

	return nil
end

function Style:_color(key)
	key = resolveKey(self.Col, key)

	local value = stackValue(self._colorStack, key)
	if value ~= nil then return value end

	return self.Theme[key] or self.Theme.Text
end

function Style:_style(key)
	key = resolveKey(self.StyleVar, key)

	local value = stackValue(self._varStack, key)
	if value ~= nil then return value end

	return self.Theme[key]
end

function Style:PushStyleColor(key, color)
	table.insert(self._colorStack, { key = resolveKey(self.Col, key), value = color })
end

function Style:PopStyleColor(count)
	count = count or 1

	for _ = 1, count do
		assert(table.remove(self._colorStack), "PopStyleColor without PushStyleColor")
	end
end

function Style:PushStyleVar(key, value)
	table.insert(self._varStack, { key = resolveKey(self.StyleVar, key), value = value })
end

function Style:PopStyleVar(count)
	count = count or 1

	for _ = 1, count do
		assert(table.remove(self._varStack), "PopStyleVar without PushStyleVar")
	end
end

function Style:PushFont(font, size)
	self:PushStyleVar("Font", font)
	self:PushStyleVar("TextSize", size or self:_style("TextSize"))
end

function Style:PopFont() 
	self:PopStyleVar(2) 
end
function Style:SetNextItemWidth(width) 
	self._nextItemWidth = width 
end

function Style:PushItemWidth(width)
	table.insert(self._itemWidths, width)
end

function Style:PopItemWidth()
	assert(table.remove(self._itemWidths), "PopItemWidth without PushItemWidth")
end

function Style:_defaultItemWidth()
	local ctx = self._context
	local width = 0

	if ctx then
		if ctx.kind == "window" and ctx.window and ctx.window.size then
			width = ctx.window.size.X
		else
			width = self:_availableWidth()
		end
	end

	if width and width > 0 then
		return math.max(1, math.floor(width * 0.65))
	end

	return self:_style("ItemWidth")
end

function Style:_consumeItemWidth()
	local width = self._nextItemWidth
	if width == nil then width = self._itemWidths[#self._itemWidths] end

	self._nextItemWidth = nil
	return width or self:_defaultItemWidth()
end

function Style:CalcTextSize(text, wrapWidth)
	return Utility.textSize(text, self:_style("TextSize"), self:_style("Font"), wrapWidth)
end

function Style:_textHeight()
	local font = self:_style("Font")
	local size = self:_style("TextSize")
	local key = self:_cacheKey(font, size)
	local height = textHeightCache[key]

	if not height then
		height = math.max(size, math.ceil(Utility.textSize("Ag", size, font, nil).Y))
		textHeightCache[key] = height
	end

	return height
end

function Style:GetTextLineHeight() 
	return self:_textHeight() 
end

function Style:PushTextWrapPos(x) 
	table.insert(self._wrapWidths, x) 
end

function Style:PopTextWrapPos() 
	assert(table.remove(self._wrapWidths), "PopTextWrapPos without PushTextWrapPos") 
end

function Style:_wrapWidth()
	if #self._wrapWidths > 0 then return self._wrapWidths[#self._wrapWidths] end
	return 0
end

return Style
