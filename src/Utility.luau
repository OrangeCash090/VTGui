local TextService = game:GetService("TextService")

local Utility = {}
local MAX_TEXT_LENGTH = 2000

local function new(class, props, parent)
	local inst = Instance.new(class)

	for key, value in props do
		inst[key] = value
	end

	inst.Parent = parent
	return inst
end

local function set(inst, key, value) 
	if inst[key] ~= value then 
		inst[key] = value 
	end 
end

local function parseLabel(label)
	label = tostring(label)

	local visible = string.match(label, "^(.-)##") or label
	local key = string.match(label, "###(.*)$") or label

	return visible, key
end

local function round(value)
	return math.round(value)
end

local function offset(x, y)
	return UDim2.fromOffset(math.round(x or 0), math.round(y or 0))
end

local function list(parent, direction, spacing)
	return new("UIListLayout", {
		FillDirection = direction,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, math.round(spacing or 0)),
	}, parent)
end

local function padding(parent, horizontal, vertical)
	local x = UDim.new(0, math.round(horizontal))
	local y = UDim.new(0, math.round(vertical or horizontal))

	return new("UIPadding", {
		PaddingLeft = x,
		PaddingRight = x,
		PaddingTop = y,
		PaddingBottom = y,
	}, parent)
end

local function stroke(parent, color, thickness)
	return new("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
	}, parent)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
end

local function isRightPress(input) 
	return input.UserInputType == Enum.UserInputType.MouseButton2 
end

local function inside(minimum, size, point)
	return point.X >= minimum.X and point.X <= minimum.X + size.X
		and point.Y >= minimum.Y and point.Y <= minimum.Y + size.Y
end

local function toVector2(position) 
	return Vector2.new(position.X, position.Y) 
end

local function textSize(text, fontSize, font, wrapWidth)
	text = string.sub(tostring(text), 1, MAX_TEXT_LENGTH)

	return TextService:GetTextSize(text, fontSize, font, Vector2.new(wrapWidth or 100000, 100000))
end

Utility.new = new
Utility.set = set
Utility.parseLabel = parseLabel
Utility.list = list
Utility.padding = padding
Utility.stroke = stroke
Utility.isPress = isPress
Utility.isRightPress = isRightPress
Utility.inside = inside
Utility.toVector2 = toVector2
Utility.textSize = textSize
Utility.round = round
Utility.offset = offset
Utility.MAX_TEXT_LENGTH = MAX_TEXT_LENGTH

return Utility
