class_name Interactable
extends Node2D
## Something the camper can use with the interact key when standing close enough.
## Subclasses override `prompt` (empty = not usable right now) and `interact`.
## Positions are ground-contact points; `reach` is measured from the camper's feet.

@export var reach := 22.0
## Stable world ID (kind@x,y), shared with WorldState and the network.
var id := ""
## True when the object adds its own sprites (MapBuilder then only adds the collider).
var draws_self := false


func _ready() -> void:
	add_to_group("interactable")


func prompt(_camper: Camper) -> String:
	return ""


func interact(_camper: Camper) -> void:
	pass


## Lights that the LightOverlay should draw for this object: [{pos, radius, color, strength}].
func lights() -> Array:
	return []
