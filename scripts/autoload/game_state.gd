extends Node
## Input actions, command-line debug options and the session mode (solo now; host / guest in M2).
##
## Debug options (after `--` on the Godot command line):
##   --time=20.5      start at this hour
##   --skip-title     start playing at once (no title screen)
##   --lit            the campfire starts lit
##   --pos=X,Y        spawn the camper at this tile
##   --guest          show a second (idle) camper next to the first, to preview co-op
##   --speed=N        clock speed multiplier

enum Mode { SOLO, HOST, GUEST }

var mode := Mode.SOLO
var local_pid := "p1"
var args: Dictionary = {}


func _ready() -> void:
	_register_inputs()
	for a in OS.get_cmdline_user_args():
		var s := str(a).trim_prefix("--")
		var eq := s.find("=")
		if eq >= 0:
			args[s.substr(0, eq)] = s.substr(eq + 1)
		else:
			args[s] = true


func arg(name: String, default: Variant = null) -> Variant:
	return args.get(name, default)


func is_authority() -> bool:
	return mode != Mode.GUEST


func _register_inputs() -> void:
	_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_action("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_action("interact", [KEY_E, KEY_SPACE], [JOY_BUTTON_A], [])
	_action("cancel", [KEY_ESCAPE], [JOY_BUTTON_B], [])
	_action("satchel", [KEY_TAB, KEY_I], [JOY_BUTTON_Y], [])
	_action("journal", [KEY_J], [JOY_BUTTON_BACK], [])
	_action("map", [KEY_M], [JOY_BUTTON_X], [])
	_action("sneak", [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK], [])
	_action("guide", [KEY_H, KEY_F1], [JOY_BUTTON_START], [])


func _action(name: String, keys: Array, buttons: Array, axes: Array) -> void:
	if InputMap.has_action(name):
		return
	InputMap.add_action(name, 0.25)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(name, e)
	for ax in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = ax[0]
		e.axis_value = ax[1]
		InputMap.action_add_event(name, e)
