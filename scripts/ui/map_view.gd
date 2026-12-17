class_name MapView
extends Control
## Draws the camp map (CampMapData) with markers: the camper, the campfire, lanterns (lit or not),
## chests, beds and workbenches you have found. `mini` shows a window around the camper at 2 px per
## tile; the full map fits the whole camp.

var data: CampMapData
var camper: Camper
var mini := true
var _t := 0.0


var _redraw_t := 0.0


func _process(delta: float) -> void:
	_t += delta
	_redraw_t -= delta
	if visible and is_visible_in_tree() and _redraw_t <= 0.0:
		_redraw_t = 0.1   # 10 times a second is plenty for a map
		queue_redraw()


func _px() -> float:
	if mini:
		return 2.0
	return maxf(1.0, floorf(minf(size.x / data.width, size.y / data.height)))


## Top-left map cell (fractional) shown at the control's origin.
func _origin(px: float) -> Vector2:
	if not mini:
		return -((size / px) - Vector2(data.width, data.height)) * 0.5
	var view := size / px
	var c := camper.global_position / 16.0 - view * 0.5
	return Vector2(clampf(c.x, 0, maxf(0, data.width - view.x)), clampf(c.y, 0, maxf(0, data.height - view.y))).round()


func _draw() -> void:
	if data == null or camper == null:
		return
	data.update_texture()
	var px := _px()
	var o := _origin(px)
	var view := size / px
	if mini:
		draw_texture_rect_region(data.texture, Rect2(Vector2.ZERO, size), Rect2(o, view))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), CampMapData.FOG)
		draw_texture_rect(data.texture, Rect2(-o * px, Vector2(data.width, data.height) * px), false)
	for n in get_tree().get_nodes_in_group("map_marker"):
		var col := Color.TRANSPARENT
		var r := 1.5 if mini else 2.5
		if n is Campfire:
			col = Color(1.0, 0.6, 0.2) if n.state() != "out" else Color(0.55, 0.5, 0.45)
		elif n is CampObject and n.kind == "lantern":
			col = Color(1.0, 0.9, 0.45) if n.lit() else Color(0.6, 0.6, 0.55)
			r += 0.5
		elif n is ChestObject or (n is CampObject and n.kind in ["bed", "workbench"]):
			col = Color(0.75, 0.52, 0.3)
		if col.a == 0.0 or not data.explored(Vector2i(n.global_position / 16.0)):
			continue
		var p: Vector2 = (n.global_position / 16.0 - o) * px
		if Rect2(Vector2.ZERO, size).has_point(p):
			draw_circle(p, r + 0.8, Color(0.08, 0.06, 0.05))
			draw_circle(p, r, col)
	var me := (camper.global_position / 16.0 - o) * px
	var blink := 0.75 + 0.25 * sin(_t * 5.0)
	draw_circle(me, 3.0 if not mini else 2.2, Color(0.08, 0.06, 0.05))
	draw_circle(me, 2.2 if not mini else 1.5, Color(1.0, 0.96, 0.85, blink))
