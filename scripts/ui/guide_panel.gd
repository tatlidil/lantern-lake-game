class_name GuidePanel
extends CosyPanel
## The field guide (H or F1, also on the title screen): short, friendly pages on everything there
## is to do at the lake. Topics on the left, the page on the right.

const PAGES := [
	["Getting started", "icon_branch.png", """[b]Welcome to Lantern Lake.[/b]
You've come to an old lakeside camp. The caretaker left a note on the [b]notice board[/b] by the fire.

[b]Your first evening[/b]
  1. Pick up fallen branches (they lie under the trees).
  2. Light the [b]campfire[/b] with 3 branches and sit on the log beside it.
  3. Pull some tall grass for fibre and make a [b]fishing rod[/b] (Tab).
  4. Try fishing off the dock. Grill your catch on the fire.

[b]Keys[/b]
  WASD / arrows: walk  ·  Shift: walk quietly  ·  E / Space: use
  Tab: satchel and crafting  ·  J: journal  ·  M: map  ·  H: this guide  ·  Esc: close

The big goal: relight the [b]five lanterns[/b] around the lake. Your journal (J) says what each one needs."""],
	["Energy and food", "icon_grilled_fish.png", """The bar under the clock is your [b]energy[/b].

Heavy jobs use it: chopping (4 a swing), splitting firewood (6), casting a line (2), pulling fibre, picking up stones, planting and watering (1).
When it runs low you walk slower and can't do the heavy jobs, but nothing bad ever happens.

[b]Getting it back[/b]
  · Eat: open the satchel (Tab), pick the food, press [b]Eat[/b].
  · Sit by a lit campfire: energy slowly returns.
  · Sleep in your bedroll or tent at night: full energy in the morning.

[b]Good food[/b]: berries 6 · apples 8 · grilled fish 25 · baked potato 20 · stews and soups 40 to 50. Many dishes also give a bonus for 4 hours (Well fed, Patient angler, Lucky, Refreshed, Cosy)."""],
	["Fishing", "icon_rod.png", """Make a rod at Tab (2 branches, 2 fibre). Stand by the water, face it and [b]hold E[/b]: the longer you hold, the farther you cast.

Watch the bobber. Little nibbles are just nibbles. When it [b]dips under[/b] and a "!" appears, press E quickly.
Then [b]hold E[/b] to push the green zone right and let go to let it drift back. Keep the fish inside until the bar fills.

[b]Where and when[/b]
  · Lake shallows: bluegill, perch. Deep water off the dock: pike, walleye at night.
  · The creek and the river: trout. The marsh pools: pumpkinseed. Pebble Cove: smallmouth bass.
  · Dawn and dusk bring bass; catfish come out after sunset.
  · Morning [b]mist[/b] brings mooneye and the great lake sturgeon.

Helpers: mushroom skewers (bites come sooner), golden marshmallows (rare fish), the traveller's shiny lure and fine line."""],
	["Gathering and crafting", "icon_workbench.png", """[b]Where things are[/b]
  · Branches: under trees everywhere. Driftwood washes up on the beach at Pebble Cove.
  · Stones: the north hills, rocky ground, the shores.
  · Fibre: tall grass. Mushrooms: the forest floor.
  · Berries and hazelnuts: bushes. Apples and linden blossoms: the south meadow.
  · Mint: by the water. Logs: chop trees with a stone axe.
Everything grows back in a day or three.

[b]Making things[/b] (Tab)
Rod, stone axe and workbench can be made anywhere. At the [b]workbench[/b]: chests, tent, log bench, cooking pot, tea kettle, garden bed and watering can.
Placing: choose it in the satchel, press Place, find a green spot, press E."""],
	["Cooking and tea", "icon_fish_stew.png", """[b]On the campfire[/b] (E at a lit fire): grill fish, bake potatoes and apples, roast hazelnuts, make mushroom skewers, roast marshmallows.

[b]Cooking pot[/b] (place it right next to the fire):
  · Fish stew: fish, potato, carrot
  · Mushroom stew: 2 mushrooms, potato
  · Garden soup: carrot, tomato, potato
  · Tomato and mint soup: 2 tomatoes, mint
  · Berry jam: 4 berries, apple

[b]Tea[/b] (needs a kettle): mint, linden or berry tea. Take the kettle off just as it comes to the boil (the green band) for a perfect brew: two cups.

[b]Marshmallows[/b]: W / S to move closer or farther, E to take it out. Golden brown makes you Lucky."""],
	["The garden", "icon_seeds_potato.png", """Build a [b]garden bed[/b] and a [b]watering can[/b] at the workbench.

  1. Plant seeds in the bed (the old crate at camp has a few to start with).
  2. Water it once a day.
  3. It grows overnight. Potatoes and carrots need 3 watered days, tomatoes 4.
  4. Harvest, and you always get seeds back for next time.

More seeds: the traveller trades them."""],
	["Animals", "icon_feather.png", """Deer, rabbits, squirrels, ducks and songbirds live around the lake; owls come out at night. They [b]run away[/b] if you rush at them. Hold [b]Shift[/b] to walk quietly and get closer.

[b]Making friends[/b]
Four animals can become your friends:
  · the [b]fox[/b], east of camp from dusk (likes fish)
  · the [b]raccoon[/b], west of camp at night (likes berries, apples, jam, marshmallows)
  · the [b]squirrel[/b], north-west of camp by day (likes hazelnuts and apples)
  · the [b]cat[/b], at camp from your second day (likes fish)

Offer food once a day and its trust grows (5 hearts). From 2 hearts a friend stops running and brings you a little gift every day. At 5 hearts the cat moves in with you.
Nobody ever hurts an animal here."""],
	["Events", "icon_star_shard.png", """[b]Shooting stars[/b]: on some clear nights. Press E as one falls to make a wish (up to 3 a night): each gives a star shard.
[b]Morning mist[/b]: some mornings until about 9:30. Mist fish bite.
[b]Northern lights[/b]: rare, late at night. Just enjoy them.
[b]The traveller[/b]: every 4th day (from day 3) by the dock, 8:00 to 19:00. Trades marshmallows, seeds, a lure, a lantern and more; no money, only barter.
[b]Lake Derby[/b]: every 5th day, 9:00 to 17:00. The biggest fish of the day wins a cup (30, 45, 60 cm).
[b]Stories[/b]: after dark at the campfire, once a night.
The notice board always says what's on today."""],
	["Lanterns and journal", "icon_camp_lantern.png", """Five old lanterns stand around the lake. Each has its own goal in your [b]journal[/b] (J):
  · Hearth Lantern: light a fire, make a rod, catch a fish, pitch a tent.
  · Water Lantern: catch 8 different kinds of fish.
  · The other three: the caretaker's notes are still missing.
When a goal is done, walk to the lantern and press E.

The journal also has your [b]fish book[/b] and [b]Moments[/b]: stories, wishes, cups and more."""],
	["The map", "icon_pebble.png", """[b]M[/b] opens the map; it fills in as you explore.
  · [b]The lake[/b] in the middle: the camp on the south shore, the dock, the island.
  · [b]North hills[/b]: through the gap in the cliffs west of the waterfall. Pines, stones, deer and owls.
  · [b]East[/b]: over the bridge to the river and the marsh beyond: pools, reeds, ducks.
  · [b]South meadow[/b]: flowers, apple and linden trees, rabbits.
  · [b]Pebble Cove[/b] to the west: a second lake with a sandy beach and mint by the water."""],
]

