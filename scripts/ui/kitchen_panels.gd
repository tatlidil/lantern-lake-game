class_name KitchenPanel
extends CosyPanel
## Small list panels for the kitchen and the garden:
##   "pot"     the cooking pot's recipes (stews, soups, jam)
##   "garden"  which seeds to plant in a garden bed
## Each row shows what it needs (green when you have it) and does it in one press.

var mode := "pot"
var target: CampObject
var _title: Label
var _hint: Label
var _list: VBoxContainer


func _ready() -> void:
	super()
	offset_left = -150
	offset_right = 150
	offset_top = -90
	offset_bottom = 40
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	_title = CosyPanel.title("")
	box.add_child(_title)
	_hint = CosyPanel.small("")
	box.add_child(_hint)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	box.add_child(_list)


func open_for(c: Camper, which: String, obj: CampObject) -> void:
	mode = which
	target = obj
	open(c)


func first_focus() -> Control:
	for r in _list.get_children():
		for x in r.get_children():
			if x is Button and not x.disabled:
				return x
	return null


func refresh() -> void:
	if camper == null:
		return
	CosyPanel.clear(_list)
	if mode == "pot":
		_title.text = "Cooking pot"
		_hint.text = "Stews and soups fill you up and come with a little extra."
		for r in Items.POT_RECIPES:
			_row(Items.item_name(r["makes"]), "icon_%s.png" % r["makes"], CosyPanel.needs_text(camper.pid, r["needs"]),
				not WorldState.has_all(camper.pid, r["needs"]), _cook.bind(r["id"]))
	else:
		_title.text = "Garden bed"
		_hint.text = "Water it every day; it grows overnight."
		var any := false
		for k in ["potato", "carrot", "tomato"]:
			var seed_item: String = "seeds_" + k
			var n := WorldState.count(camper.pid, seed_item)
			if n > 0:
				any = true
			_row("%s  (%d)" % [Items.item_name(seed_item), n], "icon_%s.png" % seed_item,
				"%d days to grow" % Items.CROPS[k]["days"], n == 0, _plant.bind(seed_item))
		if not any:
			_list.add_child(CosyPanel.small("No seeds yet. The old crate at camp has some, and the traveller trades them."))


func _row(text: String, icon_file: String, info: String, disabled: bool, action: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var b := Button.new()
	b.text = text
	b.icon = PixelArt.tex(icon_file)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(150, 22)
	b.add_theme_font_size_override("font_size", 10)
	b.disabled = disabled
	b.pressed.connect(action)
	row.add_child(b)
	row.add_child(CosyPanel.rich(info, 130))
	_list.add_child(row)


func _cook(recipe: String) -> void:
	var r := WorldState.request({"do": "pot_cook", "recipe": recipe, "fire_ok": target.fire_near() != null, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("sizzle", -6.0, 0.8)
		camper.toast.emit("+1 %s" % Items.item_name(r["item"]).to_lower())
	else:
		AudioService.play("fail_soft", -8.0)
		camper.toast.emit({"full": "Your satchel is full", "no_fire": "The fire has gone out."}.get(r["reason"], "Something's missing."))


func _plant(seed_item: String) -> void:
	var r := WorldState.request({"do": "plant", "id": target.id, "seed": seed_item, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("place", -6.0)
		camper.toast.emit("Planted. Water it every day.")
		close()
	elif r["reason"] == "tired":
		camper.tired()
