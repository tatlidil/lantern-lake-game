class_name Fishing
extends Node2D
## The camper's fishing: hold E to swing (power), release to cast; the bobber drifts and nibbles,
## then dips under: press E in time to hook the fish and play the reeling game (ReelGame, HUD).
## Which fish bites depends on the spot (shore, deep water, stream) and the time of day (Items.FISH).
## Draws the rod, the line with a little sag, the bobber, ripples and the "!" above the camper.

signal reel_started(item: String, difficulty: float)
signal caught(item: String, size: int, result: Dictionary)
signal escaped(reason: String)

enum S { IDLE, CHARGE, FLIGHT, WAIT, BITE, REEL }

const CHARGE_TIME := 0.9
const FLIGHT_TIME := 0.45
const MIN_CAST := 18.0
const MAX_CAST := 78.0
const BITE_WINDOW := 1.0

var camper: Camper
var state := S.IDLE
var power := 0.0
var bobber := Vector2.ZERO        # world position
var spot := ""
var catch_item := ""
var rng := RandomNumberGenerator.new()
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _t := 0.0
var _wait := 0.0
var _nibbles: Array = []
var _nibble_t := 0.0
var _window := 0.0
var _ripples: Array = []          # [world pos, age]


func _ready() -> void:
	z_index = 2
	rng.randomize()


func busy() -> bool:
	return state != S.IDLE


func dir4() -> Vector2:
	var f := camper.facing
	if absf(f.x) > absf(f.y) * 1.1:
		return Vector2(signf(f.x), 0)
	return Vector2(0, -1 if f.y < 0 else 1)


## A water point along the facing direction at `dist` (or the farthest water before it), else INF.
func water_target(dist: float) -> Vector2:
	if camper.map == null:
		return Vector2.INF
	var d := dir4()
	var origin := camper.global_position + Vector2(0, -4)
	var step := dist
	while step >= MIN_CAST:
		var p := origin + d * step
		if camper.map.is_water_at(p):
			return p
		step -= 4.0
	return Vector2.INF


func can_fish() -> bool:
	return WorldState.has_tool(camper.pid, "rod") and water_target(MAX_CAST) != Vector2.INF


func begin_charge() -> void:
	state = S.CHARGE
	power = 0.0
	camper.velocity = Vector2.ZERO


func on_release() -> void:
	if state != S.CHARGE:
		return
	var target := water_target(lerpf(MIN_CAST + 10.0, MAX_CAST, power))
	if target == Vector2.INF:
		state = S.IDLE
		return
	if not WorldState.request({"do": "cast", "pid": camper.pid})["ok"]:
		state = S.IDLE
		camper.tired()
		return
	state = S.FLIGHT
	_t = 0.0
	_from = global_position + _tip_local()
	_to = target
	AudioService.play("cast", -6.0)


func on_press() -> void:
	match state:
		S.WAIT, S.FLIGHT:
			reel_in()
		S.BITE:
			_hook()


## Stops fishing quietly (moved away, opened a panel...).
func reel_in() -> void:
	state = S.IDLE
	_ripples.clear()
	queue_redraw()


func _hook() -> void:
	spot = camper.map.water_kind(Vector2i(bobber / 16.0))
	catch_item = Items.pick_catch(spot, Clock.phase(), rng, Events.is_active("fog"), WorldState.has_buff(camper.pid, "lucky"))
	var diff := 0.1
	if catch_item.begins_with("fish_"):
		diff = float(Items.FISH[catch_item.trim_prefix("fish_")]["difficulty"])
	state = S.REEL
	AudioService.play("splash", -6.0)
	reel_started.emit(catch_item, diff)


## Called by the reeling game when it ends.
func reel_result(success: bool) -> void:
	if state != S.REEL:
		return
	state = S.IDLE
	_ripples.clear()
	if not success:
		AudioService.play("escape", -6.0)
		escaped.emit("got_away")
		return
	var size := Items.fish_size(catch_item, rng) if catch_item.begins_with("fish_") else 0
	var r := WorldState.request({"do": "catch", "item": catch_item, "size": size, "pid": camper.pid,
		"derby": Events.is_active("derby")})
	if r["ok"]:
		AudioService.play("catch", -4.0)
	caught.emit(catch_item, size, r)


