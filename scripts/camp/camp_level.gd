class_name CampLevel
extends Node2D
## The lakeside camp: builds the map, the camper(s), camera, time-of-day light, the glow layer
## (sparks, fireflies), HUD and title, and runs the living soundscape: day/night beds, the lake
## getting louder near the shore, music that follows the hour (and the campfire when you sit by it),
## owls and loons at night, frogs near the water, fish jumping.

var map: MapBuilder
var camper: Camper
var guest: Camper
var cam: CampCamera
var overlay: LightOverlay
var glow: CanvasLayer
var fireflies: Fireflies
var hud: Hud
var title: TitleScreen
var campfire: Campfire
var map_data: CampMapData
var placer: Placer
var sky: SkyFx
var merchant: Merchant
var animals: Array[Animal] = []
var loaded := false
var _rng := RandomNumberGenerator.new()
var _fog_t := 0.0
var _rest_hours := 0.0
var _warned_tired := false
var _lake_t := 0.0
var _owl_t := 20.0
var _loon_t := 35.0
var _frog_t := 8.0
var _fish_t := 12.0


func _ready() -> void:
	_rng.seed = 11
	WorldState.reset()
	Clock.reset(float(GameState.arg("time", Clock.START_HOUR)))
	loaded = SaveService.load_into_world() if not GameState.arg("fresh") else false
	map = MapBuilder.new()
	map.name = "Map"
	add_child(map)
	WorldState.static_blocked = map.cell_blocked
	for it in map.interactables:
		if it is Campfire:
			campfire = it
	for id in WorldState.objects.keys():
		if WorldState.objects[id]["type"] == "placed":
			map.spawn_placed(id)
	WorldState.placed.connect(func(id): map.spawn_placed(id))

	camper = _make_camper(GameState.local_pid, 0, true)
	camper.global_position = _spawn_point()
	var saved_pos = SaveService.local_data.get("pos")
	if loaded and saved_pos is Array and saved_pos.size() == 2 and not GameState.arg("pos"):
		camper.global_position = Vector2(float(saved_pos[0]), float(saved_pos[1]))
	if not GameState.arg("noanimals"):
		animals = AnimalDirector.populate(map)
	placer = Placer.new()
	placer.camper = camper
	placer.map = map
	map.ysort.add_child(placer)
	camper.placer = placer
	map_data = CampMapData.new()
	map_data.build(map)
	if loaded:
		map_data.set_fog_string(str(SaveService.local_data.get("fog", "")))
	map_data.reveal(camper.global_position)
	if GameState.arg("guest"):
		guest = _make_camper("p2", 1, false)
		guest.global_position = camper.global_position + Vector2(-20, 4)

	cam = CampCamera.new()
	cam.target = camper
	cam.set_limits(map.size_px())
	add_child(cam)
	overlay = LightOverlay.new()
	overlay.camera = cam
	add_child(overlay)
	glow = CanvasLayer.new()
	glow.name = "Glow"
	glow.layer = 3
	glow.follow_viewport_enabled = true
	add_child(glow)
	fireflies = Fireflies.new()
	fireflies.setup(map)
	glow.add_child(fireflies)
	sky = SkyFx.new()
	sky.camera = cam
	add_child(sky)
	Events.running = false
	Events.reset()
	Events.started.connect(_on_event_started)
	Events.ended.connect(_on_event_ended)
	Clock.advanced.connect(_on_hours)
	if campfire:
		campfire.attach_sparks(glow)
		if GameState.arg("lit"):
			WorldState._add(camper.pid, "branch", WorldState.FIRE_LIGHT_COST)
			WorldState.request({"do": "light_fire", "id": campfire.id, "pid": camper.pid})

	hud = Hud.new()
	add_child(hud)
	hud.bind(camper, map_data)
	hud.place_requested.connect(func(item): placer.start(item))
	camper.sleep_requested.connect(_on_sleep)
	SaveService.collect_local = func() -> Dictionary:
		return {"pos": [camper.global_position.x, camper.global_position.y], "fog": map_data.fog_string()}
	AudioService.set_music("dusk")
	if GameState.arg("skip-title"):
		_start()
	else:
		camper.controls_enabled = false
		hud.visible = false
		title = TitleScreen.new()
		title.has_save = loaded
		add_child(title)
		title.play_solo.connect(_start)
		title.new_camp.connect(_new_camp)


