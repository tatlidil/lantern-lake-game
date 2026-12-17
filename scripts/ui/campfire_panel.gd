class_name CampfirePanel
extends CosyPanel
## Tending a lit campfire: how long it will burn, add a branch or firewood, cook (grill a fish, a
## mushroom skewer), roast a marshmallow and, after dark, tell a story. Food goes into the satchel;
## eat it from there for its buff.

## "roast", "story" or "tea:<recipe>": the HUD opens that mini-game.
signal game_requested(game: String)

var fire: Campfire
var _status: Label
var _list: VBoxContainer


func _ready() -> void:
	super()
	offset_left = -130
	offset_right = 130
	offset_top = -100
	offset_bottom = 100
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	add_child(box)
	box.add_child(CosyPanel.title("Campfire"))
	_status = CosyPanel.small("")
	box.add_child(_status)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	box.add_child(_list)
	box.add_child(CosyPanel.small("Sit on the log to warm up and listen to the fire."))


func open_fire(c: Camper, target: Campfire) -> void:
	fire = target
	open(c)


func first_focus() -> Control:
	return _list.get_child(0) if _list.get_child_count() > 0 else null


func refresh() -> void:
	if camper == null or fire == null:
		return
	if fire.state() == "out":
		close()
		return
	var h := fire.fuel_hours()
	_status.text = ("Glowing embers" if fire.state() == "embers" else "Burning nicely") + ", about %d hours of wood left." % ceili(h)
	var focus_i := -1
	for i in _list.get_child_count():
		if _list.get_child(i).has_focus():
			focus_i = i
	CosyPanel.clear(_list)
	var n := WorldState.count(camper.pid, "branch")
	var add := _button("Add a branch  (you have %d)" % n, "icon_branch.png")
	add.disabled = n == 0 or h > WorldState.FIRE_FUEL_MAX - WorldState.FIRE_FUEL_PER_BRANCH
	add.pressed.connect(func(): fire.add_branch(camper))
	var fw := WorldState.count(camper.pid, "firewood")
	if fw > 0:
		var addw := _button("Add firewood  (you have %d)" % fw, "icon_firewood.png")
		addw.disabled = h > WorldState.FIRE_FUEL_MAX - WorldState.FIRE_FUEL_PER_FIREWOOD
		addw.pressed.connect(func(): fire.add_branch(camper, "firewood"))
	var mm := WorldState.count(camper.pid, "marshmallow")
	var roast := _button("Roast a marshmallow  (%d)" % mm if mm > 0 else "Roast a marshmallow  (the traveller has some)", "icon_golden_marshmallow.png")
	roast.disabled = mm == 0
	roast.pressed.connect(func(): game_requested.emit("roast"))
	if story_time():
		var told: bool = WorldState.journal["moments"].has("story_night_%d" % Events.night_day())
		var st := _button("Tell a story" if not told else "You told a story tonight", "page_icon")
		st.disabled = told
		st.pressed.connect(func(): game_requested.emit("story"))
	if WorldState.has_tool(camper.pid, "kettle"):
		for t in Items.TEAS:
			var tb := _button("Brew %s  (%s)" % [Items.item_name(t["makes"]).to_lower(), _needs_plain(t["needs"])], "icon_%s.png" % t["makes"])
			tb.disabled = not WorldState.has_all(camper.pid, t["needs"])
			tb.pressed.connect(func(): game_requested.emit("tea:" + t["id"]))
	for c in Items.COOKING:
		if c["id"] in ["baked_potato", "baked_apple", "roasted_hazelnuts"] and WorldState.has_all(camper.pid, c["needs"]):
			var cb := _button("%s  (%s)" % [Items.item_name(c["makes"]), _needs_plain(c["needs"])], "icon_%s.png" % c["makes"].replace("roasted_hazelnuts", "baked_hazelnut"))
			cb.pressed.connect(_cook.bind(c["id"], ""))
	for f in WorldState.raw_fish(camper.pid):
		var b := _button("Grill a %s  (%d)" % [Items.item_name(f).to_lower(), WorldState.count(camper.pid, f)], f + ".png")
		b.pressed.connect(_cook.bind("grilled_fish", f))
	var sk := _button("Mushroom skewer  (2 mushrooms, 1 branch)", "icon_mushroom_skewer.png")
	sk.disabled = not WorldState.has_all(camper.pid, Items.cooking("mushroom_skewer")["needs"])
	sk.pressed.connect(_cook.bind("mushroom_skewer", ""))
	if WorldState.raw_fish(camper.pid).is_empty():
		_list.add_child(CosyPanel.small("Catch a fish to grill it here."))
	if focus_i >= 0 and focus_i < _list.get_child_count():
		var c := _list.get_child(focus_i)
		if c is Button:
			c.grab_focus.call_deferred()


static func _needs_plain(needs: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k in needs.keys():
		parts.append("%d %s" % [needs[k], Items.item_name(k).to_lower()])
	return ", ".join(parts)


## Stories are told after dark (19:00 to 03:00).
static func story_time() -> bool:
	return Clock.hour >= 19.0 or Clock.hour < 3.0


func _button(text: String, icon_file: String) -> Button:
	var b := Button.new()
	b.text = text
	if icon_file != "page_icon":
		b.icon = PixelArt.tex(icon_file)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 10)
	_list.add_child(b)
	return b


func _cook(recipe: String, fish: String) -> void:
	var r := WorldState.request({"do": "cook", "id": fire.id, "recipe": recipe, "fish": fish, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("sizzle", -4.0)
		camper.toast.emit("+1 %s" % Items.item_name(r["item"]).to_lower())
	else:
		AudioService.play("fail_soft", -8.0)
		if r["reason"] == "full":
			camper.toast.emit("Your satchel is full")
