class_name SlotButton
extends Button
## One inventory slot: the item's 16 px icon with its count in the corner. Empty slots are dim.

var item := ""
var _count: Label


func _init() -> void:
	custom_minimum_size = Vector2(26, 26)
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = false
	var n := UiKit.panel_style(Color(0.2, 0.14, 0.1, 0.9), Color(0.42, 0.31, 0.21), 3)
	n.set_content_margin_all(2)
	var h := n.duplicate()
	h.border_color = UiKit.ACCENT
	h.bg_color = Color(0.3, 0.21, 0.13, 0.95)
	add_theme_stylebox_override("normal", n)
	add_theme_stylebox_override("hover", h)
	add_theme_stylebox_override("focus", h)
	add_theme_stylebox_override("pressed", h)
	add_theme_stylebox_override("disabled", n)
	_count = UiKit.label("", 8)
	_count.anchor_left = 1.0
	_count.anchor_right = 1.0
	_count.anchor_top = 1.0
	_count.anchor_bottom = 1.0
	_count.offset_left = -14
	_count.offset_top = -12
	_count.offset_right = -1
	_count.offset_bottom = 1
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_count)


func set_item(id: String, n: int) -> void:
	item = id
	icon = Items.icon(id) if id != "" else null
	_count.text = str(n) if n > 1 else ""
	tooltip_text = Items.item_name(id) if id != "" else ""
	modulate = Color.WHITE if id != "" else Color(1, 1, 1, 0.55)
