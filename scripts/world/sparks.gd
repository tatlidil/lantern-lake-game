class_name Sparks
extends Node2D
## Embers rising from the campfire: single art pixels that drift up, sway and fade. Lives on the
## glow layer (above the night darkness) so the sparks glow.

const COLORS := [Color(1.0, 0.95, 0.6), Color(1.0, 0.75, 0.3), Color(0.95, 0.45, 0.18)]

var rate := 0.0            # sparks per second
var _acc := 0.0
var _p: Array = []         # [pos, vel, age, life, color index]
var _rng := RandomNumberGenerator.new()


func _process(delta: float) -> void:
	_acc += rate * delta
	while _acc >= 1.0:
		_acc -= 1.0
		_p.append([Vector2(_rng.randf_range(-5, 5), 0), Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-26, -14)),
			0.0, _rng.randf_range(0.8, 1.7), _rng.randi() % 3])
	for s in _p:
		s[2] += delta
		s[1].x += sin(s[2] * 6.0 + s[3] * 10.0) * 14.0 * delta
		s[0] += s[1] * delta
	_p = _p.filter(func(s): return s[2] < s[3])
	queue_redraw()


func _draw() -> void:
	for s in _p:
		var k: float = 1.0 - s[2] / s[3]
		var c: Color = COLORS[mini(2, s[4] + int((1.0 - k) * 2.0))]
		c.a = k
		draw_rect(Rect2(s[0].round(), Vector2.ONE), c)
