class_name MerchantPanel
extends CosyPanel
## The travelling merchant's trades for today: barter, no money. Marshmallows are always on offer;
## three other trades change with every visit (Events.trades_on).

const GREETINGS := ["\"Fine evening for it. What have you got?\"", "\"Ah, a camper! I trade, I don't sell.\"",
	"\"The lake's been kind to you, I hope.\"", "\"Fish, berries, star shards... I take it all.\""]

var offers: Array = []
var _greet: Label
var _list: VBoxContainer


func _ready() -> void:
	super()
	offset_left = -170
	offset_right = 170
	offset_top = -90
	offset_bottom = 50
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	add_child(box)
	box.add_child(CosyPanel.title("The Traveller"))
	_greet = CosyPanel.small("")
	box.add_child(_greet)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	box.add_child(_list)


func open_shop(c: Camper) -> void:
	offers = Events.trades_on(Clock.day)
	_greet.text = GREETINGS[(Clock.day / 4) % GREETINGS.size()]
	open(c)


func first_focus() -> Control:
	for b in _list.get_children():
		for x in b.get_children():
			if x is Button and not x.disabled:
				return x
	return null


func refresh() -> void:
	if camper == null:
		return
	CosyPanel.clear(_list)
	for id in offers:
		var t := WorldState._trade(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var b := Button.new()
		var get_id: String = t.get("tool", t.get("item", ""))
		b.icon = Items.icon(get_id)
		var name: String = Items.TOOLS[get_id]["name"] if t.has("tool") else Items.item_name(get_id)
		b.text = name + (" ×%d" % int(t["n"]) if int(t.get("n", 1)) > 1 else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(150, 22)
		b.add_theme_font_size_override("font_size", 10)
		var owned: bool = t.has("tool") and WorldState.has_tool(camper.pid, t["tool"])
		b.disabled = owned or not WorldState.has_all(camper.pid, t["give"])
		b.tooltip_text = Items.TOOLS[get_id]["desc"] if t.has("tool") else str(Items.item(get_id).get("desc", ""))
		b.pressed.connect(_buy.bind(id))
		row.add_child(b)
		row.add_child(CosyPanel.rich("[color=#a8d890]owned[/color]" if owned else "for " + CosyPanel.needs_text(camper.pid, t["give"]), 160))
		_list.add_child(row)


func _buy(id: String) -> void:
	var r := WorldState.request({"do": "trade", "trade": id, "offers": offers, "pid": camper.pid})
	if r["ok"]:
		AudioService.play("trade", -4.0)
		camper.toast.emit("\"Pleasure doing business.\"")
	else:
		AudioService.play("fail_soft", -8.0)
		if r["reason"] == "full":
			camper.toast.emit("Your satchel is full")
