class_name Hud
extends CanvasLayer
## In-game overlay: clock and buffs (top left), minimap with key hints (top right), the interaction
## prompt and toasts (bottom), and the panels: satchel + crafting (Tab), journal (J), map (M), chest,
## campfire, the notice-board note, the reeling game and the catch card. While a panel is open the
## camper stands still. Kept small and soft so the camp stays the picture.

signal place_requested(item: String)

var camper: Camper
var map_data: CampMapData
var satchel: SatchelPanel
var chest: ChestPanel
var campfire: CampfirePanel
var journal: JournalPanel
var map_panel: MapPanel
var catch_card: CatchCard
var reel: ReelGame
var roast: RoastGame
var split: SplitGame
var story: StoryPanel
var merchant: MerchantPanel
var kitchen: KitchenPanel
var guide: GuidePanel
var tea: TeaGame
var energy_bar: EnergyBar
var _split_target: Node
var _root: Control
var _clock: Label
var _sky_icon: Control
var _buffs: Label
var _events: Label
var _mini: MapView
var _prompt: PanelContainer
var _prompt_label: Label
var _toast: Label
var _toast_t := 0.0
var _note: PanelContainer
var _note_label: Label
var _fade: ColorRect


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.theme = UiKit.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var top_left := VBoxContainer.new()
	top_left.position = Vector2(8, 8)
	top_left.add_theme_constant_override("separation", 3)
	_root.add_child(top_left)
	var clock_panel := PanelContainer.new()
	clock_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_left.add_child(clock_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	clock_panel.add_child(row)
	_sky_icon = SkyIcon.new()
	_sky_icon.custom_minimum_size = Vector2(12, 12)
	_sky_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_sky_icon)
	_clock = UiKit.label("Day 1  17:00", 11)
	row.add_child(_clock)
	energy_bar = EnergyBar.new()
	energy_bar.custom_minimum_size = Vector2(96, 9)
	energy_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_left.add_child(energy_bar)
	_buffs = UiKit.label("", 9, Color(0.75, 0.92, 0.65))
	top_left.add_child(_buffs)
	_events = UiKit.label("", 9, Color(0.98, 0.82, 0.55))
	top_left.add_child(_events)

	var mini_panel := PanelContainer.new()
	mini_panel.anchor_left = 1.0
	mini_panel.anchor_right = 1.0
	mini_panel.offset_left = -112
	mini_panel.offset_right = -8
	mini_panel.offset_top = 8
	var ms := UiKit.panel_style()
	ms.set_content_margin_all(3)
	mini_panel.add_theme_stylebox_override("panel", ms)
	_root.add_child(mini_panel)
	var mini_box := VBoxContainer.new()
	mini_box.add_theme_constant_override("separation", 2)
	mini_panel.add_child(mini_box)
	_mini = MapView.new()
	_mini.custom_minimum_size = Vector2(98, 60)
	_mini.clip_contents = true
	mini_box.add_child(_mini)
	var keys := UiKit.label("Tab satchel · J journal · M map · H guide", 7, UiKit.INK_DIM)
	keys.add_theme_constant_override("outline_size", 2)
	keys.custom_minimum_size = Vector2(98, 0)
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mini_box.add_child(keys)

	_prompt = PanelContainer.new()
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.offset_bottom = -12
	_root.add_child(_prompt)
	_prompt_label = UiKit.label("", 11)
	_prompt.add_child(_prompt_label)

	_toast = UiKit.label("", 11, UiKit.ACCENT)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 1.0
	_toast.anchor_bottom = 1.0
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_top = -62
	_toast.offset_bottom = -44
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_toast)

	reel = ReelGame.new()
	_root.add_child(reel)
	roast = RoastGame.new()
	_root.add_child(roast)
	split = SplitGame.new()
	_root.add_child(split)
	tea = TeaGame.new()
	_root.add_child(tea)
	satchel = SatchelPanel.new()
	satchel.place_requested.connect(func(item): place_requested.emit(item))
	chest = ChestPanel.new()
	campfire = CampfirePanel.new()
	journal = JournalPanel.new()
	map_panel = MapPanel.new()
	catch_card = CatchCard.new()
	story = StoryPanel.new()
	merchant = MerchantPanel.new()
	kitchen = KitchenPanel.new()
	guide = GuidePanel.new()
	for p in [satchel, chest, campfire, journal, map_panel, catch_card, story, merchant, kitchen, guide]:
		_root.add_child(p)
	campfire.game_requested.connect(_on_fire_game)

	_note = PanelContainer.new()
	_note.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.PAPER, Color(0.55, 0.4, 0.26), 3))
	_note.anchor_left = 0.5
	_note.anchor_right = 0.5
	_note.anchor_top = 0.5
	_note.anchor_bottom = 0.5
	_note.offset_left = -160
	_note.offset_right = 160
	_note.offset_top = -140
	_note.offset_bottom = 140
	_note.visible = false
	_root.add_child(_note)
	var note_box := VBoxContainer.new()
	_note.add_child(note_box)
	_note_label = UiKit.label("", 10, UiKit.PAPER_INK)
	_note_label.add_theme_constant_override("outline_size", 0)
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note_box.add_child(_note_label)
	var hint := UiKit.label("[E] close", 9, Color(0.45, 0.33, 0.24))
	hint.add_theme_constant_override("outline_size", 0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note_box.add_child(hint)

	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.03, 0.06, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func bind(c: Camper, data: CampMapData) -> void:
	camper = c
	map_data = data
	_mini.data = data
	_mini.camper = c
	map_panel.view.data = data
	map_panel.view.camper = c
	camper.toast.connect(show_toast)
	camper.notice.connect(show_note)
	camper.panel_requested.connect(open_panel)
	camper.fishing.reel_started.connect(func(_item, diff):
		reel.bonus_width = 10.0 if WorldState.has_tool(camper.pid, "fine_line") else 0.0
		reel.start(diff))
	roast.finished.connect(_on_roasted)
	split.finished.connect(_on_split)
	tea.finished.connect(_on_brewed)
	energy_bar.pid = camper.pid
	reel.finished.connect(func(ok): camper.fishing.reel_result(ok))
	camper.fishing.caught.connect(func(item, size, r): catch_card.show_catch(camper, item, size, r))
	camper.fishing.escaped.connect(func(reason):
		show_toast("Too slow, it slipped away" if reason == "too_slow" else "It got away... next time"))


func modal_open() -> bool:
	if _note.visible or reel.visible or roast.visible or split.visible or tea.visible:
		return true
	for p in [satchel, chest, campfire, journal, map_panel, catch_card, story, merchant, kitchen, guide]:
		if p.visible:
			return true
	return false


func open_panel(name: String, target: Node = null) -> void:
	if camper == null or modal_open():
		return
	if camper.fishing.busy():
		camper.fishing.reel_in()
	match name:
		"satchel", "craft":
			satchel.open(camper)
		"chest":
			chest.open_chest(camper, target)
		"campfire":
			campfire.open_fire(camper, target)
		"journal":
			journal.open(camper)
		"map":
			map_panel.open(camper)
		"guide":
			guide.open(camper)
		"merchant":
			merchant.open_shop(camper)
		"split":
			_split_target = target
			split.start()
		"pot", "garden":
			kitchen.open_for(camper, name, target)
	AudioService.play("page" if name in ["journal", "map", "guide"] else "ui_tick", -8.0)


func _on_fire_game(game: String) -> void:
	campfire.close()
	if game == "roast":
		roast.start()
	elif game == "story":
		story.begin(camper, Events.night_day())
	elif game.begins_with("tea:"):
		tea.start(game.trim_prefix("tea:"))


func _on_brewed(recipe: String, perfect: bool) -> void:
	var r := WorldState.request({"do": "brew", "recipe": recipe, "perfect": perfect,
		"fire_ok": campfire.fire != null and campfire.fire.state() != "out", "pid": camper.pid})
	if r["ok"]:
		AudioService.play("catch" if perfect else "pop", -8.0)
		show_toast(("A perfect brew: two cups of " if perfect else "A cup of ") + Items.item_name(r["item"]).to_lower())
	else:
		show_toast("The tea didn't work out.")


func _on_roasted(result: String) -> void:
	var r := WorldState.request({"do": "roast", "result": result, "pid": camper.pid})
	if not r["ok"]:
		show_toast("Your satchel is full")
		return
	match result:
		"golden_marshmallow":
			AudioService.play("catch", -8.0)
			show_toast("Golden brown. Perfect! (eat it to feel lucky)")
		"toasted_marshmallow":
			AudioService.play("pop", -6.0)
			show_toast("Nicely toasted.")
		_:
			AudioService.play("pop", -6.0, 0.8)
			show_toast("Charcoal on the outside. A classic.")


func _on_split(hits: int) -> void:
	var r := WorldState.request({"do": "split", "hits": hits, "pid": camper.pid})
	if r["ok"]:
		show_toast("+%d firewood" % r["n"])
	elif r["reason"] == "tired":
		camper.tired()


func show_toast(text: String) -> void:
	_toast.text = text
	_toast_t = 3.2


func show_note(text: String) -> void:
	_note_label.text = text
	_note.visible = true


func note_open() -> bool:
	return _note.visible


func _unhandled_input(event: InputEvent) -> void:
	if _note.visible and (event.is_action_pressed("interact") or event.is_action_pressed("cancel")):
		get_viewport().set_input_as_handled()
		_note.visible = false
		AudioService.play("ui_tick", -8.0)
		return
	if camper == null or modal_open() or not camper.controls_enabled or not visible:
		return
	for a in ["satchel", "journal", "map", "guide"]:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			open_panel(a)
			return


## Fades the screen to dark and back (sleeping). `mid` runs at full dark.
func fade_through(mid: Callable, hold: float = 0.8) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.2)
	tw.tween_callback(mid)
	tw.tween_interval(hold)
	tw.tween_property(_fade, "color:a", 0.0, 1.6)


