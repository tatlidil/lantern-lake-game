class_name SatchelPanel
extends CosyPanel
## The satchel (Tab / I): 16 slots, the permanent tools, details of the chosen item with Eat / Place,
## and the crafting list next to it. Workbench recipes work when standing by a workbench.

signal place_requested(item: String)

const KIND_ORDER := {"resource": 0, "food": 1, "fish": 2, "placeable": 3, "junk": 4}

var selected := ""
var _grid: GridContainer
var _tools: HBoxContainer
var _info_name: Label
var _info_desc: Label
var _action: Button
var _recipes: VBoxContainer
var _station: Label
var _slots: Array[SlotButton] = []


func _ready() -> void:
	super()
	toggle_action = "satchel"
	offset_left = -225
	offset_right = 225
	offset_top = -128
	offset_bottom = 128
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	row.add_child(left)
	left.add_child(CosyPanel.title("Satchel"))
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 3)
	left.add_child(_grid)
	for i in Items.SATCHEL_SLOTS:
		var b := SlotButton.new()
		b.pressed.connect(_on_slot.bind(b))
		b.focus_entered.connect(_on_slot_focus.bind(b))
		_grid.add_child(b)
		_slots.append(b)
	_tools = HBoxContainer.new()
	_tools.add_theme_constant_override("separation", 4)
	left.add_child(_tools)
	_info_name = UiKit.label("", 11, UiKit.INK)
	left.add_child(_info_name)
	_info_desc = CosyPanel.small("")
	_info_desc.custom_minimum_size = Vector2(116, 0)
	left.add_child(_info_desc)
	_action = Button.new()
	_action.visible = false
	_action.pressed.connect(_on_action)
	left.add_child(_action)

	row.add_child(VSeparator.new())
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	right.custom_minimum_size = Vector2(250, 0)
	row.add_child(right)
	right.add_child(CosyPanel.title("Crafting"))
	_station = CosyPanel.small("")
	right.add_child(_station)
	_recipes = VBoxContainer.new()
	_recipes.add_theme_constant_override("separation", 3)
	right.add_child(_recipes)


func first_focus() -> Control:
	return _slots[0]


func refresh() -> void:
	if camper == null:
		return
	var inv := WorldState.inventory(camper.pid)
	var ids: Array = inv.keys()
	ids.sort_custom(func(a, b):
		var ka: int = KIND_ORDER.get(Items.item(a).get("kind", "resource"), 5)
		var kb: int = KIND_ORDER.get(Items.item(b).get("kind", "resource"), 5)
		return ka < kb or (ka == kb and str(a) < str(b)))
	for i in _slots.size():
		if i < ids.size():
			_slots[i].set_item(ids[i], int(inv[ids[i]]))
		else:
			_slots[i].set_item("", 0)
	if selected != "" and not inv.has(selected):
		selected = ""
	_show_info()
	CosyPanel.clear(_tools)
	var tl := UiKit.label("Tools:", 9, UiKit.INK_DIM)
	_tools.add_child(tl)
	var any := false
	for t in Items.TOOLS.keys():
		if WorldState.has_tool(camper.pid, t):
			var ic := TextureRect.new()
			ic.texture = Items.icon(t)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.custom_minimum_size = Vector2(16, 16)
			ic.tooltip_text = Items.TOOLS[t]["name"]
			_tools.add_child(ic)
			any = true
	if not any:
		tl.text = "Tools: none yet"
	_build_recipes()


func _build_recipes() -> void:
	CosyPanel.clear(_recipes)
	var near := near_workbench()
	_station.text = "You're at a workbench." if near else "Some things need a workbench nearby."
	for r in Items.RECIPES:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		var b := Button.new()
		b.icon = Items.icon(r["tool"] if r.has("tool") else r["item"])
		b.text = Items.recipe_name(r)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(118, 22)
		b.add_theme_font_size_override("font_size", 10)
		var owned: bool = r.has("tool") and WorldState.has_tool(camper.pid, r["tool"])
		var station_ok: bool = r["station"] == "" or near
		b.disabled = owned or not station_ok or not WorldState.has_all(camper.pid, r["needs"])
		b.pressed.connect(_craft.bind(r["id"]))
		line.add_child(b)
		var txt := "[color=#a8d890]owned[/color]" if owned else CosyPanel.needs_text(camper.pid, r["needs"])
		if not owned and not station_ok:
			txt += "\n[color=#c8b48e]at a workbench[/color]"
		line.add_child(CosyPanel.rich(txt, 124))
		_recipes.add_child(line)


func near_workbench() -> bool:
	if camper == null:
		return false
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is CampObject and n.kind == "workbench" and n.global_position.distance_to(camper.global_position) < 48.0:
			return true
	return false


func _craft(id: String) -> void:
	var r := WorldState.request({"do": "craft", "recipe": id, "station_ok": near_workbench(), "pid": camper.pid})
	if r["ok"]:
		AudioService.play("craft", -4.0)
		var rec := Items.recipe(id)
		camper.toast.emit("Made: %s" % Items.recipe_name(rec))
	else:
		AudioService.play("fail_soft", -8.0)
		if r["reason"] == "full":
			camper.toast.emit("Your satchel is full")


func _on_slot(b: SlotButton) -> void:
	selected = b.item
	AudioService.play("pop", -12.0)
	_show_info()


func _on_slot_focus(b: SlotButton) -> void:
	if b.item != "":
		selected = b.item
		_show_info()


func _show_info() -> void:
	_action.visible = false
	if selected == "":
		_info_name.text = ""
		_info_desc.text = "Pick something to look at it."
		return
	var it := Items.item(selected)
	_info_name.text = it["name"]
	var desc: String = it.get("desc", "")
	var kind: String = it.get("kind", "")
	if kind == "food":
		var buff: String = it.get("buff", "")
		if buff != "":
			desc = "%s for %d hours." % [Items.BUFFS[buff]["desc"], int(Items.BUFF_HOURS)]
		_action.text = "Eat"
		_action.visible = true
	elif kind == "placeable":
		desc = "Put it somewhere at your camp."
		_action.text = "Place"
		_action.visible = true
	_info_desc.text = desc


func _on_action() -> void:
	if selected == "":
		return
	var kind: String = Items.item(selected).get("kind", "")
	if kind == "food":
		var r := WorldState.request({"do": "eat", "item": selected, "pid": camper.pid})
		if r["ok"]:
			AudioService.play("eat", -4.0)
			var buff: String = r.get("buff", "")
			camper.toast.emit("Yum. " + (Items.BUFFS[buff]["name"] + "!" if buff != "" else "Sweet and tart."))
	elif kind == "placeable":
		var item := selected
		close()
		place_requested.emit(item)
