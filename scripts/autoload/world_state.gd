extends Node
## The shared world: stateful objects (pickups, trees, bushes, campfires, lanterns, chests, placed
## things), each player's satchel / tools / buffs, and the shared journal (fish, lantern goals).
##
## Every change goes through ONE gate, `request(action)`. In solo (and on the host) the action is
## validated and applied here; in co-op (M2) a guest's request travels to the host, which applies it
## and broadcasts the result, so both games always agree (no duplicated items, no double pickups).
## Scene nodes never change state directly: they call `request` and react to the signals.

signal changed(id: String)
signal inventory_changed(pid: String)
signal placed(id: String)
signal journal_changed

const FIRE_LIGHT_COST := 3
const FIRE_FUEL_PER_BRANCH := 2.0   # in-game hours
const FIRE_FUEL_PER_FIREWOOD := 4.0
const WISHES_PER_NIGHT := 3
const FIRE_FUEL_START := 6.0
const FIRE_FUEL_MAX := 12.0
const FIRE_EMBERS_BELOW := 1.0
const CHOP_HITS := 3
const REGROW_HOURS := 48.0          # trees, berry bushes
const GRASS_HOURS := 24.0
const CRATE_SLOTS := 12
const CHEST_SLOTS := 18
const STACK_MAX := Items.STACK_MAX

var objects: Dictionary = {}   # id -> {"type": String, ...state}
var players: Dictionary = {}   # pid -> {"inv": {item: n}, "tools": {tool: true}, "buffs": {buff: until_hour}}
var journal: Dictionary = {}   # {"flags", "fish", "moments", "stories", "derby"}, see reset()
var meta: Dictionary = {}      # {"seed": int}: picks each day's events (the same for everyone in co-op)
## Set by the level: func(cell: Vector2i) -> bool, true where the map itself blocks building.
var static_blocked: Callable
var _last_regrow_check := -1


func _ready() -> void:
	Clock.advanced.connect(_on_clock_advanced)
	reset()


func reset() -> void:
	objects.clear()
	players.clear()
	journal = _empty_journal()
	meta = {"seed": randi() % 1000000, "growth_day": 1}
	_last_regrow_check = -1


static func _empty_journal() -> Dictionary:
	## moments: counters and lists for the journal's Moments page; stories: told at the campfire;
	## derby: per day {"best", "fish", "by", "awarded"}.
	return {"flags": {}, "fish": {}, "moments": {}, "stories": [], "derby": {}}


func moment(name: String) -> Variant:
	return journal["moments"].get(name, 0)


func _count_moment(name: String, n: int = 1) -> void:
	journal["moments"][name] = int(journal["moments"].get(name, 0)) + n
	journal_changed.emit()


## Called by the map for every stateful object. Keeps existing state (a loaded save, or the host's
## world in co-op), otherwise stores `initial`.
func register(id: String, type: String, initial: Dictionary = {}) -> Dictionary:
	if not objects.has(id):
		var o := initial.duplicate(true)
		o["type"] = type
		objects[id] = o
	return objects[id]


func get_object(id: String) -> Dictionary:
	return objects.get(id, {})


func ensure_player(pid: String) -> Dictionary:
	if not players.has(pid):
		players[pid] = {}
	var p: Dictionary = players[pid]
	for k in ["inv", "tools", "buffs"]:
		if not p.has(k):
			p[k] = {}
	if not p.has("energy"):
		p["energy"] = Items.ENERGY_MAX
	return p


func energy(pid: String) -> float:
	return float(ensure_player(pid)["energy"])


## Energy a job costs this camper right now (Refreshed: 40% less).
func energy_cost(pid: String, job: String) -> float:
	var c: float = Items.ENERGY_COST.get(job, 0.0)
	return c * (0.6 if has_buff(pid, "refreshed") else 1.0)


func can_afford(pid: String, job: String) -> bool:
	return energy(pid) >= energy_cost(pid, job)