func _process(delta: float) -> void:
	_clock.text = "Day %d  %s" % [Clock.day, Clock.time_text()]
	_sky_icon.queue_redraw()
	if camper == null:
		return
	camper.ui_blocked = modal_open()
	_slow_t -= delta
	if _slow_t <= 0.0:
		_slow_t = 0.25
		_update_slow()
	var p := ""
	if camper.controls_enabled and not camper.ui_blocked:
		var t := camper.prompt_text()
		if t != "":
			p = "[E] " + t
	_prompt.visible = p != ""
	_prompt_label.text = p
	_toast.visible = not (reel.visible or roast.visible or split.visible or tea.visible)
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t / 0.6, 0.0, 1.0)
	else:
		_toast.text = ""


var _slow_t := 0.0


## Buffs and events change slowly: refreshed four times a second.
func _update_slow() -> void:
	var buffs: PackedStringArray = []
	for b in Items.BUFFS.keys():
		var until := float(WorldState.ensure_player(camper.pid)["buffs"].get(b, -1.0))
		var left := until - Clock.total_hours()
		if left > 0.0:
			buffs.append("%s · %dh" % [Items.BUFFS[b]["name"], ceili(left)])
	_buffs.text = "\n".join(buffs)
	_events.text = event_text()


## What's going on right now (derby standing, shooting stars, the traveller...).
func event_text() -> String:
	var out: PackedStringArray = []
	if Events.is_active("derby"):
		var d: Dictionary = WorldState.journal["derby"].get(str(Clock.day), {})
		var best := "no catch yet" if d.is_empty() or int(d.get("best", 0)) == 0 else "best %d cm" % int(d["best"])
		out.append("Lake Derby · %s · until %d:00" % [best, int(Items.DERBY_END)])
	if Events.is_active("meteors"):
		out.append("Shooting stars · press E when one falls")
	if Events.is_active("aurora"):
		out.append("Northern lights")
	if Events.is_active("fog"):
		out.append("Mist on the lake · mist fish bite")
	if Events.is_active("merchant"):
		out.append("A traveller at the dock")
	return "\n".join(out)


