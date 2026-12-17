extends Node
## Time of day. One in-game day lasts DAY_SECONDS real seconds (14 minutes). The host's clock is the
## truth in co-op (guests will receive it in M2). `advanced` carries the in-game hours that passed,
## so systems like campfire fuel can follow it, including skips (sleeping).

signal advanced(hours: float)
signal phase_changed(phase: String)

const DAY_SECONDS := 840.0
const START_HOUR := 17.0

var day := 1
var hour := START_HOUR
var speed := 1.0
var running := true
var _phase := ""


func _ready() -> void:
	reset()


func reset(start_hour: float = START_HOUR) -> void:
	day = 1
	hour = start_hour
	speed = float(GameState.arg("speed", 1.0))
	_phase = phase()


func _process(delta: float) -> void:
	if running:
		advance(delta * 24.0 / DAY_SECONDS * speed)


## Moves the clock forward by `hours` (wraps into the next day).
func advance(hours: float) -> void:
	if hours <= 0.0:
		return
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
		day += 1
	advanced.emit(hours)
	var p := phase()
	if p != _phase:
		_phase = p
		phase_changed.emit(p)


## Skips forward to the next time the clock shows `target` (e.g. 6.5 after sleeping).
func skip_to(target: float) -> void:
	var dh := fposmod(target - hour, 24.0)
	advance(dh if dh > 0.001 else 24.0)


## "night" (21-5), "dawn" (5-7), "day" (7-17), "dusk" (17-21).
func phase(h: float = -1.0) -> String:
	var x := hour if h < 0.0 else h
	if x < 5.0 or x >= 21.0:
		return "night"
	if x < 7.0:
		return "dawn"
	if x < 17.0:
		return "day"
	return "dusk"


## 0 in full daylight, 1 in the dark of night (smooth through dawn and dusk).
func darkness(h: float = -1.0) -> float:
	var x := hour if h < 0.0 else h
	if x >= 7.5 and x <= 17.5:
		return 0.0
	if x > 17.5 and x < 21.5:
		return smoothstep(17.5, 21.5, x)
	if x >= 4.5 and x < 7.5:
		return 1.0 - smoothstep(4.5, 7.5, x)
	return 1.0


## Hours since the start of day 1 (for regrowth, respawns and buffs).
func total_hours() -> float:
	return (day - 1) * 24.0 + hour


func time_text() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0) / 10 * 10
	return "%02d:%02d" % [h, m]