func _spend(pid: String, job: String) -> void:
	_gain(pid, -energy_cost(pid, job))


func _gain(pid: String, n: float) -> void:
	var p := ensure_player(pid)
	p["energy"] = clampf(float(p["energy"]) + n, 0.0, Items.ENERGY_MAX)
	inventory_changed.emit(pid)


func count(pid: String, item: String) -> int:
	return int(ensure_player(pid)["inv"].get(item, 0))


func inventory(pid: String) -> Dictionary:
	return ensure_player(pid)["inv"]


func has_tool(pid: String, tool: String) -> bool:
	return ensure_player(pid)["tools"].get(tool, false)


func has_buff(pid: String, buff: String) -> bool:
	return float(ensure_player(pid)["buffs"].get(buff, -1.0)) > Clock.total_hours()


## Raw fish item IDs in the satchel (for cooking).
func raw_fish(pid: String) -> Array:
	var out: Array = []
	for k in inventory(pid).keys():
		if str(k).begins_with("fish_"):
			out.append(k)
	out.sort()
	return out


## Can `n` of `item` go into the satchel (free slot or existing stack with room)?
func fits(pid: String, item: String, n: int = 1) -> bool:
	var inv := inventory(pid)
	if inv.has(item):
		return int(inv[item]) + n <= STACK_MAX
	return inv.size() < Items.SATCHEL_SLOTS


func raw_fish_count(pid: String) -> int:
	var n := 0
	for f in raw_fish(pid):
		n += count(pid, f)
	return n


func has_all(pid: String, needs: Dictionary) -> bool:
	for k in needs.keys():
		if k == "fish":
			if raw_fish_count(pid) < int(needs[k]):
				return false
		elif count(pid, k) < int(needs[k]):
			return false
	return true


func flag(name: String) -> bool:
	if name == "species_8":
		return journal["fish"].size() >= 8
	return journal["flags"].get(name, false)


func wishes_left(pid: String, night: int) -> int:
	return WISHES_PER_NIGHT - int(journal["moments"].get("wish_%s:%d" % [pid, night], 0))


func lantern_ready(lantern_name: String) -> bool:
	var tasks: Array = Items.LANTERNS.get(lantern_name, {}).get("tasks", [])
	if tasks.is_empty():
		return false
	for t in tasks:
		if not flag(t[0]):
			return false
	return true


func lanterns_lit() -> int:
	var n := 0
	for o in objects.values():
		if o["type"] == "lantern" and o.get("lit", false):
			n += 1
	return n


## The single entry point for changing the world. Returns {"ok": bool, "reason": String, ...}.
func request(action: Dictionary) -> Dictionary:
	if not action.has("pid"):
		action["pid"] = GameState.local_pid
	# M2: if GameState.mode == GameState.Mode.GUEST, send to the host here and apply its answer.
	return _apply(action)


