class_name CampCamera
extends Camera2D
## Follow camera. Keeps the pixel art crisp: one art pixel always covers a whole number of screen
## pixels, about 240 art pixels of height on screen (3x on a 720p window, 4x on 1080p).

const ART_HEIGHT := 240.0

var target: Node2D
var _scale := 1.0   # screen pixels per canvas unit


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 6.0
	get_viewport().size_changed.connect(_update_zoom)
	_update_zoom()
	make_current()
	if target:
		global_position = target.global_position + Vector2(0, -10)
		reset_smoothing()


func set_limits(size_px: Vector2) -> void:
	limit_left = 0
	limit_top = 0
	limit_right = int(size_px.x)
	limit_bottom = int(size_px.y)


func _update_zoom() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	var vis := get_viewport().get_visible_rect().size
	var s: float = win.x / vis.x if vis.x > 0 else 1.0
	if s <= 0.0 or DisplayServer.get_name() == "headless":
		s = 1.0
		win = vis
	_scale = s
	var px := maxf(2.0, roundf(win.y / ART_HEIGHT))
	zoom = Vector2.ONE * (px / s)


## Canvas units per art pixel (for pixel-stepped shaders).
func art_pixel() -> float:
	return zoom.x


func _process(_delta: float) -> void:
	if target:
		global_position = target.global_position + Vector2(0, -10)
