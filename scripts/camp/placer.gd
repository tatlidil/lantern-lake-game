class_name Placer
extends Node2D
## Building mode: a ghost of the chosen placeable follows the spot in front of the camper, snapped
## to the tile grid, green where it fits and red where it does not. E places it (through
## WorldState, so co-op stays in sync), Esc puts it back in the satchel.

var camper: Camper
var map: MapBuilder
var item := ""
var _ghost: Sprite2D
var cells: Array = []
var valid := false


func _ready() -> void:
	z_index = 3
	_ghost = Sprite2D.new()
	_ghost.z_index = 1
	_ghost.centered = false
	add_child(_ghost)
	visible = false


func active() -> bool:
	return item != ""


func start(item_id: String) -> void:
	item = item_id
	var def: Dictionary = PixelArt.PLACED[item_id]
	_ghost.texture = PixelArt.tex(def["tex"])
	var sz := _ghost.texture.get_size()
	_ghost.offset = Vector2(-floorf(sz.x * 0.5), -sz.y + float(def["pad"]))
	visible = true
	_update()


func stop() -> void:
	item = ""
	visible = false


func _process(_delta: float) -> void:
	if active():
		_update()


func _update() -> void:
	var d := camper.facing
	var dir := Vector2(signf(d.x), 0) if absf(d.x) > absf(d.y) else Vector2(0, signf(d.y) if d.y != 0 else 1.0)
	var width := int(Items.item(item).get("width", 1))
	var reach := 14.0 + (width - 1) * 8.0 * absf(dir.x) + (14.0 if dir.y < 0 else 0.0)
	var spot := camper.global_position + Vector2(0, -4) + dir * reach
	var cell := Vector2i(floori(spot.x / 16.0), floori(spot.y / 16.0))
	cells = MapBuilder.footprint(cell, width)
	var me := Vector2i(floori(camper.global_position.x / 16.0), floori((camper.global_position.y - 3) / 16.0))
	valid = true
	for c in cells:
		if WorldState.cell_taken(Vector2i(c[0], c[1])) or Vector2i(c[0], c[1]) == me:
			valid = false
	global_position = Vector2((float(cells[0][0]) + width / 2.0) * 16.0, float(cells[0][1]) * 16.0 + 14.0)
	_ghost.modulate = Color(0.75, 1.0, 0.75, 0.8) if valid else Color(1.0, 0.45, 0.4, 0.6)
	queue_redraw()


## Footprint under the ghost: soft green cells where it fits, red where it does not.
func _draw() -> void:
	if not active():
		return
	var col := Color(0.55, 1.0, 0.5) if valid else Color(1.0, 0.35, 0.3)
	for c in cells:
		var r := Rect2(Vector2(c[0] * 16, c[1] * 16) - global_position, Vector2(16, 16))
		draw_rect(r, Color(col, 0.22))
		draw_rect(r.grow(-0.5), Color(col, 0.7), false, 1.0)


func confirm() -> Dictionary:
	_update()
	if not valid:
		AudioService.play("fail_soft", -8.0)
		return {"ok": false, "reason": "blocked"}
	var r := WorldState.request({"do": "place", "item": item, "cells": cells, "anchor": cells[0], "pid": camper.pid})
	if r["ok"]:
		AudioService.play("place", -3.0)
		if WorldState.count(camper.pid, item) <= 0:
			stop()
	return r
