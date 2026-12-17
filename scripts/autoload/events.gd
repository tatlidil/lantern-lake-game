extends Node
## The camp's calendar: which special things happen today, picked from the camp's seed and the day
## number (so in co-op both games agree without sending anything).
##   meteors   shooting stars on some nights (always the second night), 21:30-02:30
##   aurora    the northern lights, rare nights from day 4, 22:00-03:00
##   fog       morning mist on the lake (mist fish bite), 04:30-09:30
##   merchant  the travelling merchant at the dock, every 4th day from day 3, 08:00-19:00
##   derby     the lake derby, every 5th day, Items.DERBY_START-DERBY_END
## `started` / `ended` fire when one begins or stops while the camp is running.

signal started(event_name: String)
signal ended(event_name: String)

const NAMES := ["meteors", "aurora", "fog", "merchant", "derby"]
const TITLES := {"meteors": "Shooting stars tonight", "aurora": "Northern lights", "fog": "Mist on the lake",
	"merchant": "A traveller at the dock", "derby": "Lake Derby today"}

var running := true
var _active: Dictionary = {}


func _process(_delta: float) -> void:
	if running:
		update()


## Emits started / ended for changes since the last call.
func update() -> void:
	for n in NAMES:
		var on := is_active(n)
		if on != _active.get(n, false):
			_active[n] = on
			if on:
				started.emit(n)
			else:
				ended.emit(n)


## Forgets what was running (a new or loaded camp): the next update announces what is on now.
func reset() -> void:
	_active.clear()


func _roll(day: int, k: int) -> float:
	var h := hash([int(WorldState.meta.get("seed", 1)), day, k])
	return float(h & 0xFFFF) / 65535.0


## Events on a given day (nights belong to the evening's day).
func rolls(day: int) -> Dictionary:
	var meteors := day == 2 or (day >= 3 and _roll(day, 1) < 0.2)
	var r := {
		"meteors": meteors,
		"aurora": day >= 4 and not meteors and _roll(day, 2) < 0.1,
		"fog": day >= 2 and _roll(day, 3) < 0.3,
		"merchant": day % 4 == 3,
		"derby": day % 5 == 0,
	}
	var forced = GameState.arg("force")   # debug: --force=aurora,fog (captures)
	if forced is String:
		for n in forced.split(","):
			r[n] = true
	return r


## The day whose evening the current night belongs to.
func night_day() -> int:
	return Clock.day - 1 if Clock.hour < 12.0 else Clock.day


func is_active(event_name: String) -> bool:
	var h := Clock.hour
	match event_name:
		"meteors":
			return (h >= 21.5 or h < 2.5) and night_day() >= 1 and rolls(night_day())["meteors"]
		"aurora":
			return (h >= 22.0 or h < 3.0) and night_day() >= 1 and rolls(night_day())["aurora"]
		"fog":
			return h >= 4.5 and h < 9.5 and rolls(Clock.day)["fog"]
		"merchant":
			return h >= 8.0 and h < 19.0 and rolls(Clock.day)["merchant"]
		"derby":
			return h >= Items.DERBY_START and h < Items.DERBY_END and rolls(Clock.day)["derby"]
	return false


## 0..1 thickness of the morning mist (rolls in, thickest at dawn, burns off by 9:30).
func fog_amount() -> float:
	if not is_active("fog"):
		return 0.0
	var h := Clock.hour
	return clampf(minf((h - 4.5) / 1.0, (9.5 - h) / 2.0), 0.0, 1.0)


## 0..1 strength of the northern lights (fades in and out).
func aurora_amount() -> float:
	if not is_active("aurora"):
		return 0.0
	var h := Clock.hour if Clock.hour >= 12.0 else Clock.hour + 24.0
	return clampf(minf((h - 22.0) / 0.8, (27.0 - h) / 0.8), 0.0, 1.0)


## The merchant's offers on a day: marshmallows, one kind of seeds and two others.
func trades_on(day: int) -> Array:
	var seeds: Array = []
	var rest: Array = []
	for t in Items.TRADES:
		if t["id"].begins_with("seed_"):
			seeds.append(t["id"])
		elif t["id"] != "marshmallows":
			rest.append(t["id"])
	var key := func(id): return hash([day, id, WorldState.meta.get("seed", 1)])
	rest.sort_custom(func(a, b): return key.call(a) < key.call(b))
	return ["marshmallows", seeds[(day / 4) % seeds.size()]] + rest.slice(0, 2)


## What's on today and tonight, for the notice board and the HUD.
func today_lines() -> PackedStringArray:
	var r := rolls(Clock.day)
	var out: PackedStringArray = []
	if r["derby"]:
		out.append("Lake Derby today, %d:00 to %d:00. Biggest fish wins a cup." % [int(Items.DERBY_START), int(Items.DERBY_END)])
	if r["merchant"]:
		out.append("A traveller's canoe is due at the dock (8:00 to 19:00).")
	if r["fog"] and Clock.hour < 9.5:
		out.append("Mist on the lake this morning. Strange fish stir in it.")
	if r["meteors"]:
		out.append("Clear skies tonight. Watch for shooting stars.")
	return out
