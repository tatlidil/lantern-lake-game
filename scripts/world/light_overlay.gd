class_name LightOverlay
extends CanvasLayer
## Time-of-day colour and warm lights. A multiply pass tints the whole world (golden hour, dusk,
## deep blue night) and lifts it back towards each light's colour near campfires and lanterns; a soft
## additive pass adds a little bloom at night. Falloff is stepped in art-pixel blocks and a few bands
## to match the pixel art (like DiscoDino's night overlay). Above the world, below the glow layer.

const MAX_LIGHTS := 16
## Multiply colour through the day: [hour, colour].
const SKY := [
	[0.0, Color(0.2, 0.24, 0.44)], [4.5, Color(0.2, 0.24, 0.44)], [5.5, Color(0.42, 0.38, 0.56)],
	[6.5, Color(0.93, 0.76, 0.72)], [7.5, Color(1.0, 0.96, 0.9)], [9.0, Color(1, 1, 1)],
	[16.0, Color(1, 1, 1)], [17.3, Color(1.0, 0.94, 0.82)], [18.6, Color(1.0, 0.8, 0.64)],
	[19.6, Color(0.64, 0.48, 0.6)], [20.6, Color(0.32, 0.32, 0.54)], [21.5, Color(0.2, 0.24, 0.44)],
	[24.0, Color(0.2, 0.24, 0.44)],
]
const SHADER_MUL := """
shader_type canvas_item;
render_mode blend_mul, unshaded;
uniform vec4 ambient : source_color = vec4(1.0);
uniform vec2 rect_size = vec2(640.0, 360.0);
uniform float px_size = 3.0;
uniform int light_count = 0;
uniform vec4 lights[16];
uniform vec4 light_colors[16];
void fragment() {
	vec2 p = (floor(UV * rect_size / px_size) + 0.5) * px_size;
	vec3 col = ambient.rgb;
	for (int i = 0; i < 16; i++) {
		if (i >= light_count) { break; }
		vec4 L = lights[i];
		float k = clamp(pow(max(1.0 - distance(p, L.xy) / L.z, 0.0), 1.5) * 1.3, 0.0, 1.0);
		k = ceil(k * 7.0) / 7.0;
		col = max(col, mix(ambient.rgb, light_colors[i].rgb, k * L.w));
	}
	COLOR = vec4(col, 1.0);
}
"""
const SHADER_ADD := """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform vec2 rect_size = vec2(640.0, 360.0);
uniform float px_size = 3.0;
uniform float amount = 0.0;
uniform vec4 haze : source_color = vec4(0.0);
uniform int light_count = 0;
uniform vec4 lights[16];
uniform vec4 light_colors[16];
void fragment() {
	vec2 p = (floor(UV * rect_size / px_size) + 0.5) * px_size;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		if (i >= light_count) { break; }
		vec4 L = lights[i];
		float k = clamp(1.0 - distance(p, L.xy) / (L.z * 0.85), 0.0, 1.0);
		k = ceil(k * k * 6.0) / 6.0;
		glow += light_colors[i].rgb * vec3(1.0, 0.55, 0.22) * k * L.w;
	}
	COLOR = vec4(haze.rgb + glow * amount, 1.0);
}
"""

var camera: CampCamera
var ambient := Color.WHITE
var light_count := 0           # for tests
var _mul: ColorRect
var _add: ColorRect


func _ready() -> void:
	layer = 2
	_mul = _rect(SHADER_MUL)
	_add = _rect(SHADER_ADD)


func _rect(code: String) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


## Soft warm haze added at golden hour (and a faint pink one at dawn).
static func haze_color(hour: float) -> Color:
	var gold := 1.0 - absf(hour - 18.2) / 1.4
	var dawn := 1.0 - absf(hour - 6.4) / 0.9
	if gold > 0.0:
		return Color(0.075, 0.04, 0.0) * smoothstep(0.0, 1.0, gold)
	if dawn > 0.0:
		return Color(0.04, 0.018, 0.025) * smoothstep(0.0, 1.0, dawn)
	return Color(0, 0, 0)


static func sky_color(hour: float) -> Color:
	for i in SKY.size() - 1:
		var a: Array = SKY[i]
		var b: Array = SKY[i + 1]
		if hour >= a[0] and hour <= b[0]:
			var t := (hour - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0]))
			return (a[1] as Color).lerp(b[1], smoothstep(0.0, 1.0, t))
	return SKY[0][1]


func _process(_delta: float) -> void:
	ambient = sky_color(Clock.hour)
	var night := Clock.darkness()
	var vp := get_viewport()
	var xf := vp.get_canvas_transform()
	var zoom := camera.art_pixel() if camera else 1.0
	var pos := PackedVector4Array()
	var cols := PackedVector4Array()
	var screen := Rect2(Vector2.ZERO, _mul.size).grow(160.0 * zoom)
	for n in get_tree().get_nodes_in_group("light_source"):
		for l in (n as Interactable).lights():
			if pos.size() >= MAX_LIGHTS:
				break
			var sp: Vector2 = xf * (l["pos"] as Vector2)
			if not screen.has_point(sp):
				continue
			var c: Color = l["color"]
			pos.append(Vector4(sp.x, sp.y, float(l["radius"]) * zoom, float(l["strength"])))
			cols.append(Vector4(c.r, c.g, c.b, 1.0))
	light_count = pos.size()
	while pos.size() < MAX_LIGHTS:
		pos.append(Vector4(-9999, -9999, 1, 0))
		cols.append(Vector4.ZERO)
	for r in [_mul, _add]:
		var m: ShaderMaterial = r.material
		m.set_shader_parameter("rect_size", r.size)
		m.set_shader_parameter("px_size", maxf(1.0, zoom))
		m.set_shader_parameter("light_count", light_count)
		m.set_shader_parameter("lights", pos)
		m.set_shader_parameter("light_colors", cols)
	(_mul.material as ShaderMaterial).set_shader_parameter("ambient", ambient)
	var haze := haze_color(Clock.hour)
	(_add.material as ShaderMaterial).set_shader_parameter("amount", 0.3 * night)
	(_add.material as ShaderMaterial).set_shader_parameter("haze", haze)
	_add.visible = (night > 0.02 and light_count > 0) or haze.r > 0.001
	_mul.visible = ambient != Color.WHITE
