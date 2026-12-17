class_name ReelGame
extends PanelContainer
## Reeling a fish in: hold E (or Space) to push the green zone right, let go and it drifts back.
## Keep the fish inside the zone to fill the catch bar; harder fish dart around more. Forgiving by
## design: the bar starts a third full and empties slowly.

signal finished(success: bool)

const TRACK := 150.0
const START := 0.32

var difficulty := 0.2
var bonus_width := 0.0           # the fine line widens the zone
var progress := START
var zone_x := 0.0
var zone_v := 0.0
var fish_x := 0.0
var _fish_target := 0.0
var _retarget := 0.0
var _tick := 0.0
var _rng := RandomNumberGenerator.new()
var _canvas: Control
var _icon: Texture2D


func _ready() -> void:
	visible = false
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -90
	offset_right = 90
	offset_top = -78
	offset_bottom = -40
	var box := VBoxContainer.new()
	add_child(box)
	var l := UiKit.label("Hold E to reel  ·  keep the fish in the green", 9, UiKit.INK_DIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(TRACK + 10, 20)
	_canvas.draw.connect(_draw_game)
	box.add_child(_canvas)
	_rng.randomize()
	_icon = PixelArt.tex("fish_perch.png")


func zone_width() -> float:
	return lerpf(62.0, 34.0, difficulty) + bonus_width


func start(diff: float) -> void:
	difficulty = clampf(diff, 0.0, 1.0)
	progress = START
	zone_x = TRACK * 0.5 - zone_width() * 0.5
	zone_v = 0.0
	fish_x = TRACK * 0.5
	_fish_target = fish_x
	_retarget = 0.4
	visible = true


func fish_inside() -> bool:
	return fish_x >= zone_x and fish_x <= zone_x + zone_width()


## One simulation step; `holding` = the reel key is held. Public so tests can drive it.
func step(delta: float, holding: bool) -> void:
	zone_v += (520.0 if holding else -430.0) * delta
	zone_v = clampf(zone_v, -170.0, 170.0)
	zone_x += zone_v * delta
	var w := zone_width()
	if zone_x < 0.0:
		zone_x = 0.0
		zone_v = absf(zone_v) * 0.25
	elif zone_x > TRACK - w:
		zone_x = TRACK - w
		zone_v = -absf(zone_v) * 0.25
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = _rng.randf_range(lerpf(1.4, 0.45, difficulty), lerpf(2.0, 0.9, difficulty))
		_fish_target = _rng.randf_range(6.0, TRACK - 6.0)
	fish_x = move_toward(fish_x, _fish_target, lerpf(35.0, 120.0, difficulty) * delta)
	if fish_inside():
		progress += 0.34 * delta
	else:
		progress -= (0.14 + 0.2 * difficulty) * delta


func _process(delta: float) -> void:
	if not visible:
		return
	step(delta, Input.is_action_pressed("interact"))
	_tick -= delta
	if fish_inside() and _tick <= 0.0:
		_tick = 0.11
		AudioService.play("reel_tick", -14.0, randf_range(0.95, 1.05))
	_canvas.queue_redraw()
	if progress >= 1.0 or progress <= 0.0:
		visible = false
		finished.emit(progress >= 1.0)


func _draw_game() -> void:
	var o := Vector2(5, 2)
	_canvas.draw_rect(Rect2(o, Vector2(TRACK, 10)), Color(0.12, 0.2, 0.26))
	_canvas.draw_rect(Rect2(o + Vector2(zone_x, 0), Vector2(zone_width(), 10)), Color(0.45, 0.75, 0.4, 0.85))
	_canvas.draw_texture(_icon, (o + Vector2(fish_x - 8, -3)).round(), Color(0.1, 0.08, 0.06, 0.95))
	_canvas.draw_rect(Rect2(o + Vector2(0, 13), Vector2(TRACK, 3)), Color(0.12, 0.09, 0.07))
	_canvas.draw_rect(Rect2(o + Vector2(0, 13), Vector2(TRACK * clampf(progress, 0, 1), 3)), UiKit.ACCENT)
