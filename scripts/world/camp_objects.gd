class_name CampObject
extends Interactable
## Camp interactables that differ only in what they say and do:
##   "seat"     a log or bench to sit on (faces a nearby campfire)
##   "board"    the caretaker's notice board (opens the welcome note)
##   "bed"      the bedroll or a tent: sleep until morning (at night)
##   "lantern"  one of the five lanterns around the lake (relit when its journal goal is done)
##   "workbench" opens the satchel on its crafting page with workbench recipes available
##   "block"    the chopping block: split a log into firewood (needs the axe)
##   "lamp"     a camp lantern somebody placed: a warm light after dark
##   "chime"    a wind chime that rings softly now and then
##   "deco"     flower pots, derby cups: just nice to have around
##   "garden"   a garden bed: plant seeds, water once a day, harvest (draws its own soil and crop)
##   "pot"      the cooking pot: stews, soups and jam, next to a lit campfire

const NOTICE := """LANTERN LAKE CAMP

Welcome, traveller.

The old caretaker has gone south for the winter and left this camp to whoever loves it next.

Five lanterns once lit the shores of this lake. Light them again, one by one, and on Lantern Night the whole lake will glow. My notes on each are in your journal (J).

Gather branches, stones and fibre. Make a rod and see what the lake gives you. Cook it over the fire. Rest a while. The lake isn't going anywhere.

- A."""

var kind := ""
var lantern_name := ""     # for kind "lantern": hearth, water, pot, home, moon
var _sprite: Sprite2D
var _chime_t := 0.0
var _bed_dry: Sprite2D
var _bed_wet: Sprite2D
var _crop: Sprite2D


func _ready() -> void:
	super()
	reach = {"seat": 20.0, "board": 22.0, "bed": 22.0, "lantern": 22.0, "workbench": 24.0, "block": 22.0}.get(kind, 20.0)
	if kind in ["lantern", "bed", "workbench"]:
		add_to_group("map_marker")
	if kind == "lamp":
		add_to_group("light_source")
	set_process(kind == "chime")
	if kind == "chime":
		_chime_t = randf_range(3.0, 10.0)
	if kind == "garden":
		_bed_dry = PixelArt.ground_sprite("garden_bed.png", 2)
		_bed_wet = PixelArt.ground_sprite("garden_bed_wet.png", 2)
		_crop = Sprite2D.new()
		_crop.centered = false
		for n in [_bed_dry, _bed_wet, _crop]:
			add_child(n)
		WorldState.changed.connect(func(cid): if cid == id: _refresh_garden())
		Clock.phase_changed.connect(func(_p): _refresh_garden())
		_refresh_garden()
	if kind == "lantern":
		add_to_group("light_source")
		WorldState.register(id, "lantern", {"lit": false, "name": lantern_name})
		WorldState.changed.connect(func(cid): if cid == id: _refresh_lantern())
		_refresh_lantern.call_deferred()


func prompt(_camper: Camper) -> String:
	match kind:
		"seat":
			return "Sit down"
		"board":
			return "Read the notice board"
		"bed":
			return "Sleep until morning" if _night() else "Lie down for a moment"
		"lantern":
			if lit():
				return ""
			return "Light the %s" % lantern_title() if WorldState.lantern_ready(lantern_name) else "Look at the old lantern"
		"workbench":
			return "Use the workbench"
		"pot":
			return "Cook in the pot"
		"garden":
			return garden_prompt(_camper)
		"block":
			if not WorldState.has_tool(_camper.pid, "axe"):
				return "Chopping block (you need an axe)"
			return "Split firewood (1 log)" if WorldState.count(_camper.pid, "log") > 0 else "Split firewood (you need a log)"
	return ""


func interact(camper: Camper) -> void:
	match kind:
		"seat":
			var fire := _nearest_fire()
			var facing := "down"
			if fire and fire.global_position.distance_to(global_position) < 90.0:
				facing = "up" if fire.global_position.y < global_position.y else "down"
			camper.sit(global_position + (Vector2(0, -1) if facing == "up" else Vector2(0, 2)), facing)
		"board":
			AudioService.play("page", -6.0)
			var lines := Events.today_lines()
			var today := ("\n\nTODAY AT CAMP\n" + "\n".join(lines)) if not lines.is_empty() else ""
			camper.notice.emit(NOTICE + today)
		"bed":
			if _night():
				camper.sleep_requested.emit()
			else:
				camper.toast.emit("It's too early to sleep. Maybe after the stars come out.")
		"lantern":
			if WorldState.lantern_ready(lantern_name):
				var r := WorldState.request({"do": "light_lantern", "id": id, "pid": camper.pid})
				if r["ok"]:
					AudioService.play("lantern", -2.0)
					camper.toast.emit("The %s glows again  (%d/5)" % [lantern_title(), r["lit"]])
			else:
				AudioService.play("page", -8.0)
				camper.toast.emit("The %s, cold and dark. Your journal (J) says how to relight it." % lantern_title())
		"workbench":
			camper.panel_requested.emit("craft", self)
		"block":
			if not WorldState.has_tool(camper.pid, "axe"):
				camper.toast.emit("Make a stone axe first (Tab).")
			elif WorldState.count(camper.pid, "log") < 1:
				AudioService.play("fail_soft", -8.0)
				camper.toast.emit("Chop a tree for a log first.")
			elif not WorldState.can_afford(camper.pid, "split"):
				camper.tired()
			else:
				camper.panel_requested.emit("split", self)
		"pot":
			if fire_near() == null:
				AudioService.play("fail_soft", -8.0)
				camper.toast.emit("The pot needs a lit campfire right next to it.")
			else:
				camper.panel_requested.emit("pot", self)
		"garden":
			garden_use(camper)


