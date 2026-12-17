class_name UiKit
extends RefCounted
## Shared cosy UI look: warm dark-wood panels with a soft tan border, parchment notes, rounded
## buttons. Sizes are in base canvas units (640x360 landscape).

const INK := Color(0.96, 0.9, 0.78)
const INK_DIM := Color(0.78, 0.7, 0.58)
const WOOD := Color(0.15, 0.1, 0.08, 0.86)
const EDGE := Color(0.62, 0.46, 0.3)
const PAPER := Color(0.93, 0.87, 0.74)
const PAPER_INK := Color(0.25, 0.17, 0.12)
const ACCENT := Color(0.98, 0.72, 0.36)

static var _theme: Theme


static func panel_style(bg: Color = WOOD, border: Color = EDGE, radius: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 11
	t.set_color("font_color", "Label", INK)
	t.set_color("font_outline_color", "Label", Color(0.08, 0.05, 0.04))
	t.set_constant("outline_size", "Label", 3)
	t.set_stylebox("panel", "PanelContainer", panel_style())
	var normal := panel_style(Color(0.24, 0.16, 0.11, 0.92), EDGE, 5)
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	var hover := normal.duplicate()
	hover.bg_color = Color(0.36, 0.24, 0.15, 0.95)
	hover.border_color = ACCENT
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.45, 0.3, 0.17, 0.95)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.18, 0.13, 0.1, 0.7)
	disabled.border_color = Color(0.4, 0.32, 0.24)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("focus", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color(1, 0.95, 0.85))
	t.set_color("font_focus_color", "Button", Color(1, 0.95, 0.85))
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.52, 0.44))
	t.set_font_size("font_size", "Button", 12)
	_theme = t
	return t


static func label(text: String, size: int = 11, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
