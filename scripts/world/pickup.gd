class_name Pickup
extends Interactable
## An item lying on the ground (branch, stones, mushrooms). Picking it up goes through WorldState, so
## in co-op only one player can take it; the sprite disappears for everyone when the state says it is
## taken, and it comes back a day or two later.

const SPRITES := {"branch": "branch.png", "stone": "pebbles.png", "mushroom": "mushrooms.png"}
const PROMPTS := {"branch": "Pick up the branch", "stone": "Pick up stones", "mushroom": "Pick mushrooms"}

var item := "branch"


func _ready() -> void:
	super()
	reach = 16.0
	add_child(PixelArt.ground_sprite(SPRITES.get(item, "branch.png"), 1))
	WorldState.register(id, "pickup", {"item": item, "taken": false})
	WorldState.changed.connect(_on_changed)
	_refresh()


func prompt(_camper: Camper) -> String:
	return PROMPTS.get(item, "Pick up")


func interact(camper: Camper) -> void:
	var r := WorldState.request({"do": "pickup", "id": id, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("berry_pick" if item == "mushroom" else "pickup_stick", -4.0, randf_range(0.95, 1.08))
		camper.toast.emit("+1 %s" % Items.item_name(item).to_lower())
	elif r["reason"] == "full":
		camper.toast.emit("Your satchel is full")
	elif r["reason"] == "tired":
		camper.tired()


func _on_changed(changed_id: String) -> void:
	if changed_id == id:
		_refresh()


func _refresh() -> void:
	var taken: bool = WorldState.get_object(id).get("taken", false)
	visible = not taken
	if taken:
		remove_from_group("interactable")
	elif not is_in_group("interactable"):
		add_to_group("interactable")
