local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local function load(name)
	local module = script:FindFirstChild(name) or (script.Parent and script.Parent:FindFirstChild(name))
	assert(module, "VTGui: could not find the " .. name .. " module")

	return require(module)
end

local Utility = load("Utility")

local new, set = Utility.new, Utility.set
local isPress, isRightPress, toVector2 = Utility.isPress, Utility.isRightPress, Utility.toVector2

local VTGui = {}
VTGui.__index = VTGui

local DISPLAY_ORDER = 100

local MODULES = {
	"Enums",
	"Core",
	"Style",
	"Layout",
	"Blocks",
	"Window",
	"Display",
	"ColorPicker",
	"Inputs",
	"Toggles",
	"Containers",
	"Popups",
}

for _, name in MODULES do
	for key, value in load(name) do
		assert(VTGui[key] == nil, "VTGui: duplicate method \"" .. tostring(key) .. "\" from module " .. name)
		VTGui[key] = value
	end
end

function VTGui.new(options)
	options = options or {}

	local theme = table.clone(load("Theme"))

	for key, value in options.Theme or {} do
		theme[key] = value
	end

	local assets = table.clone(load("Assets"))

	for key, value in options.Assets or {} do
		assets[key] = value
	end

	local parent = options.Parent or Players.LocalPlayer:WaitForChild("PlayerGui")

	local self = setmetatable({
		Theme = theme,
		Assets = assets,
		Visible = true,

		_frame = 0,
		_nodes = {},
		_state = {},
		_windows = 0,
		_topOrder = 0,
		_ids = {},
		_used = {},
		_contexts = {},
		_context = nil,
		_window = nil,
		_windowStates = {},
		_drag = nil,
		_connections = {},

		_mouse = {
			pos = Vector2.zero,
			down = false,
			rightDown = false,
			rightClicked = false,
			rightClickPos = Vector2.zero,
		},

		_activeId = nil,
		_lastItem = nil,
		_focusWindowId = nil,
		_focusedTextBox = nil,
		_textBoxes = {},
		_textBoxNodes = {},
		_lastError = nil,

		_colorStack = {},
		_varStack = {},
		_itemWidths = {},
		_wrapWidths = {},
		_nextItemWidth = nil,

		_popupStates = {},
		_popupOrder = 0,
		_tooltipShown = false,
		_nextWindow = nil,
	}, VTGui)

	self.Gui = new("ScreenGui", {
		Name = options.Name or "VTGui",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = options.DisplayOrder or DISPLAY_ORDER,
	}, parent)

	self:_connectInput()
	return self
end

function VTGui:_connectInput()
	local mouse = self._mouse

	table.insert(self._connections, UserInputService.InputBegan:Connect(function(input, gameProcessedEvent)
		local inputType = input.UserInputType

		if inputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.Escape and not gameProcessedEvent and self:_hasOpenPopups() then self:_closeAllPopups() end
			return
		end

		local position = toVector2(input.Position)

		if isPress(input) then
			mouse.pos = position
			mouse.down = true

			if self:_hasOpenPopups() then
				if not self:_popupAcceptsPoint(position) then self:_closeAllPopups() end
			else
				local state = self:_windowAt(position)

				if state then
					self._focusWindowId = state.id
					self._topOrder += 1
					state.order = self._topOrder
				end
			end
		elseif isRightPress(input) then
			mouse.pos = position
			mouse.rightClickPos = position
			mouse.rightDown = true
			mouse.rightClicked = true

			if self:_hasOpenPopups() and not self:_popupAcceptsPoint(position) then
				self:_closeAllPopups()
			end
		end
	end))

	table.insert(self._connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard then return end

		if isPress(input) then
			mouse.down = false
		elseif isRightPress(input) then
			mouse.rightDown = false
		end

		local drag = self._drag

		if drag and (input == drag.input or (input.UserInputType == drag.input.UserInputType and isPress(input))) then
			self._drag = nil

			if drag.onEnd then drag.onEnd() end
			if self._activeId == drag.id then self._activeId = nil end
		end
	end))

	table.insert(self._connections, UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local position = toVector2(input.Position)
			mouse.pos = position

			local drag = self._drag
			if drag then drag.move(position) end
		end
	end))

	table.insert(self._connections, UserInputService.TextBoxFocused:Connect(function(textBox)
		self._focusedTextBox = textBox
	end))

	table.insert(self._connections, UserInputService.TextBoxFocusReleased:Connect(function(textBox)
		if self._focusedTextBox == textBox then
			self._focusedTextBox = nil
		end
	end))
end

function VTGui:_beginDrag(id, input, move, onEnd)
	self._drag = { id = id, input = input, move = move, onEnd = onEnd }
	self._activeId = id

	move(toVector2(input.Position))
end

function VTGui.Connect(self, draw)
	assert(not self._render, "VTGui:Connect may only be called once per context")

	self._render = RunService.RenderStepped:Connect(function()
		self:Step(draw)
	end)
end

function VTGui.Step(self, draw)
	set(self.Gui, "Enabled", self.Visible)

	if not self.Visible then
		self._drag = nil
		self:_resetFrameInput()

		return
	end

	self._frame += 1
	self._used = {}
	self._ids = {}
	self._contexts = {}
	self._context = nil
	self._window = nil

	self._lastItem = nil
	self._tooltipShown = false
	self._nextItemWidth = nil
	self._colorStack = {}
	self._varStack = {}
	self._itemWidths = {}
	self._wrapWidths = {}
	self._mouse.pos = UserInputService:GetMouseLocation()

	if not self._mouse.down and not self._mouse.rightDown then 
		self._activeId = nil 
	end

	for _, state in self._popupStates do
		state.submitted = false
	end

	local drew, err = xpcall(draw, debug.traceback, self)

	if not drew then
		local message = tostring(err)

		if message ~= self._lastError then
			print("[VTGui] " .. message)
			self._lastError = message
		end

		self._contexts = {}
		self._context = nil
		self._window = nil
	else
		self._lastError = nil

		if #self._contexts > 0 then
			print("[VTGui] " .. #self._contexts .. " Begin() call(s) without End()")

			self._contexts = {}
			self._context = nil
			self._window = nil
		end
	end

	self:_updateOverlays()
	self:_sweep()
	self:_resetFrameInput()
end

function VTGui:_resetFrameInput()
	self._mouse.rightClicked = false
	self._nextItemWidth = nil
	self._nextWindow = nil
end

function VTGui.Destroy(self)
	if self._render then self._render:Disconnect() end

	for _, connection in self._connections do
		connection:Disconnect()
	end

	self.Gui:Destroy()

	table.clear(self._nodes)
	table.clear(self._state)
	table.clear(self._textBoxes)
	table.clear(self._textBoxNodes)
	
	self._focusedTextBox = nil
end

return VTGui
