class_name Fireflies
extends Node2D
## Fireflies over the meadow and the shore after dusk: soft blinking pixels drifting around their
## spot. Drawn on the glow layer so they shine above the night darkness.

const COUNT := 70

var _flies: Array = []      # [anchor, phase, speed, blink]
var _t := 0.0


func setup(map: MapBuilder, seed_value: int = 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tries := 0
	while _flies.size() < COUNT and tries < 5000:
		tries += 1
		var cell := Vector2i(rng.randi_range(2, map.width - 3), rng.randi_range(2, map.height - 3))
		if map.ground_at(cell.x, cell.y) != ".":
			continue
		if map.water_distance(Vector2(cell * 16), 4) == INF and rng.randf() < 0.6:
			continue   # more of them near water
		var anchor := Vector2(cell * 16) + Vector2(rng.randf_range(0, 16), rng.randf_range(-6, 10))
		_flies.append([anchor, rng.randf() * TAU, rng.randf_range(0.3, 0.8), rng.randf_range(1.8, 4.0)])


func _process(delta: float) -> void:
	_t += delta
	visible = Clock.darkness() > 0.35
	if visible:
		queue_redraw()


func _draw() -> void:
	var a := clampf((Clock.darkness() - 0.35) / 0.4, 0.0, 1.0)
	for f in _flies:
		var ph: float = f[1]
		var sp: float = f[2]
		var p: Vector2 = f[0] + Vector2(sin(_t * sp + ph) * 10.0, sin(_t * sp * 1.3 + ph * 2.0) * 6.0 - 4.0)
		var blink := sin(_t * TAU / float(f[3]) + ph)
		if blink < 0.2:
			continue
		var k := (blink - 0.2) / 0.8 * a
		p = p.round()
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(0.85, 1.0, 0.45, 0.18 * k))
		draw_rect(Rect2(p, Vector2.ONE), Color(0.95, 1.0, 0.6, k))
