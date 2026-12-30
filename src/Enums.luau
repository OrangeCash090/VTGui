local WindowFlags = {
	None = 0,
	NoTitleBar = 1,
	NoResize = 2,
	NoMove = 4,
	NoScrollbar = 8,
	NoScrollWithMouse = 16,
	NoCollapse = 32,
	NoMouseInputs = 512,
}

local Col = {
	Text = "Text",
	TextDisabled = "TextDisabled",
	WindowBg = "Window",
	Border = "Border",
	FrameBg = "Frame",
	TitleBg = "TitleBar",
	TitleBgActive = "TitleBarActive",
	HeaderHovered = "HeaderHovered",
	PlotHistogram = "PlotHistogram",
}

local StyleVar = {
	Font = "Font",
	TextSize = "TextSize",
}

local Enums = {
	WindowFlags = WindowFlags,
	Col = Col,
	StyleVar = StyleVar,
}

return Enums