func _process(delta: float) -> void:
	if camper == null:
		return
	match state:
		S.CHARGE:
			power = minf(1.0, power + delta / CHARGE_TIME)
		S.FLIGHT:
			_t += delta / FLIGHT_TIME
			bobber = _from.lerp(_to, _t) + Vector2(0, -sin(clampf(_t, 0, 1) * PI) * 22.0)
			if _t >= 1.0:
				bobber = _to
				state = S.WAIT
				_wait = rng.randf_range(4.0, 11.0)
				if WorldState.has_buff(camper.pid, "patient"):
					_wait *= 0.6
				if WorldState.has_tool(camper.pid, "shiny_lure"):
					_wait *= 0.7
				if Clock.phase() in ["dawn", "dusk"]:
					_wait *= 0.85
				_nibbles = []
				for i in rng.randi_range(0, 2):
					_nibbles.append(rng.randf_range(0.8, _wait - 0.6))
				_ripples.append([bobber, 0.0])
				AudioService.play_at("plop", bobber, -4.0)
		S.WAIT:
			_wait -= delta
			for n in _nibbles.duplicate():
				if _wait <= n:
					_nibbles.erase(n)
					_nibble_t = 0.18
					AudioService.play_at("nibble", bobber, -6.0)
					_ripples.append([bobber, 0.25])
			if _wait <= 0.0:
				state = S.BITE
				_window = BITE_WINDOW
				AudioService.play_at("bite", bobber, -2.0)
				_ripples.append([bobber, 0.0])
				_ripples.append([bobber, -0.25])
		S.BITE:
			_window -= delta
			if _window <= 0.0:
				state = S.IDLE
				_ripples.clear()
				AudioService.play("escape", -8.0)
				escaped.emit("too_slow")
	_nibble_t = maxf(0.0, _nibble_t - delta)
	for r in _ripples:
		r[1] += delta
	_ripples = _ripples.filter(func(r): return r[1] < 1.2)
	queue_redraw()


## Rod tip relative to the camper's feet, by facing.
func _tip_local() -> Vector2:
	var d := dir4()
	if d.y > 0:
		return Vector2(6, -6)
	if d.y < 0:
		return Vector2(4, -30)
	return Vector2(d.x * 15, -22)


func _hand_local() -> Vector2:
	var d := dir4()
	if d.y > 0:
		return Vector2(5, -10)
	if d.y < 0:
		return Vector2(4, -12)
	return Vector2(d.x * 4, -10)


func _draw() -> void:
	if state == S.IDLE and _ripples.is_empty():
		return
	for r in _ripples:
		var age: float = r[1]
		if age < 0.0:
			continue
		var k := age / 1.2
		var c := Color(0.85, 0.95, 1.0, 0.55 * (1.0 - k))
		var p: Vector2 = to_local(r[0])
		_ellipse(p.round(), 3.0 + age * 9.0, 1.5 + age * 4.0, c)
	if state == S.IDLE:
		return
	var hand := _hand_local()
	var tip := _tip_local()
	if state == S.CHARGE:   # rod pulled back while charging
		tip = hand + (tip - hand).rotated(-dir4().x * 0.5 * power if dir4().x != 0 else 0.0) - dir4() * 4.0 * power
		var w := 18.0
		draw_rect(Rect2(Vector2(-w / 2, -34), Vector2(w, 3)), Color(0.1, 0.07, 0.05, 0.8))
		draw_rect(Rect2(Vector2(-w / 2, -34), Vector2(w * power, 3)), Color(1.0, 0.75, 0.35))
	draw_line(hand, tip, Color(0.42, 0.27, 0.15), 1.0)
	if state == S.CHARGE:
		return
	var b := to_local(bobber)
	if state == S.WAIT:
		b += Vector2(0, roundf(sin(Time.get_ticks_msec() / 400.0)) + (1.0 if _nibble_t > 0.0 else 0.0))
	var pts := PackedVector2Array()
	var sag := 0.0 if state == S.FLIGHT else 6.0
	for i in 9:
		var t := i / 8.0
		pts.append(tip.lerp(b, t) + Vector2(0, sin(t * PI) * sag))
	draw_polyline(pts, Color(0.92, 0.92, 0.86, 0.75), 1.0)
	if state != S.BITE and state != S.REEL:
		draw_texture(PixelArt.tex("bobber.png"), (b - Vector2(2, 5)).round())
	if state == S.BITE:
		draw_texture(PixelArt.tex("exclaim.png"), Vector2(-3, -40))


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := i / 16.0 * TAU
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, 1.0)
