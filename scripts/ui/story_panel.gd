class_name StoryPanel
extends CosyPanel
## A story by the campfire (once a night): four rounds, three cards each. Pick how it begins, who
## it is about, what they found and how it ends; the finished tale goes into the journal.
## (In co-op the players will take turns picking cards.)

signal told(title: String)

var night := 0
var cards: Array = []            # chosen card texts
var title_index := 0
var options: Array = []          # this round's three cards
var rng := RandomNumberGenerator.new()
var _round_label: Label
var _story: Label
var _cards: HBoxContainer
var _keep: Button


func _ready() -> void:
	super()
	offset_left = -200
	offset_right = 200
	offset_top = -110
	offset_bottom = 60
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.PAPER, Color(0.55, 0.4, 0.26), 3))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var t := UiKit.label("A story by the fire", 13, UiKit.PAPER_INK)
	t.add_theme_constant_override("outline_size", 0)
	box.add_child(t)
	_story = UiKit.label("", 10, UiKit.PAPER_INK)
	_story.add_theme_constant_override("outline_size", 0)
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.custom_minimum_size = Vector2(380, 60)
	box.add_child(_story)
	_round_label = UiKit.label("", 10, Color(0.45, 0.33, 0.24))
	_round_label.add_theme_constant_override("outline_size", 0)
	box.add_child(_round_label)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 6)
	box.add_child(_cards)
	_keep = Button.new()
	_keep.text = "Write it in the journal"
	_keep.visible = false
	_keep.pressed.connect(_finish)
	box.add_child(_keep)


func begin(c: Camper, night_day: int) -> void:
	night = night_day
	cards = []
	rng.seed = hash([night_day, WorldState.meta.get("seed", 1), "story"])
	open(c)
	_deal()


func first_focus() -> Control:
	return _keep if _keep.visible else (_cards.get_child(0) if _cards.get_child_count() > 0 else null)


func _deal() -> void:
	CosyPanel.clear(_cards)
	_story.text = _partial()
	if cards.size() >= 4:
		_round_label.text = "The end."
		_keep.visible = true
		_focus_after = 0.05
		return
	_keep.visible = false
	_round_label.text = Items.STORY_ROUNDS[cards.size()]
	var deck: Array = Items.STORY_DECKS[cards.size()]
	var idx: Array = range(deck.size())
	for i in range(idx.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = idx[i]
		idx[i] = idx[j]
		idx[j] = tmp
	options = idx.slice(0, 3)
	for k in options:
		var b := Button.new()
		b.text = deck[k]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(124, 46)
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(choose.bind(k))
		_cards.add_child(b)
	_focus_after = 0.05


## Picks card `k` of the current deck. Public for tests.
func choose(k: int) -> void:
	if cards.size() == 2:
		title_index = k
	cards.append(Items.STORY_DECKS[cards.size()][k])
	AudioService.play("card", -6.0, randf_range(0.95, 1.05))
	_deal()


func _partial() -> String:
	if cards.is_empty():
		return "The fire crackles. Everyone leans in..."
	var parts: Array = cards.duplicate()
	while parts.size() < 4:
		parts.append("...")
	return Items.compose_story(parts)


func _finish() -> void:
	var title: String = Items.STORY_TITLES[title_index]
	var r := WorldState.request({"do": "story", "night": night, "title": title, "text": Items.compose_story(cards), "pid": camper.pid})
	if r["ok"]:
		AudioService.play("lantern", -10.0)
		camper.toast.emit("\"%s\" is in your journal" % title)
		told.emit(title)
	close()


## Only Esc closes a story half-told (E is too easy to press by habit).
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		close()
