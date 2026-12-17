class_name Campfire
extends Interactable
## The camp's heart: light it with three branches, feed it one branch at a time. It burns fuel as
## in-game time passes (WorldState), dies down to embers and goes out. Flames, crackle (positional),
## sparks and a flickering warm light follow its state.

const LIGHT_COLOR := Color(1.0, 0.62, 0.34)
const EMBER_COLOR := Color(0.95, 0.5, 0.28)

var _flames: AnimatedSprite2D
var _crackle: AudioStreamPlayer2D
var _sparks: Sparks
var _state := ""
var _t := 0.0


func _ready() -> void:
	super()
	reach = 26.0
	add_to_group("light_source")
	add_to_group("map_marker")
	WorldState.register(id, "campfire", {"lit": false, "fuel": 0.0})
	_flames = AnimatedSprite2D.new()
	_flames.centered = false
	_flames.offset = Vector2(-8, -26)
	add_child(_flames)
	_crackle = AudioStreamPlayer2D.new()
	_crackle.bus = "Ambience"
	_crackle.stream = AudioService.loop_stream("res://assets/audio/ambience/amb_fire.wav")
	_crackle.max_distance = 300.0
	_crackle.attenuation = 1.6
	_crackle.position = Vector2(0, -6)
	add_child(_crackle)
	WorldState.changed.connect(_on_changed)
	_refresh.call_deferred()


## Sparks rise above the night darkness, so they live on the level's glow layer.
func attach_sparks(glow_layer: Node) -> void:
	_sparks = Sparks.new()
	_sparks.position = global_position + Vector2(0, -10)
	glow_layer.add_child(_sparks)
	_refresh()


func state() -> String:
	return WorldState.fire_state(id)


func prompt(camper: Camper) -> String:
	var n := WorldState.count(camper.pid, "branch")
	match state():
		"out":
			if n >= WorldState.FIRE_LIGHT_COST:
				return "Light the fire"
			return "Light the fire (%d/%d branches)" % [n, WorldState.FIRE_LIGHT_COST]
		_:
			return "Tend the fire"


func interact(camper: Camper) -> void:
	if state() == "out":
		var r := WorldState.request({"do": "light_fire", "id": id, "pid": camper.pid})
		if r["ok"]:
			AudioService.play("ignite", -3.0)
			camper.toast.emit("The fire crackles to life")
		else:
			AudioService.play("fail_soft", -6.0)
			camper.toast.emit("You need %d branches. Look under the trees." % WorldState.FIRE_LIGHT_COST)
	else:
		camper.panel_requested.emit("campfire", self)


## From the campfire panel: one more branch (or a piece of firewood) on the fire.
func add_branch(camper: Camper, item: String = "branch") -> Dictionary:
	var r := WorldState.request({"do": "add_fuel", "id": id, "item": item, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("add_wood", -4.0)
	return r


func fuel_hours() -> float:
	return float(WorldState.get_object(id).get("fuel", 0.0)) if state() != "out" else 0.0


func _on_changed(changed_id: String) -> void:
	if changed_id == id:
		_refresh()


func _refresh() -> void:
	var s := state()
	_state = s
	_flames.visible = s != "out"
	if s != "out":
		_flames.sprite_frames = PixelArt.strip_frames("flames.png" if s == "burning" else "flames_small.png", 4, 8.0 if s == "burning" else 5.0)
		_flames.play()
	if _sparks:
		_sparks.rate = 7.0 if s == "burning" else (1.5 if s == "embers" else 0.0)
	var want_db := -3.0 if s == "burning" else -12.0
	if s == "out":
		_crackle.stop()
	else:
		_crackle.volume_db = want_db
		if not _crackle.playing and AudioService.enabled and _crackle.stream:
			_crackle.play()


func _process(delta: float) -> void:
	_t += delta
	# audio may be enabled after the fire was lit (title screen): start the crackle then
	if _state != "out" and not _crackle.playing and AudioService.enabled and _crackle.stream:
		_crackle.play()


func lights() -> Array:
	match _state:
		"burning":
			var flick := 1.0 + 0.035 * sin(_t * 9.0) + 0.025 * sin(_t * 23.0 + 1.3)
			return [{"pos": global_position + Vector2(0, -8), "radius": 92.0 * flick, "color": LIGHT_COLOR, "strength": 1.0}]
		"embers":
			var flick2 := 1.0 + 0.05 * sin(_t * 4.0)
			return [{"pos": global_position + Vector2(0, -6), "radius": 46.0 * flick2, "color": EMBER_COLOR, "strength": 0.85}]
	return []
