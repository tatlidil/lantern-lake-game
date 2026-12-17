class_name TeaGame
extends PanelContainer
## Brewing tea: the kettle heats up; press E as it comes to the boil (the green band) for a
## perfect brew, which makes two cups. Too early or too late is still a fine cup of tea.

signal finished(recipe: String, perfect: bool)

const WINDOW := Vector2(0.72, 0.86)
const HEAT_TIME := 3.2

var recipe := ""
var heat := 0.0
var _accept := 0.0
var _canvas: Control
var _label: Label


func _ready() -> void:
	visible = false
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -95
	offset_right = 95
	offset_top = -86
	offset_bottom = -40
	var box := VBoxContainer.new()
	add_child(box)
	_label = UiKit.label("Press E as it comes to the boil", 9, UiKit.INK_DIM)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(170, 18)
	_canvas.draw.connect(_draw_game)
	box.add_child(_canvas)


func start(r: String) -> void:
	recipe = r
	heat = 0.0
	_accept = 0.25
	visible = true


func perfect() -> bool:
	return heat >= WINDOW.x and heat <= WINDOW.y


## Take the kettle off the fire (E). Public for tests.
func pour() -> void:
	if not visible:
		return
	visible = false
	finished.emit(recipe, perfect())


func _process(delta: float) -> void:
	if not visible:
		return
	_accept = maxf(0.0, _accept - delta)
	heat += delta / HEAT_TIME
	if heat >= 1.0:
		heat = 1.0
		pour()
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _accept <= 0.0 and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		pour()


func _draw_game() -> void:
	var w := 160.0
	var o := Vector2(5, 4)
	_canvas.draw_rect(Rect2(o, Vector2(w, 10)), Color(0.16, 0.12, 0.1))
	_canvas.draw_rect(Rect2(o + Vector2(w * WINDOW.x, 0), Vector2(w * (WINDOW.y - WINDOW.x), 10)), Color(0.45, 0.75, 0.4, 0.85))
	_canvas.draw_rect(Rect2(o, Vector2(w * heat, 10)), Color(0.95, 0.55, 0.3, 0.55))
	_canvas.draw_rect(Rect2(Vector2(o.x + w * heat - 1, o.y - 3), Vector2(3, 16)), Color(1.0, 0.95, 0.85))
	if heat > 0.6:   # a little steam
		for i in 3:
			var t := Time.get_ticks_msec() / 300.0 + i
			_canvas.draw_rect(Rect2(Vector2(o.x + w * heat - 2 + sin(t) * 2, o.y - 5 - i * 2), Vector2(1, 1)), Color(1, 1, 1, 0.6))
