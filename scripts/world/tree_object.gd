class_name TreeObject
extends Interactable
## A tree that can be chopped with the stone axe (three swings): it drops logs and a branch into the
## satchel, leaves a stump and grows back after two days.

var tex := ""
var pad := 5
var flip := false
var _sprite: Sprite2D
var _stump: Sprite2D
var _body: StaticBody2D


func _ready() -> void:
	super()
	reach = 20.0
	WorldState.register(id, "tree", {"felled": false, "hits": 0, "big": not tex.begins_with("birch")})
	_sprite = PixelArt.ground_sprite(tex, pad)
	_sprite.flip_h = flip
	add_child(_sprite)
	_stump = PixelArt.ground_sprite("stump.png", 2)
	add_child(_stump)
	for c in get_children():
		if c is StaticBody2D:
			_body = c
	WorldState.changed.connect(func(cid): if cid == id: _refresh())
	_refresh()


func felled() -> bool:
	return WorldState.get_object(id).get("felled", false)


func prompt(camper: Camper) -> String:
	if felled() or not WorldState.has_tool(camper.pid, "axe"):
		return ""
	return "Chop the tree"


func interact(camper: Camper) -> void:
	var r := WorldState.request({"do": "chop", "id": id, "pid": camper.pid})
	if not r["ok"]:
		if r["reason"] == "full":
			camper.toast.emit("Your satchel is full")
		elif r["reason"] == "tired":
			camper.tired()
		return
	AudioService.play_at("chop", global_position, -2.0)
	_shake()
	if r.get("felled", false):
		AudioService.play_at("timber", global_position, -2.0)
		camper.toast.emit("+%d logs, +1 branch" % r["n"])


func _shake() -> void:
	var tw := create_tween()
	for k in [2.0, -2.0, 1.0, 0.0]:
		tw.tween_property(_sprite, "position:x", k, 0.05)


func _refresh() -> void:
	var f := felled()
	_sprite.visible = not f
	_stump.visible = f
	if _body:
		_body.scale = Vector2(0.7, 0.7) if f else Vector2.ONE