## The energy bar under the clock: warm when full, it pales as you tire.
class EnergyBar:
	extends Control

	var pid := ""

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if pid == "":
			return
		var e := WorldState.energy(pid) / Items.ENERGY_MAX
		var w := size.x - 14.0
		draw_rect(Rect2(Vector2(0, 0), size), Color(0.12, 0.08, 0.06, 0.85))
		draw_rect(Rect2(Vector2(0, 0), size), UiKit.EDGE, false, 1.0)
		# a little lightning leaf icon
		draw_rect(Rect2(Vector2(3, 2), Vector2(2, 5)), Color(1.0, 0.82, 0.35))
		draw_rect(Rect2(Vector2(5, 3), Vector2(2, 2)), Color(1.0, 0.82, 0.35))
		var col := Color(0.98, 0.72, 0.36).lerp(Color(0.9, 0.4, 0.3), clampf(1.0 - e * 1.8, 0.0, 1.0))
		draw_rect(Rect2(Vector2(11, 2), Vector2(w * e, size.y - 4)), col)


## Little sun (day) or moon (night) next to the clock.
class SkyIcon:
	extends Control

	func _draw() -> void:
		var c := size * 0.5
		if Clock.darkness() > 0.5:
			draw_circle(c, 5.0, Color(0.95, 0.93, 0.8))
			draw_circle(c + Vector2(2.5, -1.5), 4.2, Color(0.15, 0.1, 0.08))
		else:
			draw_circle(c, 3.5, Color(1.0, 0.82, 0.35))
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0)
				draw_line(c + d * 4.6, c + d * 6.0, Color(1.0, 0.82, 0.35), 1.0)


## The full map (M).
class MapPanel:
	extends CosyPanel

	var view: MapView

	func _ready() -> void:
		super()
		toggle_action = "map"
		offset_left = -160
		offset_right = 160
		offset_top = -122
		offset_bottom = 122
		var box := VBoxContainer.new()
		add_child(box)
		box.add_child(CosyPanel.title("Lantern Lake"))
		view = MapView.new()
		view.mini = false
		view.custom_minimum_size = Vector2(296, 200)
		box.add_child(view)
		box.add_child(CosyPanel.small("orange: campfire  ·  yellow: lanterns  ·  brown: chests, beds, workbench"))
