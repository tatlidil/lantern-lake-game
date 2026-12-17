class_name CatchCard
extends CosyPanel
## "You caught a ...!" card: the fish big, its size, and whether it is new in the journal or a new
## best. Closes with E / Esc.

var _icon: TextureRect
var _name: Label
var _detail: Label
var _badge: Label


func _ready() -> void:
	super()
	offset_left = -95
	offset_right = 95
	offset_top = -80
	offset_bottom = 70
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.PAPER, Color(0.55, 0.4, 0.26), 3))
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	_badge = _ink("", 10, Color(0.2, 0.45, 0.2))
	box.add_child(_badge)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(64, 64)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(_icon)
	_name = _ink("", 13, UiKit.PAPER_INK)
	box.add_child(_name)
	_detail = _ink("", 9, Color(0.42, 0.32, 0.24))
	box.add_child(_detail)
	box.add_child(_ink("[E] lovely", 8, Color(0.5, 0.4, 0.3)))


func _ink(text: String, size: int, color: Color) -> Label:
	var l := UiKit.label(text, size, color)
	l.add_theme_constant_override("outline_size", 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func show_catch(c: Camper, item: String, size_cm: int, result: Dictionary) -> void:
	_icon.texture = Items.icon(item)
	if not result.get("ok", false):
		_badge.text = ""
		_name.text = Items.item_name(item)
		_detail.text = "Your satchel is full, so you let it go."
	elif item.begins_with("fish_"):
		_name.text = Items.item_name(item)
		_detail.text = "%d cm" % size_cm
		_badge.text = "New in your journal!" if result.get("first", false) else ("New personal best!" if result.get("record", false) else "")
		if result.get("derby_best", false):
			_badge.text = (_badge.text + "\n" if _badge.text != "" else "") + "Best of the derby so far!"
	else:
		_badge.text = ""
		_name.text = Items.item_name(item)
		_detail.text = str(Items.item(item).get("desc", ""))
	open(c)