func _make_camper(pid: String, variant: int, local: bool) -> Camper:
	var c := Camper.new()
	c.pid = pid
	c.variant = variant
	c.local = local
	c.map = map
	c.name = "Camper_" + pid
	map.ysort.add_child(c)
	return c


func _spawn_point() -> Vector2:
	var p = GameState.arg("pos")
	if p is String and "," in p:
		var parts: PackedStringArray = p.split(",")
		return Vector2(float(parts[0]) * 16 + 8, float(parts[1]) * 16 + 14)
	return map.spawn_position


## Debug helpers for captures (see docs/development.md).
func _debug_setup() -> void:
	if GameState.arg("kit"):
		for t in Items.TOOLS.keys():
			WorldState.ensure_player(camper.pid)["tools"][t] = true
		for pair in [["branch", 9], ["log", 12], ["stone", 6], ["fiber", 10], ["fish_bass", 2], ["fish_perch", 1],
				["berries", 3], ["mushroom", 2], ["grilled_fish", 1], ["workbench", 1], ["tent", 1], ["chest", 1]]:
			WorldState._add(camper.pid, pair[0], pair[1])
		WorldState.request({"do": "catch", "item": "fish_bass", "size": 41, "pid": camper.pid})
		WorldState.request({"do": "catch", "item": "fish_bluegill", "size": 18, "pid": camper.pid})
	var day = GameState.arg("day")
	if day is String:
		Clock.day = int(day)
	if GameState.arg("seed"):
		WorldState.meta["seed"] = int(GameState.arg("seed"))
	for g in ["roast", "split", "story", "merchant"]:
		if GameState.arg("game") == g:
			await get_tree().create_timer(0.3).timeout
			match g:
				"roast":
					hud.roast.start()
					hud.roast.done = 0.62
					hud.roast.dist = 0.35
				"split":
					hud.split.start()
				"story":
					hud.story.begin(camper, Events.night_day())
					hud.story.choose(hud.story.options[0])
					hud.story.choose(hud.story.options[1])
				"merchant":
					hud.open_panel("merchant")
	if GameState.arg("garden"):   # three beds at different stages and a pot by the fire
		var fire := Vector2i(campfire.position / 16.0)
		var placed := 0
		for dx in [-6, -5, -4, 3]:
			var cell := fire + Vector2i(dx, 3 if dx < 0 else 0)
			var item := "garden_bed" if dx < 0 else "cooking_pot"
			WorldState._add(camper.pid, item, 1)
			var r := WorldState.request({"do": "place", "item": item, "cells": [[cell.x, cell.y]], "anchor": [cell.x, cell.y], "pid": camper.pid})
			if r["ok"] and item == "garden_bed":
				var o := WorldState.get_object(r["id"])
				o["crop"] = ["potato", "carrot", "tomato"][placed]
				o["stage"] = placed + 1
				o["watered_day"] = Clock.day if placed == 1 else -1
				placed += 1
				WorldState.changed.emit(r["id"])
	if GameState.arg("lantern"):
		for f in ["fire_lit", "crafted_rod", "caught_fish", "tent_placed"]:
			WorldState._set_flag(f)
		for it in map.interactables:
			if it is CampObject and it.lantern_name == "hearth":
				WorldState.request({"do": "light_lantern", "id": it.id, "pid": camper.pid})
	var face = GameState.arg("face")
	if face is String:
		camper.facing = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}.get(face, Vector2.DOWN)
		camper._animate()
	var panel = GameState.arg("panel")
	var cast = GameState.arg("cast")
	if panel is String or cast or GameState.arg("place") or GameState.arg("reel") or GameState.arg("card"):
		await get_tree().create_timer(0.3).timeout
	if panel is String:
		hud.open_panel(panel, campfire if panel == "campfire" else null)
		if panel == "journal" and GameState.arg("page"):
			hud.journal._show(str(GameState.arg("page")))
	if cast:
		camper.fishing.begin_charge()
		camper.fishing.power = 0.8
		camper.fishing.on_release()
	if GameState.arg("reel"):
		hud.reel.start(0.4)
	if GameState.arg("card"):
		var r := WorldState.request({"do": "catch", "item": "fish_pike", "size": 78, "pid": camper.pid})
		hud.catch_card.show_catch(camper, "fish_pike", 78, r)
	if GameState.arg("place") is String:
		placer.start(str(GameState.arg("place")))


