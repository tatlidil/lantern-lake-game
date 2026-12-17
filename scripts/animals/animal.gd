class_name Animal
extends Interactable
## A wild animal: wanders around its home, rests or grazes, and bolts when a camper comes close
## too fast (quiet steps with Shift let you get near). Ducks paddle on the water, squirrels dart up
## a tree, songbirds fly off. Animals only show up at their time of day.
##
## Friends (`friend` = fox, raccoon, squirrel or cat; one of each): offer food they like once a day
## and their trust grows (hearts, shared in WorldState). From 2 hearts they stop running away and
## bring a small gift each day; at 5 hearts the cat moves in and follows you around camp.
## Nobody ever hurts an animal here.

enum S { REST, WALK, FLEE, HIDDEN, FOLLOW }

var species := "deer"
var friend := ""                  # "" for wild animals
var home := Vector2.ZERO
var map: MapBuilder
var state := S.REST
var rng := RandomNumberGenerator.new()
var _data: Dictionary
var _sprite: AnimatedSprite2D
var _target := Vector2.ZERO
var _timer := 0.0
var _hearts_t := 0.0
var _far_t := 0.0
var _active := true


func _ready() -> void:
	super()
	add_to_group("mobile")
	add_to_group("animal")
	reach = 28.0
	_data = AnimalData.SPECIES[species]
	_sprite = AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var sheet := PixelArt.tex(_data["sheet"])
	var n: int = _data["frames"]
	var fw := sheet.get_width() / n
	var anims := {"walk": [0, 1, 2, 3], "rest": [4], "idle": [0]}
	if species == "owl":
		anims = {"walk": [0], "rest": [0, 0, 0, 0, 0, 1], "idle": [0]}
	elif species == "bird":
		anims = {"walk": [0, 1], "rest": [0, 0, 1, 0], "idle": [0], "fly": [2, 3]}
	elif species == "duck":
		anims = {"walk": [0, 1, 2, 3], "rest": [0, 4, 4, 0], "idle": [0]}
	for a in anims.keys():
		sf.add_animation(a)
		sf.set_animation_speed(a, 8.0 if a != "rest" else 2.0)
		for i in anims[a]:
			sf.add_frame(a, PixelArt.region(sheet, Rect2(i * fw, 0, fw, sheet.get_height())))
	_sprite.sprite_frames = sf
	_sprite.offset = Vector2(0, float(_data["offset"]))
	add_child(_sprite)
	rng.seed = hash(id)
	_sprite.play("rest")
	_timer = rng.randf_range(0.5, 3.0)
	if friend != "":
		WorldState.friend(friend)


func is_friend_close() -> bool:
	return friend != "" and int(WorldState.friend(friend).get("hearts", 0)) >= 2


func adopted() -> bool:
	return friend == "cat" and WorldState.friend("cat").get("adopted", false)


## Is it out at this time of day?
func active_now() -> bool:
	if friend == "cat" and Clock.day < 2 and not adopted():
		return false
	return Clock.phase() in _data["active"]


func _camper() -> Camper:
	var list := get_tree().get_nodes_in_group("camper")
	if list.size() == 1:
		return list[0]
	var best: Camper = null
	for c in list:
		if best == null or c.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
			best = c
	return best


func _process(delta: float) -> void:
	var want := active_now()
	if want != _active:
		_active = want
		visible = want
		if want:
			position = home
			state = S.REST
	if not _active:
		return
	var cam := get_viewport().get_camera_2d()
	if cam and cam.global_position.distance_to(global_position) > 520.0:
		_far_t += delta
		if _far_t < 0.25:
			return
		delta = _far_t
		_far_t = 0.0
	_think(delta)
	if _hearts_t > 0.0:
		_hearts_t -= delta
		queue_redraw()


func _think(delta: float) -> void:
	var c := _camper()
	if c and state != S.FLEE and state != S.HIDDEN and _data["flee"] > 0.0 and not is_friend_close() and not adopted():
		var d := c.global_position.distance_to(global_position)
		var shy: float = _data["flee"] * (0.4 if c.quiet else 1.0)
		if friend != "" and int(WorldState.friend(friend).get("hearts", 0)) >= 1:
			shy *= 0.5
		if d < shy and c.velocity.length() > 4.0:
			_flee_from(c.global_position)
	if adopted() and c and c.global_position.distance_to(home) < 400.0:
		_follow(c, delta)
		return
	match state:
		S.REST:
			_timer -= delta
			if _timer <= 0.0:
				_pick_target()
		S.WALK, S.FLEE, S.FOLLOW:
			var spd: float = _data["run"] if state == S.FLEE else _data["speed"]
			var to := _target - position
			if to.length() < 2.0:
				if state == S.FLEE and _data.get("hide", false):
					state = S.HIDDEN
					visible = false
					_timer = rng.randf_range(8.0, 16.0)
					return
				if state == S.FLEE and _data.get("fly", false):
					position = home
				_rest()
				return
			var step := to.normalized() * minf(spd * delta, to.length())
			if _data.get("fly", false) and state == S.FLEE:
				position += step
			elif _can_stand(position + step):
				position += step
			else:
				_rest()
				return
			if absf(step.x) > 0.01:
				_sprite.flip_h = step.x < 0.0
		S.HIDDEN:
			_timer -= delta
			if _timer <= 0.0:
				position = home
				visible = true
				_rest()


func _rest() -> void:
	state = S.REST
	_timer = rng.randf_range(2.0, 6.0)
	_sprite.play("rest" if rng.randf() < 0.6 else "idle")


