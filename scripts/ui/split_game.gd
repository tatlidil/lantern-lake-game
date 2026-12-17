class_name SplitGame
extends PanelContainer
## Splitting a log at the chopping block: three swings. Press E when the marker is in the middle;
## each swing is a little quicker. One log always gives 1 firewood, plus one for every good swing.

signal finished(hits: int)

const SPEEDS := [0.9, 1.25, 1.6]     # bar widths per second
const ZONES := [0.26, 0.2, 0.15]

var swing := 0
var hits := 0
var marker := 0.0
var _dir := 1.0
var _accept := 0.0
var _flash := 0.0
var _flash_good := false
var _done_t := -1.0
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
	_label = UiKit.label("", 9, UiKit.INK_DIM)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(170, 18)
	_canvas.draw.connect(_draw_game)
	box.add_child(_canvas)


func start() -> void:
	swing = 0
	hits = 0
	marker = 0.0
	_dir = 1.0
	_accept = 0.2
	_done_t = -1.0
	visible = true
	_update_label()


func in_zone() -> bool:
	return absf(marker - 0.5) <= ZONES[mini(swing, 2)] * 0.5


## One swing of the axe (E). Public for tests.
func press() -> void:
	if swing >= 3:
		return
	var good := in_zone()
	if good:
		hits += 1
		AudioService.play("split_crack", -4.0, randf_range(0.95, 1.05))
	else:
		AudioService.play("split_miss", -6.0)
	_flash = 0.35
	_flash_good = good
	swing += 1
	_update_label()
	if swing >= 3:
		_done_t = 0.5


func _update_label() -> void:
	_label.text = "Press E in the middle  ·  swing %d of 3" % mini(swing + 1, 3) if swing < 3 else "%d good swings" % hits


func _process(delta: float) -> void:
	if not visible:
		return
	_accept = maxf(0.0, _accept - delta)
	_flash = maxf(0.0, _flash - delta)
	if swing < 3:
		marker += _dir * SPEEDS[swing] * delta
		if marker > 1.0:
			marker = 2.0 - marker
			_dir = -1.0
		elif marker < 0.0:
			marker = -marker
			_dir = 1.0
	elif _done_t >= 0.0:
		_done_t -= delta
		if _done_t < 0.0:
			visible = false
			finished.emit(hits)
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _accept <= 0.0 and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		press()


func _draw_game() -> void:
	var w := 160.0
	var o := Vector2(5, 4)
	_canvas.draw_rect(Rect2(o, Vector2(w, 10)), Color(0.24, 0.16, 0.1))
	var z: float = ZONES[mini(swing, 2)]
	_canvas.draw_rect(Rect2(o + Vector2(w * (0.5 - z * 0.5), 0), Vector2(w * z, 10)), Color(0.45, 0.75, 0.4, 0.85))
	var mx := o.x + w * marker
	_canvas.draw_rect(Rect2(Vector2(mx - 1, o.y - 3), Vector2(3, 16)), Color(1.0, 0.95, 0.85))
	if _flash > 0.0:
		var c := Color(0.6, 1.0, 0.5, _flash * 2.0) if _flash_good else Color(1.0, 0.5, 0.4, _flash * 2.0)
		_canvas.draw_rect(Rect2(o, Vector2(w, 10)), c, false, 1.0)
	for i in 3:
		var col := UiKit.ACCENT if i < swing else Color(0.4, 0.3, 0.22)
		_canvas.draw_rect(Rect2(Vector2(w + 8, 2 + i * 5), Vector2(3, 3)), col)
