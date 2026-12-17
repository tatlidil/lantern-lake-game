class_name ChestPanel
extends CosyPanel
## A chest next to the satchel: click a satchel slot to store that stack, a chest slot to take it.
## "Store matching" puts away everything the chest already holds (quick stack).

var chest: ChestObject
var _title: Label
var _mine: GridContainer
var _theirs: GridContainer
var _stack: Button


func _ready() -> void:
	super()
	offset_left = -200
	offset_right = 200
	offset_top = -110
	offset_bottom = 110
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var left := VBoxContainer.new()
	row.add_child(left)
	left.add_child(CosyPanel.title("Satchel"))
	_mine = _grid(4)
	left.add_child(_mine)
	left.add_child(CosyPanel.small("Click to store"))
	var right := VBoxContainer.new()
	row.add_child(right)
	_title = CosyPanel.title("Chest")
	right.add_child(_title)
	_theirs = _grid(6)
	right.add_child(_theirs)
	_stack = Button.new()
	_stack.text = "Store matching"
	_stack.tooltip_text = "Put away everything this chest already holds"
	_stack.pressed.connect(_on_stack)
	right.add_child(_stack)


func _grid(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 3)
	g.add_theme_constant_override("v_separation", 3)
	return g


func open_chest(c: Camper, target: ChestObject) -> void:
	chest = target
	open(c)


func close() -> void:
	if visible and chest:
		chest.set_open(false)
		AudioService.play("chest_close", -6.0)
	super()


func first_focus() -> Control:
	return _mine.get_child(0) if _mine.get_child_count() > 0 else _stack


func refresh() -> void:
	if camper == null or chest == null:
		return
	_title.text = chest.title()
	_fill(_mine, WorldState.inventory(camper.pid), Items.SATCHEL_SLOTS, true)
	var cap := WorldState.chest_capacity(chest.id)
	_theirs.columns = 6 if cap > 12 else 4
	_fill(_theirs, chest.slots(), cap, false)


func _fill(grid: GridContainer, contents: Dictionary, n: int, mine: bool) -> void:
	var had_focus := -1
	for i in grid.get_child_count():
		if grid.get_child(i).has_focus():
			had_focus = i
	CosyPanel.clear(grid)
	var ids: Array = contents.keys()
	ids.sort()
	for i in n:
		var b := SlotButton.new()
		if i < ids.size():
			b.set_item(ids[i], int(contents[ids[i]]))
		else:
			b.set_item("", 0)
		b.pressed.connect(_move.bind(b, mine))
		grid.add_child(b)
		if i == had_focus:
			b.grab_focus.call_deferred()


func _move(b: SlotButton, from_mine: bool) -> void:
	if b.item == "":
		return
	var r := WorldState.request({"do": "store" if from_mine else "take", "id": chest.id, "item": b.item, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("pop", -10.0)
	else:
		AudioService.play("fail_soft", -8.0)
		camper.toast.emit("The chest is full" if from_mine else "Your satchel is full")


func _on_stack() -> void:
	var r := WorldState.request({"do": "stack", "id": chest.id, "pid": camper.pid})
	if r["ok"] and int(r["n"]) > 0:
		AudioService.play("pop", -8.0)
		camper.toast.emit("Stored %d things" % r["n"])
