class_name Camper
extends CharacterBody2D
## A camper: top-down 8-way walking with 4-direction pixel sprites, soft footsteps by ground, using
## nearby interactables and sitting on logs. `local` campers read the input; a remote camper (co-op,
## M2) is moved by network snapshots instead.

signal toast(text: String)
signal notice(text: String)
signal sleep_requested
## Asks the HUD to open a panel: "satchel", "craft" (at a workbench), "chest", "campfire".
signal panel_requested(panel: String, target: Node)

@export var speed := 70.0          # pixels per second
@export var acceleration := 800.0

var pid := "p1"
var variant := 0
var local := true
var controls_enabled := true
var ui_blocked := false          # a HUD panel is open (set by the HUD every frame)
var quiet := false               # walking softly (Shift): animals let you come closer
var map: MapBuilder
var facing := Vector2.DOWN
var sitting := false
var sprite: AnimatedSprite2D
var focus: Interactable          # what the interact key would use now (for the HUD prompt)
var fishing: Fishing
var placer: Placer               # set by the level (building mode)
var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group("camper")
	_shape = CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.5
	_shape.shape = c
	_shape.position = Vector2(0, -3)
	add_child(_shape)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = PixelArt.camper_frames(variant)
	sprite.animation = "down"
	sprite.offset = Vector2(0, -11)
	add_child(sprite)
	sprite.frame_changed.connect(_on_frame_changed)
	fishing = Fishing.new()
	fishing.camper = self
	add_child(fishing)
	WorldState.ensure_player(pid)


func _on_frame_changed() -> void:
	if not sprite.is_playing() or not sprite.frame in [1, 3] or sitting:
		return
	if local:
		AudioService.play_step(map.surface_at(global_position) if map != null else "grass")


func input_vector() -> Vector2:
	if not local or not controls_enabled or ui_blocked:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _physics_process(delta: float) -> void:
	var iv := input_vector()
	if sitting:
		if iv.length() > 0.3:
			stand_up()
		else:
			return
	if fishing.busy():
		if fishing.state == Fishing.S.WAIT and iv.length() > 0.5:
			fishing.reel_in()
		else:
			iv = Vector2.ZERO
	var want := speed * (1.15 if WorldState.has_buff(pid, "well_fed") else 1.0)
	if WorldState.energy(pid) < Items.TIRED_BELOW:
		want *= 0.8
	quiet = local and Input.is_action_pressed("sneak")
	if quiet:
		want *= 0.45
	velocity = velocity.move_toward(iv * want, acceleration * delta)
	move_and_slide()
	_animate()
	if local:
		focus = _find_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not local or not controls_enabled or ui_blocked:
		return
	if event.is_action_released("interact"):
		fishing.on_release()
	elif event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		use()
	elif event.is_action_pressed("cancel") and placer and placer.active():
		get_viewport().set_input_as_handled()
		placer.stop()


func _sky() -> SkyFx:
	return get_tree().get_first_node_in_group("sky_fx") as SkyFx


## A shooting star is falling and wishes are left tonight.
func can_wish() -> bool:
	var sky := _sky()
	return sky != null and sky.wish_open() and WorldState.wishes_left(pid, Events.night_day()) > 0


func make_wish() -> void:
	if not _sky().take_wish():
		return
	var r := WorldState.request({"do": "wish", "night": Events.night_day(), "pid": pid})
	if r["ok"]:
		AudioService.play("wish", -4.0)
		toast.emit("You make a wish...  +1 star shard" + ("" if r["left"] > 0 else "  (that's enough wishing for one night)"))
	elif r["reason"] == "full":
		toast.emit("You make a wish. (Your satchel is too full for the shard.)")


## What the interact key does right now, in priority order.
func use() -> void:
	if can_wish() and not fishing.busy():
		make_wish()
	elif sitting:
		stand_up()
	elif placer and placer.active():
		var r := placer.confirm()
		if not r["ok"]:
			toast.emit("It doesn't fit here")
	elif fishing.busy():
		fishing.on_press()
	elif focus:
		focus.interact(self)
	elif fishing.can_fish():
		if WorldState.can_afford(pid, "cast"):
			fishing.begin_charge()
		else:
			tired()


## The HUD prompt for the interact key ("" = none).
func prompt_text() -> String:
	if can_wish() and not fishing.busy():
		return "Make a wish!"
	if sitting:
		return "Stand up"
	if placer and placer.active():
		return "Place the %s   ·   Esc: put it away" % Items.item_name(placer.item).to_lower()
	match fishing.state:
		Fishing.S.CHARGE:
			return "Release to cast"
		Fishing.S.FLIGHT, Fishing.S.WAIT:
			return "Reel in"
		Fishing.S.BITE:
			return "Hook it!"
		Fishing.S.REEL:
			return ""
	if focus:
		return focus.prompt(self)
	if fishing.can_fish():
		return "Fish (hold to cast farther)"
	return ""


var _tired_t := 0.0


## Too tired for a job: a gentle nudge, not more often than every few seconds.
func tired() -> void:
	AudioService.play("fail_soft", -8.0)
	if Time.get_ticks_msec() / 1000.0 - _tired_t > 3.0:
		_tired_t = Time.get_ticks_msec() / 1000.0
		toast.emit("You're too tired. Eat something, or rest by the fire.")


func _find_focus() -> Interactable:
	if sitting or fishing.busy() or (placer and placer.active()):
		return null
	var best: Interactable = null
	var best_d := INF
	var ahead := global_position + facing * 6.0   # prefer things in front
	var near: Array = map.interactables_near(ahead, 40.0) if map else get_tree().get_nodes_in_group("interactable")
	near.append_array(get_tree().get_nodes_in_group("mobile"))
	for n in near:
		var it := n as Interactable
		if it == null or not it.visible:
			continue
		var d := ahead.distance_to(it.global_position)
		if d <= it.reach and d < best_d and it.prompt(self) != "":
			best = it
			best_d = d
	return best


func _animate() -> void:
	var moving := velocity.length() > 6.0
	if moving:
		facing = velocity.normalized()
	var anim := "down"
	if absf(facing.x) > absf(facing.y) * 1.1:
		anim = "side"
		sprite.flip_h = facing.x < 0.0
	elif facing.y < 0.0:
		anim = "up"
	if sprite.animation != anim:
		sprite.animation = anim
	if moving:
		sprite.speed_scale = clampf(velocity.length() / speed, 0.4, 1.2)
		if not sprite.is_playing():
			sprite.play()
	else:
		sprite.stop()
		sprite.frame = 0


## Sits at `pos` facing "up" (towards a fire to the north), "down" or "side".
func sit(pos: Vector2, dir: String) -> void:
	sitting = true
	velocity = Vector2.ZERO
	_shape.set_deferred("disabled", true)
	global_position = pos
	sprite.stop()
	sprite.flip_h = false
	sprite.animation = "sit_" + dir
	facing = {"up": Vector2.UP, "down": Vector2.DOWN, "side": Vector2.RIGHT}.get(dir, Vector2.DOWN)
	focus = null
	AudioService.play("sit", -6.0)


func stand_up() -> void:
	if not sitting:
		return
	sitting = false
	_shape.set_deferred("disabled", false)
	global_position += Vector2(0, 7) if facing == Vector2.UP else Vector2(0, -2)
	sprite.animation = "down" if facing != Vector2.UP else "up"