func _apply(a: Dictionary) -> Dictionary:
	var pid: String = a["pid"]
	var id: String = a.get("id", "")
	var o: Dictionary = objects.get(id, {})
	ensure_player(pid)
	match str(a.get("do", "")):
		"pickup":
			if o.is_empty() or o["type"] != "pickup" or o.get("taken", false):
				return _fail("gone")
			if not fits(pid, o["item"]):
				return _fail("full")
			if o["item"] == "stone":
				if not can_afford(pid, "stone"):
					return _fail("tired")
				_spend(pid, "stone")
			o["taken"] = true
			o["respawn_at"] = Clock.total_hours() + 20.0 + float(absi(hash(id)) % 28)
			_add(pid, o["item"], 1)
			changed.emit(id)
			return _ok({"item": o["item"], "n": 1})
		"harvest":
			if o.is_empty() or o["type"] != "harvest" or not o.get("ready", false):
				return _fail("gone")
			var hv: Dictionary = Items.HARVEST[o["kind"]]
			var n := int(hv["n"][0]) + absi(hash(id + str(Clock.day))) % (int(hv["n"][1]) - int(hv["n"][0]) + 1)
			if not fits(pid, hv["item"], n):
				return _fail("full")
			if o["kind"] == "grass":
				if not can_afford(pid, "grass"):
					return _fail("tired")
				_spend(pid, "grass")
			o["ready"] = false
			o["regrow_at"] = Clock.total_hours() + float(hv["regrow"])
			_add(pid, hv["item"], n)
			changed.emit(id)
			return _ok({"item": hv["item"], "n": n})
		"chop":
			if o.is_empty() or o["type"] != "tree" or o.get("felled", false):
				return _fail("gone")
			if not has_tool(pid, "axe"):
				return _fail("need_axe")
			if not can_afford(pid, "chop"):
				return _fail("tired")
			_spend(pid, "chop")
			o["hits"] = int(o.get("hits", 0)) + 1
			if o["hits"] < CHOP_HITS:
				changed.emit(id)
				return _ok({"felled": false})
			var logs := 2 if o.get("big", true) else 1
			if not fits(pid, "log", logs):
				o["hits"] = CHOP_HITS - 1
				return _fail("full")
			o["felled"] = true
			o["hits"] = 0
			o["regrow_at"] = Clock.total_hours() + REGROW_HOURS
			_add(pid, "log", logs)
			if fits(pid, "branch"):
				_add(pid, "branch", 1)
			changed.emit(id)
			return _ok({"felled": true, "item": "log", "n": logs})
		"light_fire":
			if o.is_empty() or o["type"] != "campfire" or o["lit"]:
				return _fail("invalid")
			if count(pid, "branch") < FIRE_LIGHT_COST:
				return _fail("need_branches")
			_add(pid, "branch", -FIRE_LIGHT_COST)
			o["lit"] = true
			o["fuel"] = FIRE_FUEL_START
			_set_flag("fire_lit")
			changed.emit(id)
			return _ok()
		"add_fuel":
			if o.is_empty() or o["type"] != "campfire" or not o["lit"]:
				return _fail("invalid")
			var fuel_item: String = a.get("item", "branch")
			var hours := FIRE_FUEL_PER_FIREWOOD if fuel_item == "firewood" else FIRE_FUEL_PER_BRANCH
			if not fuel_item in ["branch", "firewood"] or count(pid, fuel_item) < 1:
				return _fail("need_branches")
			if o["fuel"] > FIRE_FUEL_MAX - hours:
				return _fail("fire_full")
			_add(pid, fuel_item, -1)
			o["fuel"] = float(o["fuel"]) + hours
			changed.emit(id)
			return _ok()
		"craft":
			var r := Items.recipe(a.get("recipe", ""))
			if r.is_empty():
				return _fail("unknown")
			if r["station"] != "" and not a.get("station_ok", false):
				return _fail("need_station")
			if r.has("tool") and has_tool(pid, r["tool"]):
				return _fail("owned")
			if not has_all(pid, r["needs"]):
				return _fail("missing")
			if r.has("item") and not _fits_after(pid, r["needs"], r["item"]):
				return _fail("full")
			for k in r["needs"].keys():
				_add(pid, k, -int(r["needs"][k]))
			if r.has("tool"):
				ensure_player(pid)["tools"][r["tool"]] = true
				_set_flag("crafted_" + r["tool"])
				inventory_changed.emit(pid)
			else:
				_add(pid, r["item"], 1)
			return _ok()
		"cook":
			var c := Items.cooking(a.get("recipe", ""))
			if c.is_empty() or o.is_empty() or o["type"] != "campfire" or not o["lit"]:
				return _fail("invalid")
			if not has_all(pid, c["needs"]):
				return _fail("missing")
			var used_fish := ""
			if c["needs"].has("fish"):
				used_fish = str(a.get("fish", ""))
				if used_fish == "" or count(pid, used_fish) < 1:
					var all := raw_fish(pid)
					used_fish = all[0] if not all.is_empty() else ""
				if used_fish == "":
					return _fail("missing")
			var needs: Dictionary = c["needs"].duplicate()
			needs.erase("fish")
			if used_fish != "":
				needs[used_fish] = 1
			if not _fits_after(pid, needs, c["makes"]):
				return _fail("full")
			for k in needs.keys():
				_add(pid, k, -int(needs[k]))
			_add(pid, c["makes"], 1)
			return _ok({"item": c["makes"]})
		"eat":
			var item_id: String = a.get("item", "")
			var it := Items.item(item_id)
			if it.get("kind", "") != "food" or count(pid, item_id) < 1:
				return _fail("invalid")
			_add(pid, item_id, -1)
			var buff: String = it.get("buff", "")
			if buff != "":
				ensure_player(pid)["buffs"][buff] = Clock.total_hours() + Items.BUFF_HOURS
			_gain(pid, float(it.get("energy", 0)))
			return _ok({"buff": buff, "energy": it.get("energy", 0)})
		"place":
			var item_id: String = a.get("item", "")
			var cells: Array = a.get("cells", [])
			if Items.item(item_id).get("kind", "") != "placeable" or count(pid, item_id) < 1 or cells.is_empty():
				return _fail("invalid")
			for c in cells:
				if cell_taken(Vector2i(c[0], c[1])):
					return _fail("blocked")
			var anchor: Array = a.get("anchor", cells[0])
			var new_id := "%s@%d,%d" % [item_id, anchor[0], anchor[1]]
			if objects.has(new_id):
				return _fail("blocked")
			var obj := {"type": "placed", "item": item_id, "anchor": anchor, "cells": cells}
			if item_id == "chest":
				obj["slots"] = {}
			if item_id == "garden_bed":
				obj["crop"] = ""
				obj["stage"] = 0
				obj["watered_day"] = -1
			objects[new_id] = obj
			_add(pid, item_id, -1)
			if item_id == "tent":
				_set_flag("tent_placed")
			placed.emit(new_id)
			return _ok({"id": new_id})
		"store", "take":
			var slots: Dictionary = o.get("slots", {}) if o.has("slots") else {}
			if not o.has("slots"):
				return _fail("invalid")
			var item_id: String = a.get("item", "")
			var cap := chest_capacity(id)
			if a["do"] == "store":
				var n := mini(int(a.get("n", count(pid, item_id))), count(pid, item_id))
				if n <= 0:
					return _fail("invalid")
				if not slots.has(item_id) and slots.size() >= cap:
					return _fail("full")
				n = mini(n, STACK_MAX * 3 - int(slots.get(item_id, 0)))
				slots[item_id] = int(slots.get(item_id, 0)) + n
				_add(pid, item_id, -n)
			else:
				var have := int(slots.get(item_id, 0))
				var n := mini(int(a.get("n", have)), have)
				if n <= 0:
					return _fail("invalid")
				if not fits(pid, item_id):
					return _fail("full")
				n = mini(n, STACK_MAX - count(pid, item_id))
				slots[item_id] = have - n
				if slots[item_id] <= 0:
					slots.erase(item_id)
				_add(pid, item_id, n)
			changed.emit(id)
			return _ok()
		"stack":
			if not o.has("slots"):
				return _fail("invalid")
			var moved := 0
			for item_id in inventory(pid).keys().duplicate():
				if o["slots"].has(item_id):
					moved += count(pid, item_id)
					o["slots"][item_id] = int(o["slots"][item_id]) + count(pid, item_id)
					_add(pid, item_id, -count(pid, item_id))
			changed.emit(id)
			return _ok({"n": moved})
		"catch":
			var item_id: String = a.get("item", "")
			if not fits(pid, item_id):
				return _fail("full")
			_add(pid, item_id, 1)
			var first := false
			if item_id.begins_with("fish_"):
				var fid := item_id.trim_prefix("fish_")
				var rec: Dictionary = journal["fish"].get(fid, {})
				first = rec.is_empty()
				if first:
					rec = {"count": 0, "best": 0, "first_by": pid}
				rec["count"] = int(rec["count"]) + 1
				var size := int(a.get("size", 0))
				var record := size > int(rec["best"]) and not first
				rec["best"] = maxi(int(rec["best"]), size)
				journal["fish"][fid] = rec
				_set_flag("caught_fish")
				var derby_best := false
				if a.get("derby", false):
					var key := str(Clock.day)
					var d: Dictionary = journal["derby"].get(key, {"best": 0, "awarded": false})
					if size > int(d["best"]) and not d.get("awarded", false):
						d["best"] = size
						d["fish"] = item_id
						d["by"] = pid
						derby_best = true
					journal["derby"][key] = d
				journal_changed.emit()
				return _ok({"first": first, "record": record, "derby_best": derby_best})
			return _ok({"first": false, "record": false})
		"light_lantern":
			if o.is_empty() or o["type"] != "lantern" or o.get("lit", false):
				return _fail("invalid")
			if not lantern_ready(o.get("name", "")):
				return _fail("not_ready")
			o["lit"] = true
			changed.emit(id)
			journal_changed.emit()
			return _ok({"lit": lanterns_lit()})
		"sleep":
			Clock.skip_to(6.5)
			for p in players.keys():
				ensure_player(p)["energy"] = Items.ENERGY_MAX
				inventory_changed.emit(p)
			return _ok()
		"cast":
			if not can_afford(pid, "cast"):
				return _fail("tired")
			_spend(pid, "cast")
			return _ok()
		"rest":   # sitting by a lit fire, or the Cosy buff (the level sends this every half hour)
			_gain(pid, float(a.get("n", 0.0)))
			return _ok()
		"plant":
			if o.is_empty() or o.get("item", "") != "garden_bed" or o.get("crop", "") != "":
				return _fail("invalid")
			var seed_item: String = a.get("seed", "")
			var crop: String = Items.item(seed_item).get("crop", "")
			if crop == "" or count(pid, seed_item) < 1:
				return _fail("missing")
			if not can_afford(pid, "plant"):
				return _fail("tired")
			_spend(pid, "plant")
			_add(pid, seed_item, -1)
			o["crop"] = crop
			o["stage"] = 0
			o["grown"] = 0
			o["watered_day"] = -1
			changed.emit(id)
			return _ok()
		"water":
			if o.is_empty() or o.get("crop", "") == "" or int(o.get("stage", 0)) >= 3:
				return _fail("invalid")
			if not has_tool(pid, "watering_can"):
				return _fail("need_can")
			if int(o.get("watered_day", -1)) == Clock.day:
				return _fail("watered")
			if not can_afford(pid, "water"):
				return _fail("tired")
			_spend(pid, "water")
			o["watered_day"] = Clock.day
			changed.emit(id)
			return _ok()
		"harvest_crop":
			if o.is_empty() or o.get("crop", "") == "" or int(o.get("stage", 0)) < 3:
				return _fail("invalid")
			var cr: Dictionary = Items.CROPS[o["crop"]]
			var n := int(cr["n"][0]) + absi(hash(id + str(Clock.day))) % (int(cr["n"][1]) - int(cr["n"][0]) + 1)
			if not fits(pid, o["crop"], n):
				return _fail("full")
			var got: String = o["crop"]
			_add(pid, got, n)
			if fits(pid, "seeds_" + got):
				_add(pid, "seeds_" + got, int(cr["seeds"]))
			o["crop"] = ""
			o["stage"] = 0
			o["grown"] = 0
			o["watered_day"] = -1
			_count_moment("harvests")
			changed.emit(id)
			return _ok({"item": got, "n": n})
		"pot_cook", "brew":
			var list: Array = Items.POT_RECIPES if a["do"] == "pot_cook" else Items.TEAS
			var rec := {}
			for r in list:
				if r["id"] == a.get("recipe", ""):
					rec = r
			if rec.is_empty():
				return _fail("unknown")
			if not a.get("fire_ok", false):
				return _fail("no_fire")
			if a["do"] == "brew" and not has_tool(pid, "kettle"):
				return _fail("need_kettle")
			if not has_all(pid, rec["needs"]):
				return _fail("missing")
			if not _fits_after(pid, rec["needs"], rec["makes"]):
				return _fail("full")
			for k in rec["needs"].keys():
				if k == "fish":
					_pay_fish(pid, int(rec["needs"][k]))
				else:
					_add(pid, k, -int(rec["needs"][k]))
			var cups := 2 if a.get("perfect", false) else 1
			_add(pid, rec["makes"], cups)
			_count_moment("dishes" if a["do"] == "pot_cook" else "teas", cups)
			return _ok({"item": rec["makes"], "n": cups})
		"feed":
			var animal: String = a.get("animal", "")
			var fr: Dictionary = Items.FRIENDS.get(animal, {})
			var food: String = a.get("item", "")
			if fr.is_empty() or count(pid, food) < 1:
				return _fail("invalid")
			if not (food in fr["likes"] or (food.begins_with("fish_") and "fish" in fr["likes"])):
				return _fail("dislikes")
			var f := friend(animal)
			if int(f.get("fed_day", -1)) == Clock.day:
				return _fail("full_tummy")
			_add(pid, food, -1)
			f["fed_day"] = Clock.day
			f["hearts"] = mini(Items.HEARTS_MAX, int(f.get("hearts", 0)) + 1)
			changed.emit("friend@" + animal)
			journal_changed.emit()
			return _ok({"hearts": f["hearts"]})
		"gift":
			var animal: String = a.get("animal", "")
			var f := friend(animal)
			if int(f.get("hearts", 0)) < 2 or int(f.get("gift_day", -1)) == Clock.day:
				return _fail("no_gift")
			var gifts: Array = Items.FRIENDS[animal]["gifts"]
			var g: String = gifts[absi(hash([animal, Clock.day, meta.get("seed", 1)])) % gifts.size()]
			if g == "star_shard" and int(f["hearts"]) < 4:
				g = gifts[0]
			if not fits(pid, g):
				return _fail("full")
			f["gift_day"] = Clock.day
			_add(pid, g, 1)
			return _ok({"item": g})
		"adopt":
			var animal: String = a.get("animal", "")
			var f := friend(animal)
			if animal != "cat" or int(f.get("hearts", 0)) < Items.HEARTS_MAX or f.get("adopted", false):
				return _fail("invalid")
			f["adopted"] = true
			changed.emit("friend@" + animal)
			journal_changed.emit()
			return _ok()
		"wish":
			var key := "%s:%d" % [pid, int(a.get("night", 0))]
			var made := int(journal["moments"].get("wish_" + key, 0))
			if made >= WISHES_PER_NIGHT:
				return _fail("enough")
			if not fits(pid, "star_shard"):
				return _fail("full")
			journal["moments"]["wish_" + key] = made + 1
			_add(pid, "star_shard", 1)
			_count_moment("wishes")
			return _ok({"left": WISHES_PER_NIGHT - made - 1})
		"moment":   # something seen: once per day per kind ("aurora", "fog", "meteors", "merchant")
			var key := "seen_%s_%d" % [a.get("name", ""), Clock.day]
			if journal["moments"].has(key):
				return _fail("seen")
			journal["moments"][key] = true
			_count_moment(str(a.get("name", "")))
			return _ok()
		"trade":
			var t := _trade(a.get("trade", ""))
			if t.is_empty() or not t["id"] in a.get("offers", []):
				return _fail("invalid")
			if t.has("tool") and has_tool(pid, t["tool"]):
				return _fail("owned")
			if not has_all(pid, t["give"]):
				return _fail("missing")
			if t.has("item") and not _fits_after(pid, t["give"], t["item"]):
				return _fail("full")
			for k in t["give"].keys():
				if k == "fish":
					_pay_fish(pid, int(t["give"][k]))
				else:
					_add(pid, k, -int(t["give"][k]))
			if t.has("tool"):
				ensure_player(pid)["tools"][t["tool"]] = true
				inventory_changed.emit(pid)
			else:
				_add(pid, t["item"], int(t.get("n", 1)))
			_count_moment("trades")
			return _ok()
		"split":
			if not has_tool(pid, "axe"):
				return _fail("need_axe")
			if count(pid, "log") < 1:
				return _fail("missing")
			if not can_afford(pid, "split"):
				return _fail("tired")
			_spend(pid, "split")
			var n := 1 + clampi(int(a.get("hits", 0)), 0, 3)
			if not _fits_after(pid, {"log": 1}, "firewood"):
				return _fail("full")
			_add(pid, "log", -1)
			_add(pid, "firewood", n)
			_count_moment("firewood", n)
			return _ok({"n": n})
		"roast":
			var result: String = a.get("result", "")
			if not result in ["golden_marshmallow", "toasted_marshmallow", "charred_marshmallow"]:
				return _fail("invalid")
			if count(pid, "marshmallow") < 1:
				return _fail("missing")
			if not _fits_after(pid, {"marshmallow": 1}, result):
				return _fail("full")
			_add(pid, "marshmallow", -1)
			_add(pid, result, 1)
			_count_moment(result.trim_suffix("_marshmallow") + "_mallows")
			return _ok()
		"story":
			var night := int(a.get("night", Clock.day))
			if journal["moments"].has("story_night_%d" % night):
				return _fail("told")
			journal["moments"]["story_night_%d" % night] = true
			journal["stories"].append({"day": night, "title": a.get("title", "A story"), "text": a.get("text", ""), "by": pid})
			journal_changed.emit()
			return _ok()
		"derby_award":
			var key := str(int(a.get("day", Clock.day)))
			var d: Dictionary = journal["derby"].get(key, {})
			if d.is_empty() or d.get("awarded", false):
				return _fail("none")
			d["awarded"] = true
			var cup := ""
			for c in Items.DERBY_CUPS:
				if int(d["best"]) >= int(c[0]):
					cup = c[1]
					break
			d["cup"] = cup
			if cup != "":
				var winner: String = d.get("by", pid)
				if fits(winner, cup):
					_add(winner, cup, 1)
				_count_moment(cup)
			journal_changed.emit()
			return _ok({"cup": cup, "best": d["best"], "fish": d.get("fish", "")})
	return _fail("unknown")


