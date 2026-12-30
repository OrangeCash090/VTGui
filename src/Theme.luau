local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local Theme = {
	Font = Enum.Font.Mono,
	TextSize = 14,
	RowHeight = 20,
	ItemWidth = 170,
	Padding = 8,
	Spacing = 4,
	SpacingX = 8,
	Indent = 21,
	FramePadding = 4,
	WindowBorder = 1,
	TooltipPadding = 8,
	PopupPadding = 8,
	ScrollbarSize = 14,

	Text = rgb(230, 230, 230),
	TextDisabled = rgb(128, 128, 128),

	Window = rgb(15, 15, 15),
	Child = rgb(15, 15, 15),
	Popup = rgb(20, 20, 20),
	TitleBar = rgb(10, 10, 10),
	TitleBarActive = rgb(41, 74, 122),
	Border = rgb(62, 62, 71),
	ModalDim = rgb(204, 204, 204),

	Frame = rgb(29, 47, 73),
	FrameHovered = rgb(36, 69, 109),
	FrameActive = rgb(49, 106, 172),
	Button = rgb(36, 69, 109),
	ButtonHovered = rgb(66, 150, 250),
	ButtonActive = rgb(15, 135, 250),
	Header = rgb(31, 57, 88),
	HeaderHovered = rgb(56, 123, 203),
	HeaderActive = rgb(66, 150, 250),
	ResizeGrip = rgb(66, 150, 250),

	ScrollbarGrab = rgb(79, 79, 79),
	PlotHistogram = rgb(110, 190, 255),
}

return Theme
