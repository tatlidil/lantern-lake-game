class_name RoastGame
extends PanelContainer
## Roasting a marshmallow: W / S moves it closer to or farther from the flames, E takes it out.
## Close is fast but it may catch fire; golden brown (the marked band) is perfect and makes you
## Lucky. Burnt is fine too: a charred marshmallow is still a marshmallow.

signal finished(result: String)

const GOLDEN := Vector2(0.55, 0.8)

var dist := 0.65                 # 0 = in the flames, 1 = far away
var done := 0.0                  # 0 raw .. 1 black
var burning := false
var rng := RandomNumberGenerator.new()
var _accept := 0.0
var _canvas: Control
var _hint: Label
var _flames: SpriteFrames
var _t := 0.0


func _ready() -> void:
	visible = false
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -110
	offset_right = 110
	offset_top = -128
	offset_bottom = -36
	var box := VBoxContainer.new()
	add_child(box)
	_hint = UiKit.label("W / S: closer · farther    E: take it out", 9, UiKit.INK_DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(200, 70)
	_canvas.draw.connect(_draw_game)
	box.add_child(_canvas)
	_flames = PixelArt.strip_frames("flames.png", 4, 8.0)
	rng.randomize()


func start() -> void:
	dist = 0.65
	done = 0.0
	burning = false
	_accept = 0.25
	visible = true


## One step; `closer` in -1..1 (positive moves it towards the fire). Public for tests.
func step(delta: float, closer: float) -> void:
	dist = clampf(dist - closer * delta * 0.9, 0.0, 1.0)
	if burning:
		done += 0.6 * delta
	else:
		done += lerpf(0.42, 0.03, dist) * delta
		if dist < 0.22 and done > 0.35 and rng.randf() < 1.1 * delta:
			burning = true
			AudioService.play("flare", -6.0)
	done = minf(done, 1.2)


func result() -> String:
	if burning or done > GOLDEN.y:
		return "charred_marshmallow"
	return "golden_marshmallow" if done >= GOLDEN.x else "toasted_marshmallow"


func take_out() -> void:
	if not visible:
		return
	visible = false
	finished.emit(result())


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_accept = maxf(0.0, _accept - delta)
	step(delta, Input.get_axis("move_down", "move_up"))
	_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and _accept <= 0.0 and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		take_out()


static func mallow_color(d: float) -> Color:
	var stops := [[0.0, Color(0.98, 0.97, 0.94)], [0.55, Color(0.92, 0.68, 0.32)], [0.8, Color(0.56, 0.33, 0.15)],
		[1.0, Color(0.13, 0.1, 0.08)]]
	for i in stops.size() - 1:
		if d <= stops[i + 1][0]:
			return (stops[i][1] as Color).lerp(stops[i + 1][1], (d - stops[i][0]) / (stops[i + 1][0] - stops[i][0]))
	return stops[-1][1]


func _draw_game() -> void:
	var frame := _flames.get_frame_texture("default", int(_t * 8.0) % 4)
	_canvas.draw_texture_rect(frame, Rect2(Vector2(14, 0), Vector2(32, 44)), false)
	_canvas.draw_rect(Rect2(Vector2(8, 44), Vector2(44, 4)), Color(0.35, 0.33, 0.32))
	var mx := lerpf(30.0, 150.0, dist)
	var my := 22.0 + sin(_t * 3.0) * 1.0
	_canvas.draw_line(Vector2(mx + 4, my), Vector2(196, my + 14), Color(0.55, 0.36, 0.2), 2.0)
	var c := mallow_color(minf(done, 1.0))
	_canvas.draw_rect(Rect2(Vector2(mx - 7, my - 6), Vector2(12, 11)), c)
	_canvas.draw_rect(Rect2(Vector2(mx - 7, my - 6), Vector2(12, 3)), c.lightened(0.2))
	_canvas.draw_rect(Rect2(Vector2(mx - 7, my - 6), Vector2(12, 11)), Color(0.1, 0.08, 0.07), false, 1.0)
	if burning:
		var f2 := _flames.get_frame_texture("default", int(_t * 10.0 + 2) % 4)
		_canvas.draw_texture_rect(f2, Rect2(Vector2(mx - 8, my - 22), Vector2(14, 18)), false)
	var bar := Rect2(Vector2(10, 58), Vector2(180, 6))
	_canvas.draw_rect(bar, Color(0.12, 0.09, 0.07))
	_canvas.draw_rect(Rect2(bar.position + Vector2(bar.size.x * GOLDEN.x, 0), Vector2(bar.size.x * (GOLDEN.y - GOLDEN.x), 6)), Color(0.95, 0.72, 0.3, 0.45))
	_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(done, 0.0, 1.0), 6)), c)
	_canvas.draw_rect(bar, Color(0.62, 0.46, 0.3), false, 1.0)