func _trade(id: String) -> Dictionary:
	for t in Items.TRADES:
		if t["id"] == id:
			return t
	return {}


## Pays `n` raw fish, most plentiful kinds first.
func _pay_fish(pid: String, n: int) -> void:
	while n > 0:
		var all := raw_fish(pid)
		if all.is_empty():
			return
		all.sort_custom(func(x, y): return count(pid, x) > count(pid, y))
		_add(pid, all[0], -1)
		n -= 1


## Friendship with an animal (shared by the camp): {"hearts", "fed_day", "gift_day", "adopted"}.
func friend(animal: String) -> Dictionary:
	return register("friend@" + animal, "friend", {"hearts": 0, "fed_day": -1, "gift_day": -1, "adopted": false})


func chest_capacity(id: String) -> int:
	return CRATE_SLOTS if id.begins_with("crate") else CHEST_SLOTS


## True where a placed object stands or the map blocks building.
func cell_taken(cell: Vector2i) -> bool:
	for o in objects.values():
		if o["type"] == "placed":
			for c in o["cells"]:
				if int(c[0]) == cell.x and int(c[1]) == cell.y:
					return true
	return static_blocked.is_valid() and static_blocked.call(cell)


## After paying `needs`, does `result` still fit?
func _fits_after(pid: String, needs: Dictionary, result: String) -> bool:
	var inv := inventory(pid)
	if inv.has(result):
		return int(inv[result]) < STACK_MAX
	var freed := 0
	for k in needs.keys():
		if int(inv.get(k, 0)) == int(needs[k]):
			freed += 1
	return inv.size() - freed < Items.SATCHEL_SLOTS