func _start() -> void:
	_debug_setup()
	# cups for derbies that ended while nobody was looking
	for key in WorldState.journal["derby"].keys():
		if int(key) < Clock.day or (int(key) == Clock.day and Clock.hour >= Items.DERBY_END):
			WorldState.request({"do": "derby_award", "day": int(key), "pid": camper.pid})
	Events.reset()
	Events.running = true
	camper.controls_enabled = true
	hud.visible = true
	SaveService.playing = true
	if loaded:
		hud.show_toast("Welcome back. Day %d at the lake." % Clock.day)
	else:
		hud.show_toast("Gather branches and light the campfire.  Press H for the field guide.")


## Starts over: forget the save and rebuild the camp straight into play.
func _new_camp() -> void:
	SaveService.playing = false
	SaveService.erase()
	GameState.args["skip-title"] = true
	get_tree().reload_current_scene()


## Resting: sitting by a lit fire brings energy back, so does the Cosy buff (every half hour).
func _on_hours(h: float) -> void:
	if not camper.controls_enabled or h > 2.0:
		return
	_rest_hours += h
	if _rest_hours < 0.5:
		return
	_rest_hours = 0.0
	var gain := 0.0
	if camper.sitting and campfire and campfire.state() != "out" and campfire.global_position.distance_to(camper.global_position) < 100.0:
		gain += 6.0
	if WorldState.has_buff(camper.pid, "cosy"):
		gain += 3.0
	if gain > 0.0:
		WorldState.request({"do": "rest", "n": gain, "pid": camper.pid})
	var e := WorldState.energy(camper.pid)
	if e < Items.TIRED_BELOW and not _warned_tired:
		_warned_tired = true
		hud.show_toast("You're getting tired. Eat something, or sit by the fire for a while.")
	elif e > 40.0:
		_warned_tired = false


func _on_event_started(n: String) -> void:
	match n:
		"meteors":
			hud.show_toast("Shooting stars tonight! Press E when one falls to make a wish.")
		"aurora":
			AudioService.play("aurora", -8.0)
			hud.show_toast("Look up... the northern lights.")
		"fog":
			hud.show_toast("Mist rolls over the lake. Strange fish stir in it.")
		"merchant":
			_spawn_merchant()
			hud.show_toast("A traveller's canoe pulls up by the dock.")
		"derby":
			AudioService.play("derby_horn", -4.0)
			hud.show_toast("The Lake Derby begins! Biggest fish before %d:00 wins a cup." % int(Items.DERBY_END))
	if n != "derby":
		WorldState.request({"do": "moment", "name": n, "pid": camper.pid})


func _on_event_ended(n: String) -> void:
	match n:
		"merchant":
			if merchant:
				merchant.queue_free()
				map.interactables.erase(merchant)
				merchant = null
			hud.show_toast("The traveller paddles off across the lake.")
		"derby":
			var r := WorldState.request({"do": "derby_award", "day": Clock.day, "pid": camper.pid})
			AudioService.play("derby_horn", -4.0)
			if r["ok"] and r["cup"] != "":
				hud.show_toast("Derby over! The %d cm %s wins a %s." % [r["best"], Items.item_name(r["fish"]).to_lower(), Items.item_name(r["cup"]).to_lower()])
			else:
				hud.show_toast("Derby over. Nothing over 30 cm today. Next time!")


