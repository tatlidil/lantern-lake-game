class_name SkyFx
extends CanvasLayer
## Sky and weather on top of the lit world (below the HUD):
##   shooting stars during a meteor shower: while one falls, E makes a wish (a star shard)
##   the northern lights: soft green and violet curtains swaying across the upper sky
##   morning mist: drifting, pixel-stepped fog anchored to the world (it stays put as you walk)

const FOG_SHADER := """
shader_type canvas_item;
uniform vec2 rect_size = vec2(640.0, 360.0);
uniform vec2 cam = vec2(0.0);
uniform float zoom = 3.0;
uniform float amount = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float px = zoom * 2.0;
	vec2 sp = (floor(UV * rect_size / px) + 0.5) * px;
	vec2 wp = (sp - rect_size * 0.5) / zoom + cam;
	float n = vnoise(wp / 56.0 + vec2(TIME * 0.05, 0.0)) * 0.6 + vnoise(wp / 21.0 - vec2(TIME * 0.09, TIME * 0.02)) * 0.4;
	n = floor(n * 5.0) / 5.0;
	COLOR = vec4(0.86, 0.89, 0.93, amount * (0.12 + 0.42 * n));
}
"""

const METEOR_LIFE := 0.9
const WISH_GRACE := 0.35

var camera: CampCamera
var meteors: Array = []          # [pos, vel, age, wished]
var _fog: ColorRect
var _sky: Control
var _next_meteor := 2.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 4
	add_to_group("sky_fx")
	_rng.randomize()
	_fog = ColorRect.new()
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = FOG_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	_fog.material = m
	add_child(_fog)
	_fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky = Control.new()
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sky.material = add
	add_child(_sky)
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.draw.connect(_draw_sky)


## A shooting star is falling right now and hasn't been wished on yet.
func wish_open() -> bool:
	for m in meteors:
		if not m[3] and m[2] < METEOR_LIFE + WISH_GRACE:
			return true
	return false


## Marks the current shooting star as wished on (returns false if none).
func take_wish() -> bool:
	for m in meteors:
		if not m[3] and m[2] < METEOR_LIFE + WISH_GRACE:
			m[3] = true
			return true
	return false


func spawn_meteor() -> void:
	var s := _sky.size
	var left := _rng.randf() < 0.5
	var pos := Vector2(_rng.randf_range(s.x * 0.2, s.x * 0.8), _rng.randf_range(s.y * 0.05, s.y * 0.3))
	var vel := Vector2(-1.0 if left else 1.0, 0.55).normalized() * _rng.randf_range(260.0, 360.0)
	meteors.append([pos, vel, 0.0, false])
	AudioService.play("meteor", -12.0, _rng.randf_range(0.9, 1.1))


func _process(delta: float) -> void:
	_t += delta
	var fog := Events.fog_amount()
	_fog.visible = fog > 0.01
	if _fog.visible:
		var m: ShaderMaterial = _fog.material
		m.set_shader_parameter("rect_size", _fog.size)
		m.set_shader_parameter("amount", fog)
		if camera:
			m.set_shader_parameter("cam", camera.get_screen_center_position())
			m.set_shader_parameter("zoom", camera.zoom.x)
	if Events.is_active("meteors"):
		_next_meteor -= delta
		if _next_meteor <= 0.0:
			_next_meteor = _rng.randf_range(2.5, 7.0)
			spawn_meteor()
	for m in meteors:
		m[2] += delta
		m[0] += m[1] * delta
	meteors = meteors.filter(func(m): return m[2] < METEOR_LIFE + 0.6)
	_sky.queue_redraw()


func _draw_sky() -> void:
	var px := camera.art_pixel() if camera else 2.0
	var aurora := Events.aurora_amount()
	if aurora > 0.0:
		_draw_aurora(aurora, px)
	for m in meteors:
		var age: float = m[2]
		var k := clampf(1.0 - age / METEOR_LIFE, 0.0, 1.0)
		if k <= 0.0 and not m[3]:
			continue
		var head: Vector2 = m[0]
		var dir: Vector2 = (m[1] as Vector2).normalized()
		for i in 14:
			var p := (head - dir * i * px * 1.6) / px
			var c := Color(1.0, 0.97, 0.85, k * (1.0 - i / 14.0))
			_sky.draw_rect(Rect2(p.floor() * px, Vector2(px, px)), c)
		_sky.draw_rect(Rect2((head / px).floor() * px - Vector2(px, px) * 0.5, Vector2(px, px) * 2.0), Color(1, 1, 1, k))
		if m[3]:   # a wish sparkles where the star was
			var s := clampf(age / (METEOR_LIFE + 0.6), 0.0, 1.0)
			for a in 4:
				var d := Vector2.from_angle(a * TAU / 4.0 + s) * (4.0 + s * 18.0) * px * 0.4
				_sky.draw_rect(Rect2(((head + d) / px).floor() * px, Vector2(px, px)), Color(0.8, 0.9, 1.0, 1.0 - s))


func _draw_aurora(amount: float, px: float) -> void:
	var s := _sky.size
	var bands := [[Color(0.25, 1.0, 0.55), 0.0, 0.06], [Color(0.3, 0.85, 1.0), 2.1, 0.14], [Color(0.65, 0.4, 1.0), 4.2, 0.22]]
	var step := px * 2.0
	var x := 0.0
	while x < s.x:
		for b in bands:
			var col: Color = b[0]
			var ph: float = b[1]
			var top: float = s.y * float(b[2]) + sin(x * 0.006 + _t * 0.25 + ph) * s.y * 0.06 + sin(x * 0.017 - _t * 0.4 + ph) * s.y * 0.025
			var flick := 0.6 + 0.4 * sin(x * 0.03 + _t * 1.3 + ph)
			var height := s.y * (0.12 + 0.06 * sin(x * 0.011 + ph))
			var rows := 6
			for r in rows:
				var a := amount * flick * 0.24 * (1.0 - float(r) / rows)
				_sky.draw_rect(Rect2(Vector2(x, floorf((top + r * height / rows) / px) * px), Vector2(step, ceilf(height / rows / px) * px)), Color(col, a))
		x += step