func _add(pid: String, item: String, n: int) -> void:
	var inv: Dictionary = ensure_player(pid)["inv"]
	inv[item] = clampi(int(inv.get(item, 0)) + n, 0, STACK_MAX)
	if inv[item] == 0:
		inv.erase(item)
	inventory_changed.emit(pid)


func _set_flag(name: String) -> void:
	if not journal["flags"].get(name, false):
		journal["flags"][name] = true
		journal_changed.emit()


## Fires burn fuel as in-game time passes; once per in-game hour, things grow back.
## Only the authority simulates; guests receive results (M2).
func _on_clock_advanced(hours: float) -> void:
	if not GameState.is_authority():
		return
	for id in objects.keys():
		var o: Dictionary = objects[id]
		if o["type"] == "campfire" and o["lit"]:
			var before := float(o["fuel"])
			o["fuel"] = maxf(0.0, before - hours)
			if o["fuel"] <= 0.0:
				o["lit"] = false
				changed.emit(id)
			elif (before >= FIRE_EMBERS_BELOW) != (o["fuel"] >= FIRE_EMBERS_BELOW):
				changed.emit(id)
	var now := Clock.total_hours()
	if int(now) != _last_regrow_check:
		_last_regrow_check = int(now)
		regrow(now)


func regrow(now: float) -> void:
	for id in objects.keys():
		var o: Dictionary = objects[id]
		match o["type"]:
			"pickup":
				if o.get("taken", false) and now >= float(o.get("respawn_at", INF)):
					o["taken"] = false
					changed.emit(id)
			"tree":
				if o.get("felled", false) and now >= float(o.get("regrow_at", INF)):
					o["felled"] = false
					changed.emit(id)
			"harvest":
				if not o.get("ready", true) and now >= float(o.get("regrow_at", INF)):
					o["ready"] = true
					changed.emit(id)
	_grow_gardens()


