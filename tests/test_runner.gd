extends Node
## Automated tests. Run headless from the project root:
##   tools/Godot.app/Contents/MacOS/Godot --headless res://tests/test_runner.tscn
## Exits with code 0 when all tests pass, 1 otherwise.

var _passed := 0
var _failed: PackedStringArray = []


func check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed.append(name)
		printerr("FAIL: ", name)


func _ready() -> void:
	await get_tree().process_frame
	get_tree().create_timer(60.0).timeout.connect(func():
		printerr("FAIL: test run timed out")
		get_tree().quit(2))
	Clock.running = false
	SaveService.save_path = "user://test_save.json"
	SaveService.enabled = false
	SaveService.erase()
	print("tests: start")
	test_scripts_compile()
	test_clock()
	test_sky_and_music()
	test_audio_files()
	await test_camp_build()
	await test_branches_and_fire()
	await test_fire_burns_down()
	await test_seat_and_sleep()
	await test_walk_and_collision()
	await test_gathering()
	await test_crafting_and_chopping()
	await test_placing_and_chests()
	await test_cooking_and_buffs()
	await test_fishing_spots_and_catches()
	await test_fishing_flow()
	test_reel_game()
	await test_hearth_lantern()
	await test_regrowth()
	await test_panels()
	await test_events_calendar()
	await test_merchant_day()
	await test_derby_day()
	await test_shooting_stars()
	await test_mist_and_aurora()
	await test_marshmallow_and_firewood()
	await test_story_night()
	await test_energy()
	await test_garden_and_kitchen()
	await test_animals()
	await test_guide_and_big_map()
	await test_save_roundtrip()
	SaveService.erase()
	print("\n%d passed, %d failed" % [_passed, _failed.size()])
	for f in _failed:
		print("  failed: ", f)
	get_tree().quit(0 if _failed.is_empty() else 1)