var _topics: VBoxContainer
var _page: RichTextLabel
var _current := 0


func _ready() -> void:
	super()
	toggle_action = "guide"
	offset_left = -260
	offset_right = 260
	offset_top = -150
	offset_bottom = 150
	add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.PAPER, Color(0.55, 0.4, 0.26), 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	var t := UiKit.label("Field Guide", 13, UiKit.PAPER_INK)
	t.add_theme_constant_override("outline_size", 0)
	left.add_child(t)
	_topics = VBoxContainer.new()
	_topics.add_theme_constant_override("separation", 2)
	left.add_child(_topics)
	for i in PAGES.size():
		var b := Button.new()
		b.text = PAGES[i][0]
		b.icon = PixelArt.tex(PAGES[i][1])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 10)
		b.custom_minimum_size = Vector2(150, 0)
		b.pressed.connect(show_page.bind(i))
		b.focus_entered.connect(show_page.bind(i))
		_topics.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_page = RichTextLabel.new()
	_page.bbcode_enabled = true
	_page.fit_content = true
	_page.scroll_active = false
	_page.custom_minimum_size = Vector2(320, 0)
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page.add_theme_font_size_override("normal_font_size", 10)
	_page.add_theme_font_size_override("bold_font_size", 10)
	_page.add_theme_color_override("default_color", UiKit.PAPER_INK)
	scroll.add_child(_page)
	show_page(0)


func first_focus() -> Control:
	return _topics.get_child(_current)


func show_page(i: int) -> void:
	if i != _current and visible:
		AudioService.play("page", -12.0)
	_current = i
	_page.text = PAGES[i][2]
