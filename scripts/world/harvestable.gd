class_name Harvestable
extends Interactable
## Plants that give something by hand and grow back (Items.HARVEST): berry bushes, tall grass
## (fibre), apple and linden trees, hazel bushes, mint by the water.

const SPRITES := {
	"bush": ["berry_bush.png", "berry_bush_empty.png", 3],
	"grass": ["tall_grass.png", "stubble.png", 1],
	"apple": ["apple_tree.png", "apple_tree_bare.png", 6],
	"linden": ["linden.png", "linden_bare.png", 6],
	"hazel": ["hazel.png", "hazel_bare.png", 3],
	"mint": ["mint.png", "mint_picked.png", 1],
}

var kind := "bush"
var flip := false
var _full: Sprite2D
var _empty: Sprite2D


func _ready() -> void:
	super()
	reach = 22.0 if kind in ["apple", "linden"] else 18.0
	WorldState.register(id, "harvest", {"kind": kind, "ready": true})
	var spr: Array = SPRITES[kind]
	_full = PixelArt.ground_sprite(spr[0], spr[2])
	_empty = PixelArt.ground_sprite(spr[1], spr[2])
	_full.flip_h = flip
	_empty.flip_h = flip
	add_child(_full)
	add_child(_empty)
	WorldState.changed.connect(func(cid): if cid == id: _refresh())
	_refresh()


func ready_to_pick() -> bool:
	return WorldState.get_object(id).get("ready", false)


func prompt(_camper: Camper) -> String:
	if not ready_to_pick():
		return ""
	return Items.HARVEST[kind]["verb"]


func interact(camper: Camper) -> void:
	var r := WorldState.request({"do": "harvest", "id": id, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("pull_grass" if kind == "grass" else "berry_pick", -5.0, randf_range(0.95, 1.08))
		camper.toast.emit("+%d %s" % [r["n"], Items.item_name(r["item"]).to_lower()])
	elif r["reason"] == "full":
		camper.toast.emit("Your satchel is full")
	elif r["reason"] == "tired":
		camper.tired()


func _refresh() -> void:
	var r := ready_to_pick()
	_full.visible = r
	_empty.visible = not r
