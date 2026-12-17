class_name CosyPanel
extends PanelContainer
## Base for the centred game panels (satchel, chest, campfire, journal, map): opens over the game,
## pauses the camper's controls (the HUD does that), closes with Esc / E / its own key.
## Refreshes itself whenever the world or a satchel changes.

signal closed

var camper: Camper
var toggle_action := ""   # the key that opened it closes it too (e.g. "satchel")
var _focus_after := 0.0


func _ready() -> void:
	visible = false
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	WorldState.inventory_changed.connect(func(_p): if visible: refresh())
	WorldState.changed.connect(func(_id): if visible: refresh())
	WorldState.journal_changed.connect(func(): if visible: refresh())


func open(c: Camper) -> void:
	camper = c
	visible = true
	refresh()
	_focus_after = 0.12   # let the key that opened us be released first


func close() -> void:
	if not visible:
		return
	visible = false
	AudioService.play("ui_tick", -10.0)
	closed.emit()


func refresh() -> void:
	pass


## The control that gets keyboard / gamepad focus when the panel opens.
func first_focus() -> Control:
	return null


func _process(delta: float) -> void:
	if _focus_after > 0.0:
		_focus_after -= delta
		if _focus_after <= 0.0:
			var f := first_focus()
			if f and f.is_visible_in_tree():
				f.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("cancel") or event.is_action_pressed("interact") \
			or (toggle_action != "" and event.is_action_pressed(toggle_action)):
		get_viewport().set_input_as_handled()
		close()


## Removes all children of a container (rebuilding lists).
static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func title(text: String) -> Label:
	var l := UiKit.label(text, 13, UiKit.ACCENT)
	return l


static func small(text: String, color: Color = UiKit.INK_DIM) -> Label:
	var l := UiKit.label(text, 9, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func rich(bbcode: String, width: float = 0.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = bbcode
	r.add_theme_font_size_override("normal_font_size", 9)
	r.add_theme_color_override("default_color", UiKit.INK)
	if width > 0.0:
		r.custom_minimum_size = Vector2(width, 0)
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func needs_text(pid: String, needs: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k in needs.keys():
		var have := WorldState.count(pid, k) if k != "fish" else WorldState.raw_fish_count(pid)
		var ok := have >= int(needs[k])
		var name := "fish" if k == "fish" else Items.item_name(k).to_lower()
		parts.append("[color=%s]%d %s[/color]" % ["#a8d890" if ok else "#e89a86", int(needs[k]), name])
	return "  ·  ".join(parts)