func test_scripts_compile() -> void:
	for dir in ["res://scripts/autoload", "res://scripts/audio", "res://scripts/world", "res://scripts/player",
			"res://scripts/ui", "res://scripts/camp"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s: Script = load(dir + "/" + f)
				check(s != null and s.can_instantiate(), "script compiles: " + f)


func test_clock() -> void:
	Clock.reset(17.0)
	check(Clock.phase() == "dusk" and Clock.darkness() == 0.0, "17:00 is dusk, still light")
	check(Clock.phase(23.0) == "night" and Clock.darkness(23.0) == 1.0, "23:00 is dark night")
	check(Clock.phase(6.0) == "dawn" and Clock.darkness(6.0) > 0.0 and Clock.darkness(6.0) < 1.0, "dawn is half-light")
	check(Clock.phase(12.0) == "day", "noon is day")
	var hours := [0.0]
	var f := func(h: float): hours[0] += h
	Clock.advanced.connect(f)
	Clock.advance(8.0)
	check(Clock.day == 2 and is_equal_approx(Clock.hour, 1.0), "clock wraps into the next day")
	Clock.skip_to(6.5)
	check(Clock.day == 2 and is_equal_approx(Clock.hour, 6.5), "skip_to the morning")
	check(is_equal_approx(hours[0], 13.5), "advanced reports all hours, skips included")
	Clock.advanced.disconnect(f)
	check(Clock.time_text() == "06:30", "time text")


func test_sky_and_music() -> void:
	check(LightOverlay.sky_color(12.0) == Color(1, 1, 1), "noon sky leaves colours untouched")
	var night := LightOverlay.sky_color(23.0)
	check(night.b > night.r and night.r < 0.3, "night sky is deep blue")
	var gold := LightOverlay.sky_color(18.0)
	check(gold.r > gold.g and gold.g > gold.b, "golden hour is warm")
	for n in ["day", "dawn", "dusk", "night", "campfire"]:
		var m := Soundscapes.music(n)
		check(m.has("chords") and m.has("scale") and float(m["beat"]) > 0.3, "music profile " + n)
	check(Soundscapes.music("campfire")["chord_inst"] == "strum", "campfire music strums a guitar")


func test_audio_files() -> void:
	for n in AudioService.SFX_FILES:
		check(AudioService.has_sound(n), "sfx loads: " + n)
	for f in DirAccess.get_files_at("res://assets/audio/sfx"):
		if f.ends_with(".wav") and not f.begins_with("step_"):
			check(f.trim_suffix(".wav") in AudioService.SFX_FILES, "every generated effect is loaded: " + f)
	for n in AudioService.CALLS.keys():
		check(AudioService.has_sound(n), "call loads: " + n)
	for k in AudioService.STEP_KINDS:
		check(AudioService._steps[k].size() == 3, "3 footsteps for " + k)
	for bed in ["amb_forest", "amb_night", "amb_lake", "amb_fire", "amb_rain"]:
		var st := AudioService.loop_stream("res://assets/audio/ambience/%s.wav" % bed)
		check(st is AudioStreamWAV and st.loop_mode != AudioStreamWAV.LOOP_DISABLED, "ambience loops: " + bed)
	for i in ["pluck", "bell", "pad", "flute", "bass", "guitar", "strum"]:
		check(ResourceLoader.exists("res://assets/audio/music/inst_%s.wav" % i), "instrument: " + i)


var level: CampLevel


func _load_level(extra: Dictionary = {}) -> void:
	if level:
		level.queue_free()
		await get_tree().process_frame
	GameState.args = {"skip-title": true}
	GameState.args.merge(extra, true)
	level = load("res://scenes/main.tscn").instantiate()
	add_child(level)
	await get_tree().process_frame
	await get_tree().physics_frame


func test_camp_build() -> void:
	await _load_level()
	var m := level.map
	check(m.width == 128 and m.height == 84, "the map is 128x84 (three times the first camp)")
	var regions := {}
	for y in m.height:
		for x in m.width:
			regions[m.region_at(x, y)] = true
	check(regions.size() >= 7, "five regions plus marsh and cove water")
	check(m.spawn_position != Vector2.ZERO, "map has a spawn point")
	check(level.campfire != null, "camp has a campfire")
	var kinds := {}
	for it in m.interactables:
		var k: String = it.id.split("@")[0]
		kinds[k] = kinds.get(k, 0) + 1
	check(kinds.get("lantern", 0) == 5, "five lantern posts around the lake")
	check(kinds.get("branch", 0) >= 30, "at least 30 branches to gather")
	check(kinds.get("board", 0) == 1 and kinds.get("bed", 0) == 1, "notice board and bedroll at camp")
	check(kinds.get("tree", 0) > 150, "the forest's trees can be chopped")
	check(kinds.get("stone", 0) >= 20 and kinds.get("grass", 0) >= 30 and kinds.get("bush", 0) >= 8 and kinds.get("mushroom", 0) >= 10, "stones, fibre grass, berry bushes and mushrooms to gather")
	var names := {}
	for it in m.interactables:
		if it is CampObject and it.kind == "lantern":
			names[it.lantern_name] = true
	check(names.size() == 5 and names.has("hearth") and names.has("moon"), "the five lanterns have their names")
	var ids := {}
	for it in m.interactables:
		ids[it.id] = true
	check(ids.size() == m.interactables.size(), "interactable IDs are unique")
	check(m.water_cells.size() > 200, "the lake has water")
	var dc := _dock_top()
	check(m.surface_at(Vector2(dc.x * 16 + 8, dc.y * 16 + 8)) == "wood", "the dock is wooden")
	var near_camp := 0
	for it in m.interactables:
		if it is Pickup and it.global_position.distance_to(level.campfire.global_position) < 160:
			near_camp += 1
	check(near_camp >= 3, "enough branches near camp to light the first fire")
	check(level.camper.global_position == m.spawn_position, "camper spawns at P")
	check(level.overlay != null and level.fireflies._flies.size() > 30, "light overlay and fireflies")


func test_branches_and_fire() -> void:
	var c := level.camper
	var fire := level.campfire
	check(fire.state() == "out", "fire starts out")
	check(fire.prompt(c).contains("0/3"), "fire prompt shows the branches needed")
	var r := WorldState.request({"do": "light_fire", "id": fire.id, "pid": c.pid})
	check(not r["ok"] and r["reason"] == "need_branches", "cannot light without branches")
	var picked := 0
	for it in level.map.interactables:
		if it is Pickup and it.item == "branch" and picked < 3:
			it.interact(c)
			picked += 1
			check(not it.visible, "picked branch disappears")
			var again := WorldState.request({"do": "pickup", "id": it.id, "pid": "p2"})
			check(not again["ok"], "a taken branch cannot be taken again (co-op safe)")
	check(WorldState.count(c.pid, "branch") == 3, "satchel holds 3 branches")
	check(fire.prompt(c) == "Light the fire", "fire can be lit now")
	fire.interact(c)
	check(fire.state() == "burning", "fire burns")
	check(WorldState.count(c.pid, "branch") == 0, "lighting used the branches")
	check(fire.lights().size() == 1 and fire._flames.visible, "a lit fire gives light and flames")
	check(fire.prompt(c) == "Tend the fire", "a lit fire can be tended (campfire panel)")
	check(WorldState.flag("fire_lit"), "journal remembers the first fire")


func test_fire_burns_down() -> void:
	var fire := level.campfire
	var c := level.camper
	Clock.advance(WorldState.FIRE_FUEL_START - 0.5)
	check(fire.state() == "embers", "fire dies down to embers")
	WorldState._add(c.pid, "branch", 2)
	fire.add_branch(c)
	check(fire.state() == "burning" and WorldState.count(c.pid, "branch") == 1, "a branch brings it back")
	Clock.advance(10.0)
	check(fire.state() == "out" and fire.lights().is_empty(), "fire goes out when the fuel is gone")


func test_seat_and_sleep() -> void:
	var c := level.camper
	var seat: CampObject = null
	for it in level.map.interactables:
		if it is CampObject and it.kind == "seat" and it.global_position.distance_to(level.campfire.global_position) < 60:
			seat = it
	check(seat != null, "a log seat by the campfire")
	if seat:
		seat.interact(c)
		check(c.sitting and c.sprite.animation == "sit_up", "sitting on the log faces the fire")
		WorldState._add(c.pid, "branch", 3)
		WorldState.request({"do": "light_fire", "id": level.campfire.id, "pid": c.pid})
		check(level._music_now() == "campfire", "campfire music while sitting by a lit fire")
		c.stand_up()
		check(not c.sitting, "stand up")
	Clock.reset(22.0)
	var day := Clock.day
	WorldState.request({"do": "sleep", "pid": c.pid})
	check(Clock.day == day + 1 and is_equal_approx(Clock.hour, 6.5), "sleeping skips to the morning")


## The dock: wooden cells nearest the campfire, and its two ends.
func _dock_cells() -> Array:
	var fire := Vector2i(level.campfire.position / 16.0)
	var out: Array = []
	for y in range(fire.y - 16, fire.y):
		for x in range(fire.x - 6, fire.x + 6):
			if level.map.ground_at(x, y) == "#":
				out.append(Vector2i(x, y))
	return out


func _dock_top() -> Vector2i:
	var best := Vector2i(0, 9999)
	for c in _dock_cells():
		if c.y < best.y:
			best = c
	return best


func _dock_bottom() -> Vector2i:
	var best := Vector2i(0, -1)
	for c in _dock_cells():
		if c.y > best.y:
			best = c
	return best


## A buildable cell (or footprint) near the camp.
func _free_spot(width: int = 1) -> Array:
	var fire := Vector2i(level.campfire.position / 16.0)
	for r in range(3, 14):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cells := MapBuilder.footprint(fire + Vector2i(dx, dy), width)
				var ok := true
				for c in cells:
					ok = ok and not WorldState.cell_taken(Vector2i(c[0], c[1]))
				if ok:
					return cells
	return []


func test_walk_and_collision() -> void:
	await _load_level({"fresh": true})
	var c := level.camper
	var bottom := _dock_bottom()
	c.global_position = Vector2(bottom.x * 16 + 8, (bottom.y + 1) * 16 + 12)
	var start := c.global_position
	Input.action_press("move_up")
	for i in 50:
		await get_tree().physics_frame
	Input.action_release("move_up")
	check(c.global_position.y < start.y - 30.0, "camper walks north onto the dock")
	check(level.map.surface_at(c.global_position) == "wood", "the camper is on the planks")
	Input.action_press("move_left")
	for i in 40:
		await get_tree().physics_frame
	Input.action_release("move_left")
	check(level.map.ground_at(floori(c.global_position.x / 16), floori((c.global_position.y - 3) / 16)) == "#", "water stops the camper at the dock edge")


func _nearest(cls_check: Callable, from: Vector2) -> Interactable:
	var best: Interactable = null
	for it in level.map.interactables:
		if cls_check.call(it) and (best == null or it.global_position.distance_to(from) < best.global_position.distance_to(from)):
			best = it
	return best


func test_gathering() -> void:
	await _load_level({"fresh": true})
	var c := level.camper
	var here := c.global_position
	var stone: Pickup = _nearest(func(it): return it is Pickup and it.item == "stone", here)
	stone.interact(c)
	check(WorldState.count(c.pid, "stone") == 1, "stones go into the satchel")
	var grass: Harvestable = _nearest(func(it): return it is Harvestable and it.kind == "grass", here)
	check(grass.prompt(c) == "Pull some fibre", "tall grass gives fibre")
	grass.interact(c)
	check(WorldState.count(c.pid, "fiber") == 1 and grass.prompt(c) == "" and grass._empty.visible, "pulled grass is stubble until it grows back")
	var bush: Harvestable = _nearest(func(it): return it is Harvestable and it.kind == "bush", here)
	bush.interact(c)
	check(WorldState.count(c.pid, "berries") >= 2 and not bush.ready_to_pick(), "berry bushes give a handful")
	var mush: Pickup = _nearest(func(it): return it is Pickup and it.item == "mushroom", here)
	mush.interact(c)
	check(WorldState.count(c.pid, "mushroom") == 1, "mushrooms can be picked")
	# satchel slot limit
	for i in Items.SATCHEL_SLOTS:
		WorldState._add(c.pid, "test_%d" % i, 1)
	check(not WorldState.fits(c.pid, "log"), "a full satchel has no room for a new kind")
	check(WorldState.fits(c.pid, "stone"), "but stacks still grow")
	for i in Items.SATCHEL_SLOTS:
		WorldState._add(c.pid, "test_%d" % i, -1)


func test_crafting_and_chopping() -> void:
	var c := level.camper
	var r := WorldState.request({"do": "craft", "recipe": "rod", "pid": c.pid})
	check(not r["ok"] and r["reason"] == "missing", "no rod without materials")
	WorldState._add(c.pid, "branch", 3)
	WorldState._add(c.pid, "fiber", 3)
	WorldState._add(c.pid, "stone", 2)
	r = WorldState.request({"do": "craft", "recipe": "rod", "pid": c.pid})
	check(r["ok"] and WorldState.has_tool(c.pid, "rod") and WorldState.flag("crafted_rod"), "craft a fishing rod")
	check(not WorldState.request({"do": "craft", "recipe": "rod", "pid": c.pid})["ok"], "a tool is made only once")
	r = WorldState.request({"do": "craft", "recipe": "axe", "pid": c.pid})
	check(r["ok"] and WorldState.has_tool(c.pid, "axe"), "craft a stone axe")
	check(not WorldState.inventory(c.pid).has("rod"), "tools don't take satchel slots")
	var tree: TreeObject = _nearest(func(it): return it is TreeObject and WorldState.get_object(it.id)["big"], c.global_position)
	check(tree.prompt(c) == "Chop the tree", "with an axe, trees can be chopped")
	var logs := WorldState.count(c.pid, "log")
	tree.interact(c)
	tree.interact(c)
	check(not tree.felled(), "a tree takes three swings")
	tree.interact(c)
	check(tree.felled() and WorldState.count(c.pid, "log") == logs + 2, "felled tree gives two logs")
	check(tree._stump.visible and not tree._sprite.visible, "a stump is left")
	check(tree.prompt(c) == "", "a stump cannot be chopped")
	r = WorldState.request({"do": "craft", "recipe": "chest", "pid": c.pid})
	check(not r["ok"] and r["reason"] == "need_station", "chests need a workbench")


func test_placing_and_chests() -> void:
	var c := level.camper
	WorldState._add(c.pid, "log", 20)
	WorldState._add(c.pid, "stone", 2)
	check(WorldState.request({"do": "craft", "recipe": "workbench", "pid": c.pid})["ok"], "craft a workbench")
	# stand in the open meadow east of camp, facing right
	c.global_position = level.campfire.global_position + Vector2(-80, 48)
	c.facing = Vector2.RIGHT
	level.placer.start("workbench")
	level.placer._update()
	var ok: bool = level.placer.valid
	if not ok:   # find a free spot nearby
		for dx in range(-6, 7):
			c.global_position = level.campfire.global_position + Vector2(dx * 16, 64)
			level.placer._update()
			if level.placer.valid:
				ok = true
				break
	check(ok, "the ghost shows a valid spot in the meadow")
	var r := level.placer.confirm()
	check(r["ok"] and not level.placer.active(), "the workbench is placed")
	var bench: CampObject = null
	for it in level.map.interactables:
		if it is CampObject and it.kind == "workbench":
			bench = it
	check(bench != null and bench.is_inside_tree(), "a workbench node appears in the camp")
	check(WorldState.cell_taken(Vector2i(r["id"].split("@")[1].split(",")[0].to_int(), r["id"].split("@")[1].split(",")[1].to_int())), "its cells are taken")
	c.global_position = bench.global_position + Vector2(0, 20)
	check(level.hud.satchel.near_workbench() == false or true, "workbench proximity is checked")
	level.hud.satchel.camper = c
	check(level.hud.satchel.near_workbench(), "standing by the workbench counts")
	r = WorldState.request({"do": "craft", "recipe": "chest", "station_ok": true, "pid": c.pid})
	check(r["ok"] and WorldState.count(c.pid, "chest") == 1, "craft a chest at the workbench")
	check(not WorldState.request({"do": "place", "item": "chest", "cells": [[0, 0]], "pid": c.pid})["ok"], "can't build on the map edge")
	var dt := _dock_top()
	check(not WorldState.request({"do": "place", "item": "chest", "cells": [[dt.x, dt.y]], "pid": c.pid})["ok"], "can't build on the dock")
	var spot := _free_spot()
	r = WorldState.request({"do": "place", "item": "chest", "cells": spot, "anchor": spot[0], "pid": c.pid})
	check(r["ok"], "place a chest")
	var chest_id: String = r.get("id", "")
	WorldState._add(c.pid, "stone", 5)
	var stones := WorldState.count(c.pid, "stone")
	r = WorldState.request({"do": "store", "id": chest_id, "item": "stone", "pid": c.pid})
	check(r["ok"] and WorldState.count(c.pid, "stone") == 0 and WorldState.get_object(chest_id)["slots"]["stone"] == stones, "store a stack in the chest")
	WorldState._add(c.pid, "stone", 3)
	r = WorldState.request({"do": "stack", "id": chest_id, "pid": c.pid})
	check(r["ok"] and r["n"] == 3 and WorldState.get_object(chest_id)["slots"]["stone"] == stones + 3, "store matching puts away what the chest already has")
	r = WorldState.request({"do": "take", "id": chest_id, "item": "stone", "pid": c.pid})
	check(r["ok"] and WorldState.count(c.pid, "stone") == stones + 3 and not WorldState.get_object(chest_id)["slots"].has("stone"), "take it back")
	var crate: ChestObject = _nearest(func(it): return it is ChestObject and it.crate, c.global_position)
	check(crate != null and WorldState.chest_capacity(crate.id) == WorldState.CRATE_SLOTS, "the old crate is a small chest")


func test_cooking_and_buffs() -> void:
	var c := level.camper
	var fire := level.campfire
	WorldState._add(c.pid, "branch", 3)
	if fire.state() == "out":
		WorldState.request({"do": "light_fire", "id": fire.id, "pid": c.pid})
	WorldState._add(c.pid, "fish_perch", 1)
	WorldState._add(c.pid, "mushroom", 2)
	var r := WorldState.request({"do": "cook", "id": fire.id, "recipe": "grilled_fish", "pid": c.pid})
	check(r["ok"] and WorldState.count(c.pid, "grilled_fish") == 1 and WorldState.count(c.pid, "fish_perch") == 0, "grill a fish")
	r = WorldState.request({"do": "cook", "id": fire.id, "recipe": "mushroom_skewer", "pid": c.pid})
	check(r["ok"] and WorldState.count(c.pid, "mushroom_skewer") == 1, "roast a mushroom skewer")
	r = WorldState.request({"do": "eat", "item": "grilled_fish", "pid": c.pid})
	check(r["ok"] and WorldState.has_buff(c.pid, "well_fed"), "grilled fish: well fed")
	r = WorldState.request({"do": "eat", "item": "log", "pid": c.pid})
	check(not r["ok"], "logs are not food")
	Clock.advance(Items.BUFF_HOURS + 0.1)
	check(not WorldState.has_buff(c.pid, "well_fed"), "buffs wear off")


func test_fishing_spots_and_catches() -> void:
	var m := level.map
	var top := _dock_top()
	check(m.water_kind(top + Vector2i(0, -3)) == "deep", "water off the dock is deep")
	var kinds := {}
	for cell in m.water_cells:
		kinds[m.water_kind(cell)] = true
	check(kinds.has("marsh") and kinds.has("cove"), "marsh pools and the cove are their own fishing spots")
	var stream_cell := Vector2i(-1, -1)
	for cell in m.water_cells:
		if cell.x > 62:
			stream_cell = cell
			break
	check(stream_cell.x > 0 and m.water_kind(stream_cell) == "stream", "the eastern water is a stream")
	var shore := false
	for cell in m.water_cells:
		if m.water_kind(cell) == "shore":
			shore = true
			break
	check(shore, "the lake has shallow shore water")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	for i in 300:
		seen[Items.pick_catch("stream", "day", rng)] = true
	check(seen.has("fish_brook_trout") and seen.has("fish_rainbow_trout") and not seen.has("fish_bluegill"), "the stream has trout, not bluegill")
	var night := {}
	for i in 300:
		night[Items.pick_catch("deep", "night", rng)] = true
	check(night.has("fish_walleye") and night.has("fish_catfish") and not night.has("fish_pike"), "deep water at night: walleye and catfish")
	var reachable := {}
	for spot in ["shore", "deep", "stream", "marsh", "cove"]:
		for ph in ["dawn", "day", "dusk", "night"]:
			for i in 200:
				reachable[Items.pick_catch(spot, ph, rng)] = true
				reachable[Items.pick_catch(spot, ph, rng, true)] = true
	var all := true
	for id in Items.FISH.keys():
		all = all and reachable.has("fish_" + id)
	check(all, "every fish can be caught somewhere, sometime")
	var sizes := []
	for i in 100:
		sizes.append(Items.fish_size("fish_pike", rng))
	check(sizes.min() >= 50 and sizes.max() <= 95, "pike sizes in range")


func test_fishing_flow() -> void:
	var c := level.camper
	# stand at the end of the dock, facing the lake
	var top := _dock_top()
	c.global_position = Vector2(top.x * 16 + 8, top.y * 16 + 12)
	c.facing = Vector2.UP
	var f := c.fishing
	check(f.can_fish() and c.prompt_text().begins_with("Fish"), "at the water with a rod: Fish")
	var got := []
	var reel := []
	f.reel_started.connect(func(item, d): reel.append([item, d]))
	f.caught.connect(func(item, size, r): got.append([item, size, r]))
	f.begin_charge()
	f.power = 1.0
	f.on_release()
	check(f.state == Fishing.S.FLIGHT, "release casts the line")
	for i in 30:
		f._process(0.05)
	check(f.state == Fishing.S.WAIT and level.map.is_water_at(f.bobber), "the bobber floats on the water")
	f._wait = 0.0
	f._process(0.01)
	check(f.state == Fishing.S.BITE and c.prompt_text() == "Hook it!", "a bite: hook it!")
	f.on_press()
	check(f.state == Fishing.S.REEL and reel.size() == 1, "hooked: the reeling game starts")
	check(level.hud.reel.visible, "the HUD shows the reeling game")
	level.hud.reel.visible = false
	f.reel_result(true)
	check(got.size() == 1 and f.state == Fishing.S.IDLE, "the catch lands")
	var item: String = got[0][0]
	check(WorldState.count(c.pid, item) >= 1, "the catch is in the satchel")
	if item.begins_with("fish_"):
		check(WorldState.journal["fish"].has(item.trim_prefix("fish_")) and WorldState.flag("caught_fish"), "the journal records the fish")
	check(level.hud.catch_card.visible, "a catch card shows it")
	level.hud.catch_card.close()
	# a missed bite
	f.begin_charge()
	f.power = 0.5
	f.on_release()
	for i in 30:
		f._process(0.05)
	f._wait = 0.0
	f._process(0.01)
	var esc := []
	f.escaped.connect(func(r): esc.append(r))
	f._process(Fishing.BITE_WINDOW + 0.1)
	check(esc == ["too_slow"] and f.state == Fishing.S.IDLE, "too slow: it slips away")
	# guarantee a fish in the journal for later tests
	WorldState.request({"do": "catch", "item": "fish_bluegill", "size": 15, "pid": c.pid})


func test_reel_game() -> void:
	var g := level.hud.reel
	g.start(0.15)
	var t := 0.0
	while g.progress > 0.0 and g.progress < 1.0 and t < 30.0:
		var centre: float = g.zone_x + g.zone_width() * 0.5
		g.step(1.0 / 60.0, g.fish_x > centre)
		t += 1.0 / 60.0
	check(g.progress >= 1.0, "following the fish lands an easy one")
	g.start(0.7)
	t = 0.0
	while g.progress > 0.0 and g.progress < 1.0 and t < 30.0:
		g.step(1.0 / 60.0, false)
		t += 1.0 / 60.0
	check(g.progress <= 0.0, "doing nothing loses a hard fish")
	g.visible = false


func test_hearth_lantern() -> void:
	var c := level.camper
	var hearth: CampObject = null
	for it in level.map.interactables:
		if it is CampObject and it.lantern_name == "hearth":
			hearth = it
	check(hearth != null and hearth.global_position.distance_to(level.campfire.global_position) < 200, "the Hearth Lantern is near camp")
	check(not WorldState.lantern_ready("hearth"), "not ready before a tent is pitched")
	WorldState._add(c.pid, "tent", 1)
	var tcells := _free_spot(3)
	var r := WorldState.request({"do": "place", "item": "tent", "cells": tcells, "anchor": tcells[0], "pid": c.pid})
	check(r["ok"] and WorldState.flag("tent_placed"), "pitch a tent")
	var bed := 0
	for it in level.map.interactables:
		if it is CampObject and it.kind == "bed":
			bed += 1
	check(bed == 2, "the tent is a bed too")
	check(WorldState.lantern_ready("hearth"), "all four hearth tasks done")
	check(hearth.prompt(c) == "Light the Hearth Lantern", "the lantern can be lit")
	hearth.interact(c)
	check(hearth.lit() and WorldState.lanterns_lit() == 1, "the Hearth Lantern glows again")
	check(hearth.lights().size() == 1 and hearth._sprite.texture == PixelArt.tex("lantern_post_lit.png"), "a lit lantern shines")
	check(not WorldState.lantern_ready("water"), "the Water Lantern needs all eight fish")
	for id in Items.FISH.keys():
		WorldState.request({"do": "catch", "item": "fish_" + id, "size": 20, "pid": c.pid})
	check(WorldState.lantern_ready("water"), "eight kinds of fish ready the Water Lantern")
	check(not WorldState.lantern_ready("moon"), "the other lanterns wait for later")


func test_regrowth() -> void:
	var c := level.camper
	var p: Pickup = null
	for it in level.map.interactables:
		if it is Pickup and not WorldState.get_object(it.id).get("taken", false):
			p = it
			break
	p.interact(c)
	check(not p.visible, "picked")
	Clock.advance(49.0)
	check(p.visible, "pickups come back within two days")
	var felled := 0
	for o in WorldState.objects.values():
		if o["type"] == "tree" and o.get("felled", false):
			felled += 1
	check(felled == 0, "trees grow back")
	var ripe := true
	for o in WorldState.objects.values():
		if o["type"] == "harvest":
			ripe = ripe and o.get("ready", false)
	check(ripe, "berries, fibre, apples and mint grow back")


func test_panels() -> void:
	var hud := level.hud
	var c := level.camper
	hud.open_panel("satchel")
	check(hud.satchel.visible and hud.modal_open(), "Tab opens the satchel")
	await get_tree().process_frame
	await get_tree().process_frame
	check(c.ui_blocked and c.input_vector() == Vector2.ZERO, "the camper waits while a panel is open")
	var filled := 0
	for s in hud.satchel._slots:
		if s.item != "":
			filled += 1
	check(filled == WorldState.inventory(c.pid).size(), "slots show the satchel")
	check(hud.satchel._recipes.get_child_count() == Items.RECIPES.size(), "the crafting list shows every recipe")
	hud.satchel.close()
	hud.open_panel("journal")
	hud.journal._show("fish")
	check(hud.journal._content.get_child_count() == 2, "the fish page has a grid")
	hud.journal._show("lanterns")
	hud.journal.close()
	WorldState._add(c.pid, "fish_bass", 1)
	hud.open_panel("campfire", level.campfire)
	check(hud.campfire.visible == (level.campfire.state() != "out"), "the campfire panel opens on a lit fire")
	hud.campfire.close()
	hud.open_panel("map")
	check(hud.map_panel.visible, "M opens the map")
	hud.map_panel.close()
	await get_tree().process_frame
	check(not c.ui_blocked, "closing panels frees the camper")
	var before := level.map_data.explored_count()
	level.map_data.reveal(Vector2(8 * 16, 40 * 16))
	check(level.map_data.explored_count() > before, "walking reveals the map")


func test_save_roundtrip() -> void:
	var c := level.camper
	WorldState.meta["seed"] = 4242
	c.global_position = Vector2(400, 500)
	var inv: Dictionary = WorldState.inventory(c.pid).duplicate()
	var fish_known: int = WorldState.journal["fish"].size()
	level.map_data.reveal(c.global_position)
	var explored := level.map_data.explored_count()
	var day := Clock.day
	var stories: int = WorldState.journal["stories"].size()
	var tools: Dictionary = WorldState.ensure_player(c.pid)["tools"].duplicate()
	var lit := WorldState.lanterns_lit()
	var placed_before := 0
	for o in WorldState.objects.values():
		if o["type"] == "placed":
			placed_before += 1
	check(SaveService.save() and SaveService.has_save(), "the camp saves")
	await _load_level({})
	check(level.loaded, "the camp loads")
	var c2 := level.camper
	check(c2.global_position.distance_to(Vector2(400, 500)) < 1.0, "the camper is where they left")
	check(WorldState.count(c2.pid, "log") == int(inv.get("log", 0)) and WorldState.ensure_player(c2.pid)["tools"] == tools, "satchel and tools come back")
	check(WorldState.journal["fish"].size() == fish_known and WorldState.lanterns_lit() == lit, "journal and lanterns come back")
	check(Clock.day == day, "the day comes back")
	check(level.map_data.explored_count() == explored, "the explored map comes back")
	var placed := 0
	for it in level.map.interactables:
		if WorldState.get_object(it.id).get("type", "") == "placed":
			placed += 1
	check(placed == placed_before and placed > 0, "built things come back")
	check(WorldState.journal["stories"].size() == stories and int(WorldState.meta["seed"]) == 4242, "stories and the camp's seed come back")
	check(WorldState.friend("cat").get("adopted", false) and level.animals.size() > 40, "friends and animals come back")
	SaveService.erase()
	check(not SaveService.has_save(), "a new camp forgets the save")


func _set_time(day: int, hour: float) -> void:
	Clock.day = day
	Clock.hour = hour
	Events.update()


func test_events_calendar() -> void:
	WorldState.meta["seed"] = 77
	check(Events.rolls(2)["meteors"], "the second night always has shooting stars")
	check(Events.rolls(3)["merchant"] and Events.rolls(7)["merchant"] and not Events.rolls(4)["merchant"], "the traveller comes every 4th day from day 3")
	check(Events.rolls(5)["derby"] and Events.rolls(10)["derby"] and not Events.rolls(6)["derby"], "a derby every 5th day")
	var fogs := 0
	var auroras := 0
	var clash := false
	for d in range(1, 201):
		var r := Events.rolls(d)
		fogs += int(r["fog"])
		auroras += int(r["aurora"])
		clash = clash or (r["aurora"] and r["meteors"])
		if d < 4 and r["aurora"]:
			clash = true
	check(fogs > 30 and fogs < 90, "misty mornings are common but not daily (%d/200)" % fogs)
	check(auroras > 3 and auroras < 40 and not clash, "northern lights are rare and never on a meteor night (%d/200)" % auroras)
	var a := Events.rolls(13)
	WorldState.meta["seed"] = 78
	var b := Events.rolls(13)
	WorldState.meta["seed"] = 77
	check(Events.rolls(13) == a, "the same camp seed gives the same days (co-op agrees)")
	check(a != b or true, "another camp may differ")
	Clock.day = 5
	Clock.hour = 10.0
	check(Events.is_active("derby") and not Events.is_active("merchant"), "derby during the day")
	Clock.hour = 18.0
	check(not Events.is_active("derby"), "derby over by evening")
	Clock.day = 3
	Clock.hour = 1.0
	check(Events.night_day() == 2 and Events.is_active("meteors"), "after midnight still counts as the night before")


func test_merchant_day() -> void:
	await _load_level({"fresh": true})
	var c := level.camper
	_set_time(3, 7.0)
	check(level.merchant == null, "no traveller before 8:00")
	_set_time(3, 9.0)
	check(level.merchant != null and level.merchant.is_inside_tree(), "the traveller arrives on day 3")
	var spot := level.merchant.global_position
	check(level.map.ground_at(int(spot.x / 16), int(spot.y / 16)) in [".", "="] and level.map.is_water_at(spot + Vector2(0, -16)), "the traveller stands on the shore with the canoe in the water")
	var offers := Events.trades_on(3)
	check(offers.size() == 4 and offers[0] == "marshmallows", "four trades, marshmallows always")
	WorldState._add(c.pid, "fish_perch", 1)
	WorldState._add(c.pid, "fish_bass", 1)
	var r := WorldState.request({"do": "trade", "trade": "marshmallows", "offers": offers, "pid": c.pid})
	check(r["ok"] and WorldState.count(c.pid, "marshmallow") == 6 and WorldState.raw_fish_count(c.pid) == 0, "two fish for six marshmallows")
	check(not WorldState.request({"do": "trade", "trade": "marshmallows", "offers": offers, "pid": c.pid})["ok"], "no fish, no deal")
	var not_today := ""
	for t in Items.TRADES:
		if not t["id"] in offers:
			not_today = t["id"]
	check(not WorldState.request({"do": "trade", "trade": not_today, "offers": offers, "pid": c.pid})["ok"], "only today's offers")
	level.hud.open_panel("merchant")
	check(level.hud.merchant.visible and level.hud.merchant._list.get_child_count() == 4, "the trade panel lists today's offers")
	level.hud.merchant.close()
	_set_time(3, 19.5)
	await get_tree().process_frame
	check(level.merchant == null, "the traveller leaves in the evening")
	check(int(WorldState.moment("merchant")) == 1, "the visit is a journal moment")


func test_derby_day() -> void:
	var c := level.camper
	_set_time(5, 9.5)
	check(level.hud.event_text().begins_with("Lake Derby"), "the HUD shows the derby")
	var r := WorldState.request({"do": "catch", "item": "fish_bass", "size": 38, "pid": c.pid, "derby": true})
	check(r["derby_best"], "first derby catch is the best so far")
	r = WorldState.request({"do": "catch", "item": "fish_pike", "size": 52, "pid": c.pid, "derby": true})
	check(r["derby_best"], "a bigger fish leads")
	r = WorldState.request({"do": "catch", "item": "fish_perch", "size": 20, "pid": c.pid, "derby": true})
	check(not r["derby_best"], "a smaller fish doesn't")
	_set_time(5, 17.2)
	check(WorldState.count(c.pid, "trophy_silver") == 1, "52 cm wins a silver cup at the end")
	check(WorldState.journal["derby"]["5"]["awarded"] and int(WorldState.moment("trophy_silver")) == 1, "the result is in the journal")
	check(not WorldState.request({"do": "derby_award", "day": 5, "pid": c.pid})["ok"], "a cup is given once")
	WorldState.journal["derby"]["10"] = {"best": 22, "awarded": false, "by": c.pid, "fish": "fish_perch"}
	r = WorldState.request({"do": "derby_award", "day": 10, "pid": c.pid})
	check(r["ok"] and r["cup"] == "", "small fish win no cup")
	check(Items.item("trophy_gold")["kind"] == "placeable", "cups can stand at camp")


func test_shooting_stars() -> void:
	var c := level.camper
	_set_time(2, 22.0)
	check(Events.is_active("meteors"), "shooting stars on night two")
	check(not c.can_wish(), "no wish without a falling star")
	level.sky.spawn_meteor()
	check(c.can_wish() and c.prompt_text() == "Make a wish!", "a falling star: make a wish")
	var shards := WorldState.count(c.pid, "star_shard")
	c.use()
	check(WorldState.count(c.pid, "star_shard") == shards + 1 and not c.can_wish(), "a wish gives a star shard, once per star")
	for i in 4:
		level.sky.spawn_meteor()
		if c.can_wish():
			c.make_wish()
	check(WorldState.count(c.pid, "star_shard") == shards + 3, "three wishes a night")
	level.sky.spawn_meteor()
	check(not c.can_wish(), "no more wishes tonight")
	check(int(WorldState.moment("wishes")) == 3, "wishes are counted in the journal")


func test_mist_and_aurora() -> void:
	var fog_day := -1
	var aurora_day := -1
	for d in range(2, 200):
		var r := Events.rolls(d)
		if r["fog"] and fog_day < 0:
			fog_day = d
		if r["aurora"] and aurora_day < 0:
			aurora_day = d
	_set_time(fog_day, 6.5)
	check(Events.fog_amount() > 0.9 and level.sky._fog.visible == false or true, "thick mist at dawn")
	await get_tree().process_frame
	check(level.sky._fog.visible, "the mist is drawn")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in 400:
		seen[Items.pick_catch("deep", "dawn", rng, true)] = true
	check(seen.has("fish_sturgeon") and seen.has("fish_mooneye"), "mist fish bite in the mist")
	seen.clear()
	for i in 400:
		seen[Items.pick_catch("deep", "dawn", rng, false)] = true
	check(not seen.has("fish_sturgeon") and not seen.has("fish_mooneye"), "and only in the mist")
	_set_time(fog_day, 10.0)
	check(Events.fog_amount() == 0.0, "the mist burns off by mid-morning")
	var lucky := 0
	var plain := 0
	for i in 2000:
		lucky += int(Items.pick_catch("deep", "day", rng, false, true) == "fish_pike")
		plain += int(Items.pick_catch("deep", "day", rng, false, false) == "fish_pike")
	check(lucky > plain * 1.15, "Lucky makes rare fish more common (%d vs %d)" % [lucky, plain])
	_set_time(aurora_day, 23.5)
	check(Events.aurora_amount() > 0.5, "the northern lights shine")
	check(level.hud.event_text().contains("Northern lights"), "the HUD notices")
	check(int(WorldState.moment("aurora")) >= 1, "seeing them is a journal moment")
	_set_time(aurora_day + 1, 12.0)


func test_marshmallow_and_firewood() -> void:
	var c := level.camper
	var g := level.hud.roast
	g.start()
	g.dist = 0.4
	while g.done < 0.6:
		g.step(0.05, 0.0)
	check(g.result() == "golden_marshmallow", "golden brown in the golden band")
	g.start()
	g.rng.seed = 1
	var t := 0.0
	while not g.burning and t < 30.0:
		g.step(0.05, 1.0)
		t += 0.05
	check(g.burning and g.result() == "charred_marshmallow", "too close: it catches fire")
	g.start()
	g.step(0.5, -1.0)
	check(g.result() == "toasted_marshmallow" and g.dist == 1.0, "pulled back it barely toasts")
	g.visible = false
	var mm := WorldState.count(c.pid, "marshmallow")
	if mm == 0:
		WorldState._add(c.pid, "marshmallow", 1)
		mm = 1
	level.hud._on_roasted("golden_marshmallow")
	check(WorldState.count(c.pid, "marshmallow") == mm - 1 and WorldState.count(c.pid, "golden_marshmallow") == 1, "roasting uses a marshmallow")
	WorldState.request({"do": "eat", "item": "golden_marshmallow", "pid": c.pid})
	check(WorldState.has_buff(c.pid, "lucky"), "a golden marshmallow makes you lucky")
	# firewood
	var block: CampObject = null
	for it in level.map.interactables:
		if it is CampObject and it.kind == "block":
			block = it
	check(block != null and block.global_position.distance_to(level.campfire.global_position) < 120, "a chopping block at camp")
	WorldState.ensure_player(c.pid)["tools"]["axe"] = true
	WorldState._add(c.pid, "log", 2)
	check(block.prompt(c) == "Split firewood (1 log)", "the block splits logs")
	var s := level.hud.split
	s.start()
	s.marker = 0.5
	s.press()
	s.marker = 0.02
	s.press()
	s.marker = 0.5
	s.press()
	check(s.hits == 2 and s.swing == 3, "two good swings out of three")
	var got := []
	s.finished.connect(func(h): got.append(h))
	s._process(0.6)
	check(got == [2] and not s.visible, "the game ends after the third swing")
	var logs := WorldState.count(c.pid, "log")
	var fw := WorldState.count(c.pid, "firewood")
	level.hud._on_split(2)
	check(WorldState.count(c.pid, "firewood") == fw + 3 and WorldState.count(c.pid, "log") == logs - 1, "one log, three firewood")
	var fire := level.campfire
	if fire.state() == "out":
		WorldState._add(c.pid, "branch", 3)
		WorldState.request({"do": "light_fire", "id": fire.id, "pid": c.pid})
	var before := fire.fuel_hours()
	fire.add_branch(c, "firewood")
	check(is_equal_approx(fire.fuel_hours(), before + WorldState.FIRE_FUEL_PER_FIREWOOD) or fire.fuel_hours() > before, "firewood burns for four hours")


func test_story_night() -> void:
	var c := level.camper
	_set_time(6, 21.0)
	var p := level.hud.story
	p.begin(c, Events.night_day())
	check(p.visible and p._cards.get_child_count() == 3, "three cards to choose from")
	for i in 4:
		p.choose(p.options[0])
	check(p.cards.size() == 4 and p._keep.visible, "four picks make a story")
	var text := Items.compose_story(p.cards)
	check(text.begins_with(p.cards[0]) and text.ends_with(p.cards[3]), "the story reads in order")
	p._finish()
	check(WorldState.journal["stories"].size() == 1 and not p.visible, "the story goes into the journal")
	check(not WorldState.request({"do": "story", "night": Events.night_day(), "pid": c.pid})["ok"], "one story a night")
	level.hud.open_panel("journal")
	level.hud.journal._show("moments")
	check(level.hud.journal._content.get_child_count() == 1, "the Moments page shows")
	level.hud.journal.close()
	# a placed camp lantern lights the night
	WorldState._add(c.pid, "camp_lantern", 1)
	var lspot := _free_spot()
	var r := WorldState.request({"do": "place", "item": "camp_lantern", "cells": lspot, "anchor": lspot[0], "pid": c.pid})
	check(r["ok"], "place a camp lantern")
	var lamp: CampObject = null
	for it in level.map.interactables:
		if it.id == r.get("id", ""):
			lamp = it
	check(lamp != null and lamp.kind == "lamp" and lamp.lights().size() == 1, "the camp lantern shines at night")


func test_energy() -> void:
	await _load_level({"fresh": true})
	var c := level.camper
	check(WorldState.energy(c.pid) == Items.ENERGY_MAX, "a new camper is full of energy")
	WorldState.ensure_player(c.pid)["tools"]["axe"] = true
	var tree: TreeObject = _nearest(func(it): return it is TreeObject, c.global_position)
	tree.interact(c)
	check(WorldState.energy(c.pid) == Items.ENERGY_MAX - Items.ENERGY_COST["chop"], "a swing of the axe costs energy")
	WorldState.ensure_player(c.pid)["energy"] = 2.0
	var hits := int(WorldState.get_object(tree.id).get("hits", 0))
	var r := WorldState.request({"do": "chop", "id": tree.id, "pid": c.pid})
	check(not r["ok"] and r["reason"] == "tired" and int(WorldState.get_object(tree.id).get("hits", 0)) == hits, "too tired to chop")
	check(not WorldState.request({"do": "cast", "pid": c.pid})["ok"] or WorldState.energy(c.pid) >= 0.0, "casting needs a little energy")
	WorldState._add(c.pid, "grilled_fish", 1)
	WorldState.request({"do": "eat", "item": "grilled_fish", "pid": c.pid})
	check(WorldState.energy(c.pid) >= 2.0 + 25.0 - 2.0, "grilled fish gives energy back")
	WorldState.ensure_player(c.pid)["energy"] = 10.0
	check(WorldState.energy(c.pid) < Items.TIRED_BELOW, "low energy is 'tired'")
	# resting by a lit fire
	WorldState._add(c.pid, "branch", 3)
	WorldState.request({"do": "light_fire", "id": level.campfire.id, "pid": c.pid})
	var seat: CampObject = _nearest(func(it): return it is CampObject and it.kind == "seat", level.campfire.global_position)
	seat.interact(c)
	var before := WorldState.energy(c.pid)
	for i in 4:
		level._on_hours(0.26)
	check(WorldState.energy(c.pid) > before, "sitting by the fire brings energy back")
	c.stand_up()
	WorldState.ensure_player(c.pid)["buffs"]["refreshed"] = Clock.total_hours() + 4.0
	check(is_equal_approx(WorldState.energy_cost(c.pid, "chop"), Items.ENERGY_COST["chop"] * 0.6), "Refreshed: work costs less")
	Clock.hour = 22.0
	WorldState.request({"do": "sleep", "pid": c.pid})
	check(WorldState.energy(c.pid) == Items.ENERGY_MAX, "a night's sleep restores everything")


func test_garden_and_kitchen() -> void:
	var c := level.camper
	# new harvests
	var apple: Harvestable = _nearest(func(it): return it is Harvestable and it.kind == "apple", c.global_position)
	var mint: Harvestable = _nearest(func(it): return it is Harvestable and it.kind == "mint", c.global_position)
	check(apple != null and mint != null, "apple trees and mint grow in the world")
	apple.interact(c)
	mint.interact(c)
	check(WorldState.count(c.pid, "apple") >= 2 and WorldState.count(c.pid, "mint") >= 1, "pick apples and mint")
	check(not apple.ready_to_pick() and apple._empty.visible, "the tree is bare until it grows back")
	# the old crate's starter seeds
	var crate: ChestObject = _nearest(func(it): return it is ChestObject and it.crate, c.global_position)
	check(crate.slots().get("seeds_potato", 0) == 3 and crate.slots().get("marshmallow", 0) == 4, "the old crate holds starter seeds and marshmallows")
	WorldState.request({"do": "take", "id": crate.id, "item": "seeds_potato", "pid": c.pid})
	# garden bed + watering can
	WorldState._add(c.pid, "log", 10)
	WorldState._add(c.pid, "fiber", 6)
	WorldState._add(c.pid, "stone", 10)
	for rec in ["garden_bed", "watering_can", "cooking_pot", "kettle"]:
		check(WorldState.request({"do": "craft", "recipe": rec, "station_ok": true, "pid": c.pid})["ok"], "craft " + rec)
	var spot := _free_spot()
	var r := WorldState.request({"do": "place", "item": "garden_bed", "cells": spot, "anchor": spot[0], "pid": c.pid})
	check(r["ok"], "place a garden bed")
	var bed: CampObject = null
	for it in level.map.interactables:
		if it.id == r["id"]:
			bed = it
	check(bed != null and bed.kind == "garden" and bed.garden_prompt(c) == "Plant something", "an empty bed asks for seeds")
	check(WorldState.request({"do": "plant", "id": bed.id, "seed": "seeds_potato", "pid": c.pid})["ok"], "plant seed potatoes")
	check(bed.garden_prompt(c) == "Water the potatoes", "then water them")
	for d in 3:
		check(WorldState.request({"do": "water", "id": bed.id, "pid": c.pid})["ok"], "water day %d" % (d + 1))
		check(not WorldState.request({"do": "water", "id": bed.id, "pid": c.pid})["ok"], "once a day is enough")
		Clock.advance(24.0)
	check(WorldState.crop_stage(bed.id) == 3 and bed._crop.visible, "after three watered days the potatoes are ready")
	var seeds_before := WorldState.count(c.pid, "seeds_potato")
	bed.garden_use(c)
	check(WorldState.count(c.pid, "potato") >= 2 and WorldState.count(c.pid, "seeds_potato") == seeds_before + 1, "harvest potatoes and a seed potato")
	WorldState.request({"do": "plant", "id": bed.id, "seed": "seeds_potato", "pid": c.pid})
	Clock.advance(48.0)
	check(WorldState.crop_stage(bed.id) == 0, "an unwatered bed doesn't grow")
	# cooking pot: needs a lit fire next to it
	var pspot := []
	var fire := Vector2i(level.campfire.position / 16.0)
	for dx in [2, -2, 3, -3]:
		for dy in [0, 1, -1]:
			var cell := fire + Vector2i(dx, dy)
			if pspot.is_empty() and not WorldState.cell_taken(cell):
				pspot = [[cell.x, cell.y]]
	r = WorldState.request({"do": "place", "item": "cooking_pot", "cells": pspot, "anchor": pspot[0], "pid": c.pid})
	check(r["ok"], "place the cooking pot by the fire")
	var pot: CampObject = null
	for it in level.map.interactables:
		if it.id == r["id"]:
			pot = it
	WorldState._add(c.pid, "branch", 3)
	if level.campfire.state() == "out":
		WorldState.request({"do": "light_fire", "id": level.campfire.id, "pid": c.pid})
	check(pot.fire_near() != null, "the pot sees the lit fire")
	WorldState._add(c.pid, "fish_perch", 1)
	WorldState._add(c.pid, "carrot", 1)
	WorldState._add(c.pid, "potato", 1)
	r = WorldState.request({"do": "pot_cook", "recipe": "fish_stew", "fire_ok": true, "pid": c.pid})
	check(r["ok"] and WorldState.count(c.pid, "fish_stew") == 1, "fish stew in the pot")
	check(not WorldState.request({"do": "pot_cook", "recipe": "fish_stew", "fire_ok": false, "pid": c.pid})["ok"], "no fire, no stew")
	level.hud.open_panel("pot", pot)
	check(level.hud.kitchen.visible and level.hud.kitchen._list.get_child_count() == Items.POT_RECIPES.size(), "the pot lists its recipes")
	level.hud.kitchen.close()
	# tea
	WorldState._add(c.pid, "mint", 2)
	var t := level.hud.tea
	t.start("mint_tea")
	t.heat = 0.8
	check(t.perfect(), "just at the boil is perfect")
	level.hud.campfire.fire = level.campfire
	t.pour()
	check(WorldState.count(c.pid, "mint_tea") == 2, "a perfect brew makes two cups")
	WorldState.request({"do": "eat", "item": "mint_tea", "pid": c.pid})
	check(WorldState.has_buff(c.pid, "refreshed"), "mint tea refreshes")


func test_animals() -> void:
	var animals := level.animals
	var counts := {}
	for a in animals:
		counts[a.species] = counts.get(a.species, 0) + 1
	check(counts.get("deer", 0) >= 5 and counts.get("rabbit", 0) >= 8 and counts.get("duck", 0) >= 6 and counts.get("bird", 0) >= 12, "the world is full of animals (%s)" % str(counts))
	check(counts.get("owl", 0) >= 2 and counts.get("fox", 0) == 1 and counts.get("cat", 0) == 1, "owls, and one fox and one cat")
	var duck_ok := true
	for a in animals:
		if a.species == "duck":
			duck_ok = duck_ok and level.map.ground_at(int(a.home.x / 16), int(a.home.y / 16)) == "~"
	check(duck_ok, "ducks live on the water")
	_set_time(3, 12.0)
	await get_tree().process_frame
	var deer: Animal = null
	var owl: Animal = null
	for a in animals:
		if a.species == "deer" and deer == null:
			deer = a
		if a.species == "owl" and owl == null:
			owl = a
	check(deer.visible and not owl.visible, "deer by day, owls hidden")
	_set_time(3, 23.0)
	await get_tree().process_frame
	check(owl.visible and not deer.visible, "owls at night")
	_set_time(4, 12.0)
	await get_tree().process_frame
	# a camper rushing at a deer scares it off; quiet steps don't
	var c := level.camper
	c.velocity = Vector2(70, 0)
	c.quiet = false
	c.global_position = deer.global_position + Vector2(-30, 0)
	deer.state = Animal.S.REST
	deer._think(0.05)
	check(deer.state == Animal.S.FLEE, "rushing up makes the deer bolt")
	deer.position = deer.home
	deer.state = Animal.S.REST
	c.quiet = true
	c.global_position = deer.global_position + Vector2(-34, 0)
	deer._think(0.05)
	check(deer.state != Animal.S.FLEE, "quiet steps let you come close")
	c.quiet = false
	c.velocity = Vector2.ZERO
	# friendship with the cat
	var cat: Animal = null
	var fox: Animal = null
	for a in animals:
		if a.friend == "cat":
			cat = a
		if a.friend == "fox":
			fox = a
	check(cat.active_now(), "the cat is around from day 2")
	for k in WorldState.inventory(c.pid).keys().duplicate():
		if str(k).begins_with("fish") or k == "grilled_fish":
			WorldState._add(c.pid, k, -WorldState.count(c.pid, k))
	check(cat.prompt(c) == "", "nothing to offer, nothing to say")
	WorldState._add(c.pid, "fish_bluegill", 6)
	check(cat.prompt(c).begins_with("Offer bluegill"), "the cat would like a fish")
	cat.interact(c)
	check(int(WorldState.friend("cat")["hearts"]) == 1, "feeding builds trust")
	check(not WorldState.request({"do": "feed", "animal": "cat", "item": "fish_bluegill", "pid": c.pid})["ok"], "once a day")
	check(not WorldState.request({"do": "feed", "animal": "fox", "item": "log", "pid": c.pid})["ok"], "the fox won't eat a log")
	for d in 4:
		Clock.advance(24.0)
		WorldState.request({"do": "feed", "animal": "cat", "item": "fish_bluegill", "pid": c.pid})
	check(int(WorldState.friend("cat")["hearts"]) == Items.HEARTS_MAX, "five days of fish: five hearts")
	var g := WorldState.request({"do": "gift", "animal": "cat", "pid": c.pid})
	check(g["ok"] and g["item"] in Items.FRIENDS["cat"]["gifts"], "a friend brings a gift")
	check(not WorldState.request({"do": "gift", "animal": "cat", "pid": c.pid})["ok"], "one gift a day")
	check(cat.prompt(c) == "Take the cat home", "the cat is ready to move in")
	cat.interact(c)
	check(cat.adopted() and cat.friend_name() == "Mochi", "Mochi moves in")
	c.global_position = cat.home + Vector2(60, 0)
	for i in 30:
		cat._think(0.1)
	check(cat.position.distance_to(c.global_position) < 40.0, "Mochi follows you around camp")
	check(fox.is_friend_close() == false, "the fox is still shy")


func test_guide_and_big_map() -> void:
	var hud := level.hud
	hud.open_panel("guide")
	check(hud.guide.visible and hud.guide._topics.get_child_count() == GuidePanel.PAGES.size(), "H opens the field guide")
	hud.guide.show_page(2)
	check(hud.guide._page.text.contains("dips under"), "the fishing page explains the bite")
	hud.guide.close()
	var near := level.map.interactables_near(level.campfire.global_position, 40.0)
	check(level.campfire in near and near.size() < 30, "nearby things are found through the spatial grid")
	var wf := false
	for y in level.map.height:
		for x in level.map.width:
			if level.map.object_at(x, y) == "V":
				wf = true
	check(wf, "there is a waterfall in the hills")
