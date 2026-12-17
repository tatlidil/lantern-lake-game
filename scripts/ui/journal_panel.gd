class_name JournalPanel
extends CosyPanel
## The caretaker's journal (J), shared by everyone at the camp: the five lanterns with their goals,
## and the fish book (best size, how many, where to look).

var _page := "lanterns"
var _content: VBoxContainer
var _tab_l: Button
var _tab_f: Button
var _tab_m: Button


func _ready() -> void:
	super()
	toggle_action = "journal"
	offset_left = -220
	offset_right = 220
	offset_top = -135
	offset_bottom = 135
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.PAPER, Color(0.55, 0.4, 0.26), 3))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	var t := UiKit.label("Journal", 13, UiKit.PAPER_INK)
	t.add_theme_constant_override("outline_size", 0)
	tabs.add_child(t)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spacer)
	_tab_l = Button.new()
	_tab_l.text = "Lanterns"
	_tab_l.pressed.connect(func(): _show("lanterns"))
	tabs.add_child(_tab_l)
	_tab_f = Button.new()
	_tab_f.text = "Fish"
	_tab_f.pressed.connect(func(): _show("fish"))
	tabs.add_child(_tab_f)
	_tab_m = Button.new()
	_tab_m.text = "Moments"
	_tab_m.pressed.connect(func(): _show("moments"))
	tabs.add_child(_tab_m)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	box.add_child(_content)


func first_focus() -> Control:
	return {"lanterns": _tab_l, "fish": _tab_f, "moments": _tab_m}.get(_page, _tab_l)


func _show(page: String) -> void:
	_page = page
	AudioService.play("page", -8.0)
	refresh()


func refresh() -> void:
	CosyPanel.clear(_content)
	if _page == "lanterns":
		_lanterns()
	elif _page == "moments":
		_moments()
	else:
		_fish()


func _ink(text: String, size: int = 10) -> Label:
	var l := UiKit.label(text, size, UiKit.PAPER_INK)
	l.add_theme_constant_override("outline_size", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _lanterns() -> void:
	var lit := {}
	for o in WorldState.objects.values():
		if o["type"] == "lantern":
			lit[o.get("name", "")] = o.get("lit", false)
	var b := ""
	for name in Items.LANTERN_ORDER:
		var l: Dictionary = Items.LANTERNS[name]
		var status := ""
		if lit.get(name, false):
			status = "[color=#8a5a10]glowing again[/color]"
		elif WorldState.lantern_ready(name):
			status = "[color=#2e6a2a]ready: go and light it![/color]"
		elif l["tasks"].is_empty():
			status = "[color=#8a7a66]notes missing[/color]"
		b += "[b]%s[/b]  ·  %s\n[i]%s[/i]\n" % [l["name"], status, l["story"]]
		for t in l["tasks"]:
			var done := WorldState.flag(t[0])
			b += ("   [color=#2e6a2a]•[/color] [s]%s[/s]\n" if done else "   [color=#8a7a66]•[/color] %s\n") % t[1]
		b += "\n"
	var r := CosyPanel.rich(b, 400)
	r.add_theme_color_override("default_color", UiKit.PAPER_INK)
	_content.add_child(r)


func _fish() -> void:
	var known: Dictionary = WorldState.journal.get("fish", {})
	_content.add_child(_ink("%d of %d kinds caught" % [known.size(), Items.FISH.size()], 10))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_content.add_child(grid)
	for id in Items.FISH.keys():
		var f: Dictionary = Items.FISH[id]
		var card := VBoxContainer.new()
		card.custom_minimum_size = Vector2(78, 0)
		var ic := TextureRect.new()
		ic.texture = PixelArt.tex("fish_%s.png" % id)
		ic.custom_minimum_size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var rec: Dictionary = known.get(id, {})
		if rec.is_empty():
			ic.modulate = Color(0.15, 0.12, 0.1, 0.55)
		card.add_child(ic)
		card.add_child(_ink(f["name"] if not rec.is_empty() else "???", 10))
		var info := "%s" % f["hint"]
		if not rec.is_empty():
			info = "best %d cm · caught %d\n%s" % [rec["best"], rec["count"], f["hint"]]
		var l := _ink(info, 8)
		l.add_theme_color_override("font_color", Color(0.42, 0.32, 0.24))
		card.add_child(l)
		grid.add_child(card)


func _moments() -> void:
	var m := func(k: String) -> int: return int(WorldState.journal["moments"].get(k, 0))
	var b := ""
	b += "[b]Around the fire[/b]\n"
	b += "   Marshmallows: %d golden · %d toasted · %d charred\n" % [m.call("golden_mallows"), m.call("toasted_mallows"), m.call("charred_mallows")]
	b += "   Firewood split: %d\n\n" % m.call("firewood")
	b += "[b]Under the sky[/b]\n"
	b += "   Wishes made: %d · Shooting-star nights: %d\n" % [m.call("wishes"), m.call("meteors")]
	b += "   Northern lights seen: %d · Misty mornings: %d\n\n" % [m.call("aurora"), m.call("fog")]
	b += "[b]Lake Derby[/b]\n   Cups: %d gold · %d silver · %d bronze\n\n" % [m.call("trophy_gold"), m.call("trophy_silver"), m.call("trophy_bronze")]
	b += "[b]The Traveller[/b]\n   Visits: %d · Trades: %d\n\n" % [m.call("merchant"), m.call("trades")]
	var stories: Array = WorldState.journal.get("stories", [])
	b += "[b]Stories told: %d[/b]\n" % stories.size()
	if not stories.is_empty():
		var last: Dictionary = stories[-1]
		b += "   [i]%s[/i] (day %d)\n   %s\n" % [last["title"], int(last["day"]), last["text"]]
		for i in range(stories.size() - 2, maxi(-1, stories.size() - 5), -1):
			b += "   · %s (day %d)\n" % [stories[i]["title"], int(stories[i]["day"])]
	var r := CosyPanel.rich(b, 400)
	r.add_theme_color_override("default_color", UiKit.PAPER_INK)
	_content.add_child(r)
