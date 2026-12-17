extends Node
## One camp save in user:// (IndexedDB on the Web): the clock, the whole world (WorldState: objects,
## satchels, tools, buffs, journal) and the local camper (position, explored map). Written when you
## sleep, every 90 seconds while playing, and when the window or browser tab loses focus.
## In co-op (M2) only the host saves the world.

const VERSION := 2   # 2: the big map (older camps start fresh)
const AUTOSAVE_SECONDS := 90.0

var save_path := "user://lantern_lake_save.json"
var enabled := true          # tests switch this off
var playing := false         # set by the level once the title is gone
var local_data: Dictionary = {}   # loaded "local" block (camper position, fog)
var _t := 0.0
var _js_hidden: JavaScriptObject   # kept alive: the browser calls it when the tab is hidden
## Set by the level: returns the local block to save ({"pos": [x, y], "fog": String}).
var collect_local: Callable


func _ready() -> void:
	# Browsers rarely send a close notification; save when the tab is hidden or the page goes away.
	# (Godot syncs user:// to IndexedDB on the next frame after the file is closed.)
	if OS.has_feature("web"):
		_js_hidden = JavaScriptBridge.create_callback(_on_page_hidden)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _js_hidden)
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", _js_hidden)


func _on_page_hidden(_args: Array) -> void:
	if playing and enabled:
		save()


func _process(delta: float) -> void:
	if not playing or not enabled:
		return
	_t += delta
	if _t >= AUTOSAVE_SECONDS:
		_t = 0.0
		save()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED,
			NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if playing and enabled:
			save()


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save() -> bool:
	if not GameState.is_authority():
		return false
	var data := {
		"version": VERSION,
		"clock": {"day": Clock.day, "hour": Clock.hour},
		"world": WorldState.to_dict(),
		"local": collect_local.call() if collect_local.is_valid() else local_data,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("SaveService: cannot write %s" % save_path)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	_t = 0.0
	return true


## Loads the save into Clock and WorldState (before the map is built). False if there is none or
## it cannot be read (then the camp starts fresh and the broken file is kept as .bak).
func load_into_world() -> bool:
	local_data = {}
	if not has_save():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary or int(parsed.get("version", 0)) < VERSION:
		DirAccess.rename_absolute(save_path, save_path + ".bak")
		return false
	WorldState.from_dict(parsed.get("world", {}))
	var c: Dictionary = parsed.get("clock", {})
	Clock.day = int(c.get("day", 1))
	Clock.hour = float(c.get("hour", Clock.START_HOUR))
	local_data = parsed.get("local", {})
	return true


func erase() -> void:
	if has_save():
		DirAccess.remove_absolute(save_path)
	local_data = {}