func _spawn_merchant() -> void:
	if merchant:
		return
	var spot := map.merchant_spot()
	if spot == Vector2.INF:
		push_warning("CampLevel: no shore spot for the merchant")
		return
	merchant = Merchant.new()
	merchant.position = spot
	map.ysort.add_child(merchant)
	map.interactables.append(merchant)
	AudioService.play_at("merchant_bell", spot, -4.0, 700.0)


func _exit_tree() -> void:
	SaveService.playing = false
	SaveService.collect_local = Callable()


func _on_sleep() -> void:
	camper.controls_enabled = false
	hud.fade_through(func():
		WorldState.request({"do": "sleep", "pid": camper.pid})
		camper.stand_up()
		SaveService.save()
		hud.show_toast("Good morning! Day %d" % Clock.day), 1.0)
	get_tree().create_timer(4.6).timeout.connect(func(): camper.controls_enabled = true)


var _bench_t := 0.0
var _bench_frames := 0


## Debug: --bench prints frames per second (after a 2 s warm-up) and the node count, then quits.
func _bench(delta: float) -> void:
	_bench_t += delta
	if _bench_t < 2.0:
		return
	_bench_frames += 1
	if _bench_t >= 8.0:
		print("BENCH fps=%.1f nodes=%d" % [_bench_frames / (_bench_t - 2.0), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		get_tree().quit()


func _process(delta: float) -> void:
	if GameState.arg("bench"):
		_bench(delta)
	var dark := Clock.darkness()
	AudioService.set_night_mix(dark)
	_lake_t -= delta
	if _lake_t <= 0.0:
		_lake_t = 0.25
		var d := map.water_distance(camper.global_position, 10)
		AudioService.set_lake_closeness(0.0 if d == INF else clampf(1.0 - (d - 16.0) / 150.0, 0.0, 1.0))
	AudioService.set_music(_music_now())
	_wildlife(delta, dark)
	_fog_t -= delta
	if _fog_t <= 0.0:
		_fog_t = 0.3
		map_data.reveal(camper.global_position)


func _music_now() -> String:
	if camper.sitting and campfire and campfire.state() != "out" \
			and campfire.global_position.distance_to(camper.global_position) < 100.0:
		return "campfire"
	return Clock.phase()


## Occasional positional calls: they make the place feel alive without ever being busy.
func _wildlife(delta: float, dark: float) -> void:
	if not AudioService.enabled:
		return
	var here := camper.global_position
	_fish_t -= delta
	if _fish_t <= 0.0:
		_fish_t = _rng.randf_range(16.0, 38.0)
		var w := map.random_water_near(here, 12, _rng)
		if w != Vector2.INF:
			AudioService.play_at("fish_jump", w, CampLevelAudio.FISH_DB)
	if dark < 0.5:
		return
	_owl_t -= delta
	if _owl_t <= 0.0:
		_owl_t = _rng.randf_range(28.0, 60.0)
		var dir := Vector2.from_angle(_rng.randf() * TAU)
		AudioService.play_at("owl", here + dir * _rng.randf_range(150.0, 260.0), CampLevelAudio.OWL_DB, 700.0)
	_loon_t -= delta
	if _loon_t <= 0.0:
		_loon_t = _rng.randf_range(55.0, 110.0)
		var w2 := map.random_water_near(here, 22, _rng)
		if w2 != Vector2.INF:
			AudioService.play_at("loon", w2, CampLevelAudio.LOON_DB, 900.0)
	_frog_t -= delta
	if _frog_t <= 0.0:
		_frog_t = _rng.randf_range(5.0, 13.0)
		var w3 := map.random_water_near(here, 6, _rng)
		if w3 != Vector2.INF:
			AudioService.play_at("frog", w3, CampLevelAudio.FROG_DB, 260.0)


class CampLevelAudio:
	const FISH_DB := -10.0
	const OWL_DB := -8.0
	const LOON_DB := -9.0
	const FROG_DB := -12.0