## Garden beds watered on a day count one day of growth when that day is over. Stages: 0 seed,
## 1 sprout, 2 young, 3 ready (after Items.CROPS[crop]["days"] watered days).
func _grow_gardens() -> void:
	var from := int(meta.get("growth_day", Clock.day))
	if from >= Clock.day:
		meta["growth_day"] = maxi(from, Clock.day)
		return
	for id in objects.keys():
		var o: Dictionary = objects[id]
		if o["type"] != "placed" or o.get("crop", "") == "":
			continue
		var days: int = Items.CROPS[o["crop"]]["days"]
		var grown := int(o.get("grown", 0))
		for d in range(from, Clock.day):
			if int(o.get("watered_day", -1)) == d and grown < days:
				grown += 1
		o["grown"] = grown
		o["stage"] = 0 if grown == 0 else (3 if grown >= days else (2 if grown >= days - 1 else 1))
		changed.emit(id)
	meta["growth_day"] = Clock.day


func crop_stage(id: String) -> int:
	return int(get_object(id).get("stage", 0))


func fire_state(id: String) -> String:
	var o := get_object(id)
	if o.is_empty() or not o.get("lit", false):
		return "out"
	return "embers" if float(o["fuel"]) < FIRE_EMBERS_BELOW else "burning"


func to_dict() -> Dictionary:
	return {"objects": objects.duplicate(true), "players": players.duplicate(true), "journal": journal.duplicate(true),
		"meta": meta.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	objects = d.get("objects", {}).duplicate(true)
	players = d.get("players", {}).duplicate(true)
	journal = d.get("journal", {}).duplicate(true)
	var empty := _empty_journal()
	for k in empty.keys():
		if not journal.has(k):
			journal[k] = empty[k]
	meta = d.get("meta", {"seed": 1}).duplicate(true)


func _ok(extra: Dictionary = {}) -> Dictionary:
	var r := {"ok": true, "reason": ""}
	r.merge(extra)
	return r


func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
