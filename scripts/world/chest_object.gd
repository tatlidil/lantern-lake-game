class_name ChestObject
extends Interactable
## Storage shared by everyone at the camp: the old crate (12 kinds of things) and wooden chests the
## players build (18). Contents live in WorldState; the chest panel shows them next to the satchel.

var crate := false
var _closed: Sprite2D
var _open: Sprite2D


func _ready() -> void:
	super()
	reach = 22.0
	add_to_group("map_marker")
	if crate:   # the caretaker left a few things to get a new camper started
		WorldState.register(id, "chest", {"slots": {"seeds_potato": 3, "seeds_carrot": 3, "seeds_tomato": 2,
			"marshmallow": 4}})
	if not crate:
		_closed = PixelArt.ground_sprite("chest.png", 3)
		_open = PixelArt.ground_sprite("chest_open.png", 3)
		add_child(_closed)
		add_child(_open)
		set_open(false)


func title() -> String:
	return "Old crate" if crate else "Wooden chest"


func prompt(_camper: Camper) -> String:
	return "Open the %s" % title().to_lower()


func interact(camper: Camper) -> void:
	AudioService.play("chest_open", -5.0)
	set_open(true)
	camper.panel_requested.emit("chest", self)


func set_open(on: bool) -> void:
	if _closed:
		_closed.visible = not on
		_open.visible = on


func slots() -> Dictionary:
	return WorldState.get_object(id).get("slots", {})