func _pick_target() -> void:
	if _data["roam"] <= 0:
		_timer = 5.0
		return
	for i in 8:
		var p := home + Vector2(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.7)) * float(_data["roam"]) * 16.0
		if _can_stand(p):
			_target = p
			state = S.WALK
			_sprite.play("walk")
			return
	_timer = 2.0


func _flee_from(from: Vector2) -> void:
	var away := (global_position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	if _data.get("fly", false):
		_target = position + away * 260.0 + Vector2(0, -120)
		state = S.FLEE
		_sprite.play("fly")
		return
	for k in [6.0, 4.0, 2.5]:
		var p: Vector2 = position + away.rotated(rng.randf_range(-0.5, 0.5)) * float(k) * 16.0
		if _can_stand(p):
			_target = p
			state = S.FLEE
			_sprite.play("walk")
			_sprite.speed_scale = 1.8
			if species == "duck":
				AudioService.play_at("splash", global_position, -18.0, 300.0)
			return


func _follow(c: Camper, delta: float) -> void:
	var to := c.global_position + Vector2(-14 if c.facing.x >= 0 else 14, 4) - position
	if to.length() > 18.0:
		var step := to.normalized() * minf(float(_data["speed"]) * 1.6 * delta, to.length())
		position += step
		_sprite.flip_h = step.x < 0.0
		if _sprite.animation != "walk":
			_sprite.play("walk")
	elif _sprite.animation != "rest":
		_sprite.play("rest")


func _can_stand(p: Vector2) -> bool:
	if map == null:
		return true
	var cell := Vector2i(floori(p.x / 16.0), floori(p.y / 16.0))
	if _data["terrain"] == "water":
		return map.ground_at(cell.x, cell.y) == "~"
	return map.is_land(cell)


# ---------------------------------------------------------------- friendship

func liked_food(c: Camper) -> String:
	if friend == "":
		return ""
	for k in WorldState.inventory(c.pid).keys():
		var likes: Array = Items.FRIENDS[friend]["likes"]
		if k in likes or (str(k).begins_with("fish_") and "fish" in likes):
			return k
	return ""


func prompt(c: Camper) -> String:
	if friend == "" or not visible or state == S.FLEE:
		return ""
	var f := WorldState.friend(friend)
	var name := friend_name()
	if friend == "cat" and int(f["hearts"]) >= Items.HEARTS_MAX and not f.get("adopted", false):
		return "Take the cat home"
	if int(f.get("fed_day", -1)) != Clock.day:
		var food := liked_food(c)
		if food != "":
			return "Offer %s to %s" % [Items.item_name(food).to_lower(), name]
	if int(f["hearts"]) >= 2 and int(f.get("gift_day", -1)) != Clock.day:
		return "Say hello to %s" % name
	if int(f["hearts"]) >= 1:
		return "Pet %s" % name
	return ""


func friend_name() -> String:
	if adopted():
		return AnimalData.FRIEND_NAMES["cat"]
	return Items.FRIENDS[friend]["name"]


func interact(c: Camper) -> void:
	var f := WorldState.friend(friend)
	if friend == "cat" and int(f["hearts"]) >= Items.HEARTS_MAX and not f.get("adopted", false):
		if WorldState.request({"do": "adopt", "animal": "cat", "pid": c.pid})["ok"]:
			AudioService.play("catch", -6.0)
			c.toast.emit("The cat moves in with you. You call her %s." % AnimalData.FRIEND_NAMES["cat"])
			_hearts_t = 2.0
		return
	if int(f.get("fed_day", -1)) != Clock.day:
		var food := liked_food(c)
		if food != "":
			var r := WorldState.request({"do": "feed", "animal": friend, "item": food, "pid": c.pid})
			if r["ok"]:
				AudioService.play("eat", -8.0, 1.3)
				_hearts_t = 1.6
				_sprite.play("rest")
				state = S.REST
				_timer = 4.0
				c.toast.emit("%s likes that.  %s" % [friend_name().capitalize(), hearts_text(r["hearts"])])
			return
	if int(f["hearts"]) >= 2 and int(f.get("gift_day", -1)) != Clock.day:
		var g := WorldState.request({"do": "gift", "animal": friend, "pid": c.pid})
		if g["ok"]:
			AudioService.play("wish", -10.0)
			_hearts_t = 1.2
			c.toast.emit("%s brought you something: %s" % [friend_name().capitalize(), Items.item_name(g["item"]).to_lower()])
		return
	if int(f["hearts"]) >= 1:
		AudioService.play("pop", -10.0, 1.4)
		_hearts_t = 1.2
		c.toast.emit("%s leans into your hand.  %s" % [friend_name().capitalize(), hearts_text(int(f["hearts"]))])


static func hearts_text(n: int) -> String:
	return "(%d/%d hearts)" % [n, Items.HEARTS_MAX]


func _draw() -> void:
	if _hearts_t <= 0.0:
		return
	var rise := (1.6 - _hearts_t) * 10.0
	var a := clampf(_hearts_t, 0.0, 1.0)
	for k in [-5, 4]:
		var p := Vector2(float(k), float(_data["offset"]) * 2.0 - 4.0 - rise - absf(float(k)) * 0.3)
		var col := Color(0.95, 0.35, 0.45, a)
		draw_rect(Rect2(p + Vector2(-2, 0), Vector2(2, 2)), col)
		draw_rect(Rect2(p + Vector2(1, 0), Vector2(2, 2)), col)
		draw_rect(Rect2(p + Vector2(-2, 1), Vector2(5, 2)), col)
		draw_rect(Rect2(p + Vector2(-1, 3), Vector2(3, 1)), col)
		draw_rect(Rect2(p + Vector2(0, 4), Vector2(1, 1)), col)