func lit() -> bool:
	return WorldState.get_object(id).get("lit", false)


func lantern_title() -> String:
	return str(Items.LANTERNS.get(lantern_name, {}).get("name", "lantern"))


func _night() -> bool:
	return Clock.phase() == "night" or Clock.hour >= 20.0


func _refresh_lantern() -> void:
	if _sprite == null:
		for c in get_children():
			if c is Sprite2D:
				_sprite = c
	if _sprite:
		_sprite.texture = PixelArt.tex("lantern_post_lit.png" if lit() else "lantern_post.png")


## A lit campfire within a few steps (the cooking pot needs one).
func fire_near() -> Campfire:
	for n in get_tree().get_nodes_in_group("light_source"):
		if n is Campfire and n.state() != "out" and n.global_position.distance_to(global_position) < 64.0:
			return n
	return null


func garden_prompt(c: Camper) -> String:
	var o := WorldState.get_object(id)
	var crop: String = o.get("crop", "")
	if crop == "":
		return "Plant something"
	var name := Items.item_name(crop).to_lower() + ("es" if crop == "potato" or crop == "tomato" else "s")
	if int(o.get("stage", 0)) >= 3:
		return "Harvest the %s" % name
	if int(o.get("watered_day", -1)) == Clock.day:
		return "The %s are growing (watered today)" % name
	if not WorldState.has_tool(c.pid, "watering_can"):
		return "The %s need water (make a watering can)" % name
	return "Water the %s" % name


func garden_use(c: Camper) -> void:
	var o := WorldState.get_object(id)
	if o.get("crop", "") == "":
		c.panel_requested.emit("garden", self)
		return
	if int(o.get("stage", 0)) >= 3:
		var r := WorldState.request({"do": "harvest_crop", "id": id, "pid": c.pid})
		if r["ok"]:
			AudioService.play("berry_pick", -4.0)
			c.toast.emit("+%d %s  (and seeds for next time)" % [r["n"], Items.item_name(r["item"]).to_lower()])
		elif r["reason"] == "full":
			c.toast.emit("Your satchel is full")
		return
	var w := WorldState.request({"do": "water", "id": id, "pid": c.pid})
	if w["ok"]:
		AudioService.play("splash", -12.0, 1.4)
		c.toast.emit("Watered. It will grow overnight.")
	elif w["reason"] == "tired":
		c.tired()
	elif w["reason"] == "need_can":
		c.toast.emit("Make a watering can at the workbench.")


func _refresh_garden() -> void:
	var o := WorldState.get_object(id)
	var wet := int(o.get("watered_day", -1)) == Clock.day
	_bed_dry.visible = not wet
	_bed_wet.visible = wet
	var crop: String = o.get("crop", "")
	var stage := int(o.get("stage", 0))
	_crop.visible = crop != "" and stage > 0
	if _crop.visible:
		_crop.texture = PixelArt.tex("crop_%s_%d.png" % [crop, stage])
		_crop.offset = Vector2(-8, -20)


func _process(delta: float) -> void:
	if kind == "chime":
		_chime_t -= delta
		if _chime_t <= 0.0:
			_chime_t = randf_range(7.0, 18.0)
			AudioService.play_at("chime_%d" % randi_range(1, 3), global_position, -8.0, 320.0)


func lights() -> Array:
	if kind == "lamp" and Clock.darkness() > 0.05:
		var t2 := Time.get_ticks_msec() / 1000.0
		return [{"pos": global_position + Vector2(2, -18), "radius": 58.0 * (1.0 + 0.02 * sin(t2 * 4.0)),
			"color": Color(1.0, 0.72, 0.42), "strength": 0.9}]
	if kind == "lantern" and lit():
		var t := Time.get_ticks_msec() / 1000.0
		return [{"pos": global_position + Vector2(5, -26), "radius": 70.0 * (1.0 + 0.02 * sin(t * 3.0)),
			"color": Color(1.0, 0.72, 0.42), "strength": 0.95}]
	return []


func _nearest_fire() -> Campfire:
	var best: Campfire = null
	for n in get_tree().get_nodes_in_group("light_source"):
		if n is Campfire and (best == null or n.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = n
	return best
