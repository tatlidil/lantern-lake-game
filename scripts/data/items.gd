class_name Items
extends RefCounted
## Game data: items, permanent tools, crafting and cooking recipes, food buffs, fish and lantern goals.
## Icons live in assets/pixel/ (tools/art/items_art.py).

const SATCHEL_SLOTS := 16
const STACK_MAX := 99

## kind: resource, food, fish, junk, placeable. Food has a buff (see BUFFS) or none.
const ITEMS := {
	"branch": {"name": "Branch", "icon": "icon_branch.png", "kind": "resource",
		"desc": "Fuel for the fire, and handy for making things."},
	"log": {"name": "Log", "icon": "icon_log.png", "kind": "resource", "desc": "From a felled tree. It will grow back."},
	"stone": {"name": "Stone", "icon": "icon_stone.png", "kind": "resource", "desc": "Good for tools and building."},
	"fiber": {"name": "Plant fibre", "icon": "icon_fiber.png", "kind": "resource",
		"desc": "Twisted into fishing line and canvas thread."},
	"mushroom": {"name": "Mushroom", "icon": "icon_mushroom.png", "kind": "resource",
		"desc": "Better cooked. Two on a stick make a skewer."},
	"berries": {"name": "Wild berries", "icon": "icon_berries.png", "kind": "food", "buff": "", "energy": 6,
		"desc": "Sweet and a little tart."},
	"grilled_fish": {"name": "Grilled fish", "icon": "icon_grilled_fish.png", "kind": "food", "buff": "well_fed", "energy": 25},
	"mushroom_skewer": {"name": "Mushroom skewer", "icon": "icon_mushroom_skewer.png", "kind": "food", "buff": "patient", "energy": 20},
	"apple": {"name": "Apple", "icon": "icon_apple.png", "kind": "food", "buff": "", "energy": 8, "desc": "Crisp, from the meadow."},
	"hazelnut": {"name": "Hazelnuts", "icon": "icon_hazelnut.png", "kind": "food", "buff": "", "energy": 5,
		"desc": "Squirrels love these too."},
	"carrot": {"name": "Carrot", "icon": "icon_carrot.png", "kind": "food", "buff": "", "energy": 6},
	"tomato": {"name": "Tomato", "icon": "icon_tomato.png", "kind": "food", "buff": "", "energy": 6},
	"potato": {"name": "Potato", "icon": "icon_potato.png", "kind": "resource", "desc": "Bake it on the fire or put it in a stew."},
	"mint": {"name": "Mint", "icon": "icon_mint.png", "kind": "resource", "desc": "Grows by the water. Lovely in tea."},
	"linden": {"name": "Linden blossom", "icon": "icon_linden.png", "kind": "resource", "desc": "From the linden trees in the meadow. Calming tea."},
	"feather": {"name": "Feather", "icon": "icon_feather.png", "kind": "resource", "desc": "A gift from a friend."},
	"pebble": {"name": "Pretty pebble", "icon": "icon_pebble.png", "kind": "resource", "desc": "Smooth and blue. The traveller collects them."},
	"seeds_potato": {"name": "Seed potatoes", "icon": "icon_seeds_potato.png", "kind": "seed", "crop": "potato"},
	"seeds_carrot": {"name": "Carrot seeds", "icon": "icon_seeds_carrot.png", "kind": "seed", "crop": "carrot"},
	"seeds_tomato": {"name": "Tomato seeds", "icon": "icon_seeds_tomato.png", "kind": "seed", "crop": "tomato"},
	"baked_potato": {"name": "Baked potato", "icon": "icon_baked_potato.png", "kind": "food", "buff": "", "energy": 20},
	"baked_apple": {"name": "Baked apple", "icon": "icon_baked_apple.png", "kind": "food", "buff": "", "energy": 12},
	"roasted_hazelnuts": {"name": "Roasted hazelnuts", "icon": "icon_baked_hazelnut.png", "kind": "food", "buff": "", "energy": 10},
	"fish_stew": {"name": "Fish stew", "icon": "icon_fish_stew.png", "kind": "food", "buff": "well_fed", "energy": 50},
	"mushroom_stew": {"name": "Mushroom stew", "icon": "icon_mushroom_stew.png", "kind": "food", "buff": "patient", "energy": 40},
	"veggie_soup": {"name": "Garden soup", "icon": "icon_veggie_soup.png", "kind": "food", "buff": "cosy", "energy": 45},
	"tomato_soup": {"name": "Tomato and mint soup", "icon": "icon_tomato_soup.png", "kind": "food", "buff": "refreshed", "energy": 35},
	"berry_jam": {"name": "Berry jam", "icon": "icon_berry_jam.png", "kind": "food", "buff": "", "energy": 15,
		"desc": "A jar of summer. The traveller pays well for it."},
	"mint_tea": {"name": "Mint tea", "icon": "icon_mint_tea.png", "kind": "food", "buff": "refreshed", "energy": 10},
	"linden_tea": {"name": "Linden tea", "icon": "icon_linden_tea.png", "kind": "food", "buff": "cosy", "energy": 10},
	"berry_tea": {"name": "Berry tea", "icon": "icon_berry_tea.png", "kind": "food", "buff": "patient", "energy": 12},
	"cooking_pot": {"name": "Cooking pot", "icon": "icon_cooking_pot.png", "kind": "placeable", "width": 1},
	"garden_bed": {"name": "Garden bed", "icon": "icon_garden_bed.png", "kind": "placeable", "width": 1},
	"old_boot": {"name": "Old boot", "icon": "old_boot.png", "kind": "junk",
		"desc": "Someone had a worse day than you."},
	"firewood": {"name": "Firewood", "icon": "icon_firewood.png", "kind": "resource",
		"desc": "Split at the chopping block. Burns twice as long as a branch."},
	"marshmallow": {"name": "Marshmallows", "icon": "icon_marshmallow.png", "kind": "resource",
		"desc": "Roast one over the campfire."},
	"golden_marshmallow": {"name": "Golden marshmallow", "icon": "icon_golden_marshmallow.png", "kind": "food",
		"buff": "lucky", "energy": 10},
	"toasted_marshmallow": {"name": "Toasted marshmallow", "icon": "icon_toasted_marshmallow.png", "kind": "food",
		"buff": "", "energy": 8, "desc": "A bit dark on one side. Still lovely."},
	"charred_marshmallow": {"name": "Charred marshmallow", "icon": "icon_charred_marshmallow.png", "kind": "food",
		"buff": "", "energy": 6, "desc": "Crunchy outside, molten inside. Some people prefer it this way."},
	"star_shard": {"name": "Star shard", "icon": "icon_star_shard.png", "kind": "resource",
		"desc": "A sliver of a wish. Travellers love these."},
	"camp_lantern": {"name": "Camp lantern", "icon": "icon_camp_lantern.png", "kind": "placeable", "width": 1},
	"flower_pot": {"name": "Flower pot", "icon": "icon_flower_pot.png", "kind": "placeable", "width": 1},
	"wind_chime": {"name": "Wind chime", "icon": "icon_wind_chime.png", "kind": "placeable", "width": 1},
	"trophy_bronze": {"name": "Bronze derby cup", "icon": "icon_trophy_bronze.png", "kind": "placeable", "width": 1},
	"trophy_silver": {"name": "Silver derby cup", "icon": "icon_trophy_silver.png", "kind": "placeable", "width": 1},
	"trophy_gold": {"name": "Golden derby cup", "icon": "icon_trophy_gold.png", "kind": "placeable", "width": 1},
	"workbench": {"name": "Workbench", "icon": "icon_workbench.png", "kind": "placeable", "width": 2},
	"chest": {"name": "Wooden chest", "icon": "icon_chest.png", "kind": "placeable", "width": 1},
	"tent": {"name": "Canvas tent", "icon": "icon_tent.png", "kind": "placeable", "width": 3},
	"bench": {"name": "Log bench", "icon": "icon_bench.png", "kind": "placeable", "width": 2},
}

const TOOLS := {
	"rod": {"name": "Fishing rod", "icon": "icon_rod.png", "desc": "Stand by the water and press E."},
	"axe": {"name": "Stone axe", "icon": "icon_axe.png", "desc": "Chop trees for logs. They grow back."},
	"shiny_lure": {"name": "Shiny lure", "icon": "icon_shiny_lure.png", "desc": "Fish bite sooner."},
	"fine_line": {"name": "Fine line", "icon": "icon_fine_line.png", "desc": "A wider zone when reeling."},
	"kettle": {"name": "Tea kettle", "icon": "icon_kettle.png", "desc": "Brew tea at a lit campfire."},
	"watering_can": {"name": "Watering can", "icon": "icon_watering_can.png", "desc": "Water your garden once a day."},
}

## station "" = craft anywhere, "workbench" = stand near a workbench.
const RECIPES := [
	{"id": "rod", "tool": "rod", "needs": {"branch": 2, "fiber": 2}, "station": ""},
	{"id": "axe", "tool": "axe", "needs": {"branch": 1, "stone": 2, "fiber": 1}, "station": ""},
	{"id": "workbench", "item": "workbench", "needs": {"log": 4, "stone": 2}, "station": ""},
	{"id": "chest", "item": "chest", "needs": {"log": 5}, "station": "workbench"},
	{"id": "tent", "item": "tent", "needs": {"log": 3, "fiber": 8}, "station": "workbench"},
	{"id": "bench", "item": "bench", "needs": {"log": 3}, "station": "workbench"},
	{"id": "cooking_pot", "item": "cooking_pot", "needs": {"stone": 5, "log": 2}, "station": "workbench"},
	{"id": "kettle", "tool": "kettle", "needs": {"stone": 3, "log": 1}, "station": "workbench"},
	{"id": "garden_bed", "item": "garden_bed", "needs": {"log": 2, "fiber": 2}, "station": "workbench"},
	{"id": "watering_can", "tool": "watering_can", "needs": {"log": 2, "fiber": 1}, "station": "workbench"},
]

## Campfire cooking. "fish" in needs means one raw fish of any kind.
const COOKING := [
	{"id": "grilled_fish", "needs": {"fish": 1}, "makes": "grilled_fish"},
	{"id": "mushroom_skewer", "needs": {"mushroom": 2, "branch": 1}, "makes": "mushroom_skewer"},
	{"id": "baked_potato", "needs": {"potato": 1}, "makes": "baked_potato"},
	{"id": "baked_apple", "needs": {"apple": 1}, "makes": "baked_apple"},
	{"id": "roasted_hazelnuts", "needs": {"hazelnut": 3}, "makes": "roasted_hazelnuts"},
]

## The cooking pot (placed next to a lit campfire). "fish" = any raw fish.
const POT_RECIPES := [
	{"id": "fish_stew", "needs": {"fish": 1, "potato": 1, "carrot": 1}, "makes": "fish_stew"},
	{"id": "mushroom_stew", "needs": {"mushroom": 2, "potato": 1}, "makes": "mushroom_stew"},
	{"id": "veggie_soup", "needs": {"carrot": 1, "tomato": 1, "potato": 1}, "makes": "veggie_soup"},
	{"id": "tomato_soup", "needs": {"tomato": 2, "mint": 1}, "makes": "tomato_soup"},
	{"id": "berry_jam", "needs": {"berries": 4, "apple": 1}, "makes": "berry_jam"},
]

## Teas, brewed with the kettle at a lit campfire. A perfect brew makes two cups.
const TEAS := [
	{"id": "mint_tea", "needs": {"mint": 2}, "makes": "mint_tea"},
	{"id": "linden_tea", "needs": {"linden": 2}, "makes": "linden_tea"},
	{"id": "berry_tea", "needs": {"berries": 3}, "makes": "berry_tea"},
]

## Plants that give something by hand and grow back (hours).
const HARVEST := {
	"bush": {"item": "berries", "n": [2, 3], "regrow": 48.0, "verb": "Pick berries"},
	"grass": {"item": "fiber", "n": [1, 1], "regrow": 24.0, "verb": "Pull some fibre"},
	"apple": {"item": "apple", "n": [2, 3], "regrow": 72.0, "verb": "Pick apples"},
	"linden": {"item": "linden", "n": [2, 3], "regrow": 72.0, "verb": "Gather linden blossoms"},
	"hazel": {"item": "hazelnut", "n": [2, 3], "regrow": 48.0, "verb": "Pick hazelnuts"},
	"mint": {"item": "mint", "n": [1, 2], "regrow": 24.0, "verb": "Pick mint"},
}

## Garden crops: days to grow (watered each day), harvest size, seeds back.
const CROPS := {
	"potato": {"days": 3, "n": [2, 3], "seeds": 1},
	"carrot": {"days": 3, "n": [2, 3], "seeds": 1},
	"tomato": {"days": 4, "n": [3, 4], "seeds": 1},
}

## Energy: work costs some, food and rest bring it back. Nobody ever faints; tired campers are
## just slower and can't do the heavy jobs until they eat or rest.
const ENERGY_MAX := 100.0
const ENERGY_COST := {"chop": 4.0, "split": 6.0, "grass": 1.0, "stone": 1.0, "cast": 2.0, "plant": 1.0, "water": 1.0}
const TIRED_BELOW := 15.0

## Animal friends: what they like to eat and what they bring back once they trust you (2+ hearts).
const FRIENDS := {
	"fox": {"name": "the fox", "likes": ["fish", "grilled_fish"], "gifts": ["feather", "berries", "mushroom", "feather"]},
	"raccoon": {"name": "the raccoon", "likes": ["berries", "apple", "berry_jam", "toasted_marshmallow", "golden_marshmallow"],
		"gifts": ["pebble", "old_boot", "hazelnut", "pebble"]},
	"squirrel": {"name": "the squirrel", "likes": ["hazelnut", "roasted_hazelnuts", "apple"], "gifts": ["hazelnut", "apple", "mushroom"]},
	"cat": {"name": "the cat", "likes": ["fish", "grilled_fish", "fish_stew"], "gifts": ["feather", "pebble", "star_shard"]},
}
const HEARTS_MAX := 5

const BUFF_HOURS := 4.0
const BUFFS := {
	"well_fed": {"name": "Well fed", "desc": "Walking 15% faster"},
	"patient": {"name": "Patient angler", "desc": "Fish bite sooner"},
	"lucky": {"name": "Lucky", "desc": "Rare fish come more often"},
	"refreshed": {"name": "Refreshed", "desc": "Work tires you less"},
	"cosy": {"name": "Cosy", "desc": "Energy slowly comes back"},
}

## Fish: where (shore, deep, stream), when (Clock phases), weight (how common), size in cm,
## difficulty 0..1 for the reeling game.
const FISH := {
	"bluegill": {"name": "Bluegill", "where": ["shore", "marsh"], "when": ["dawn", "day", "dusk"], "weight": 10.0,
		"size": [12, 22], "difficulty": 0.12, "hint": "Lake shallows, in daylight"},
	"perch": {"name": "Yellow perch", "where": ["shore", "deep", "cove"], "when": ["dawn", "day", "dusk", "night"],
		"weight": 7.0, "size": [15, 30], "difficulty": 0.22, "hint": "Anywhere in the lake"},
	"brook_trout": {"name": "Brook trout", "where": ["stream"], "when": ["dawn", "day", "dusk"], "weight": 8.0,
		"size": [18, 35], "difficulty": 0.38, "hint": "The stream, by day"},
	"rainbow_trout": {"name": "Rainbow trout", "where": ["stream", "deep"], "when": ["day"], "weight": 3.5,
		"size": [25, 50], "difficulty": 0.5, "hint": "Stream or deep water, middle of the day"},
	"bass": {"name": "Largemouth bass", "where": ["shore", "deep", "cove"], "when": ["dawn", "dusk"], "weight": 5.0,
		"size": [25, 55], "difficulty": 0.52, "hint": "The lake at dawn and dusk"},
	"catfish": {"name": "Channel catfish", "where": ["deep", "shore", "marsh"], "when": ["dusk", "night"], "weight": 5.0,
		"size": [35, 70], "difficulty": 0.48, "hint": "The lake after sunset"},
	"pike": {"name": "Northern pike", "where": ["deep"], "when": ["dawn", "day", "dusk"], "weight": 2.0,
		"size": [50, 95], "difficulty": 0.72, "hint": "Deep water off the dock"},
	"walleye": {"name": "Walleye", "where": ["deep"], "when": ["night", "dawn"], "weight": 3.0,
		"size": [30, 60], "difficulty": 0.6, "hint": "Deep water, at night"},
	"pumpkinseed": {"name": "Pumpkinseed", "where": ["marsh"], "when": ["dawn", "day", "dusk"], "weight": 8.0,
		"size": [10, 20], "difficulty": 0.2, "hint": "The marsh pools across the river"},
	"smallmouth": {"name": "Smallmouth bass", "where": ["cove"], "when": ["dawn", "day", "dusk"], "weight": 5.0,
		"size": [25, 50], "difficulty": 0.55, "hint": "Pebble Cove, among the rocks"},
	"mooneye": {"name": "Mooneye", "where": ["shore", "deep", "cove"], "when": ["dawn", "day"], "weight": 6.0,
		"size": [20, 38], "difficulty": 0.45, "hint": "Only when mist lies on the lake", "fog": true},
	"sturgeon": {"name": "Lake sturgeon", "where": ["deep"], "when": ["dawn", "day"], "weight": 3.0,
		"size": [80, 160], "difficulty": 0.8, "hint": "Deep water in the morning mist", "fog": true},
}
## Fish weights at least this low count as rare (the Lucky buff doubles them).
const RARE_WEIGHT := 3.5
const JUNK_WEIGHT := 0.6

## The five lanterns. Tasks are journal flags or counters; empty tasks = not available yet.
const LANTERNS := {
	"hearth": {"name": "Hearth Lantern", "story": "Light a fire, make a rod, catch a fish and pitch a tent.",
		"tasks": [["fire_lit", "Light the campfire"], ["crafted_rod", "Make a fishing rod"],
			["caught_fish", "Catch a fish"], ["tent_placed", "Pitch a tent"]]},
	"water": {"name": "Water Lantern", "story": "Get to know the fish of the lake.",
		"tasks": [["species_8", "Catch 8 different kinds of fish"]]},
	"pot": {"name": "Pot Lantern", "story": "The caretaker's notes about this one are still missing.", "tasks": []},
	"home": {"name": "Home Lantern", "story": "The caretaker's notes about this one are still missing.", "tasks": []},
	"moon": {"name": "Moon Lantern", "story": "Out on the island. Its notes are still missing.", "tasks": []},
}
const LANTERN_ORDER := ["hearth", "water", "pot", "home", "moon"]


static func item(id: String) -> Dictionary:
	if id.begins_with("fish_"):
		var f: Dictionary = FISH.get(id.trim_prefix("fish_"), {})
		return {"name": f.get("name", id), "icon": id + ".png", "kind": "fish",
			"desc": "Raw. Grill it at the campfire."}
	return ITEMS.get(id, {"name": id, "icon": "icon_branch.png", "kind": "resource"})


static func item_name(id: String) -> String:
	return str(item(id)["name"])


static func icon(id: String) -> Texture2D:
	if TOOLS.has(id):
		return PixelArt.tex(TOOLS[id]["icon"])
	return PixelArt.tex(str(item(id)["icon"]))


static func recipe(id: String) -> Dictionary:
	for r in RECIPES:
		if r["id"] == id:
			return r
	return {}


static func cooking(id: String) -> Dictionary:
	for r in COOKING:
		if r["id"] == id:
			return r
	return {}


static func recipe_name(r: Dictionary) -> String:
	return str(TOOLS[r["tool"]]["name"]) if r.has("tool") else item_name(r["item"])


## Picks a fish (or "old_boot") for a spot ("shore", "deep", "stream") and phase. `fog` lets the
## mist fish bite; `lucky` doubles the chance of rare fish.
static func pick_catch(spot: String, phase: String, rng: RandomNumberGenerator, fog: bool = false, lucky: bool = false) -> String:
	var pool: Array = []
	var total := JUNK_WEIGHT
	for id in FISH.keys():
		var f: Dictionary = FISH[id]
		if f.get("fog", false) and not fog:
			continue
		if spot in f["where"] and phase in f["when"]:
			var w := float(f["weight"])
			if lucky and w <= RARE_WEIGHT:
				w *= 2.0
			pool.append([id, w])
			total += w
	var r := rng.randf() * total
	for p in pool:
		r -= p[1]
		if r <= 0.0:
			return "fish_" + p[0]
	return "old_boot"


## Travelling merchant trades. "fish" = any raw fish. Every visit offers marshmallows plus three
## others (Events picks them from the day).
const TRADES := [
	{"id": "marshmallows", "give": {"fish": 2}, "item": "marshmallow", "n": 6},
	{"id": "marshmallows_m", "give": {"mushroom": 3}, "item": "marshmallow", "n": 4},
	{"id": "lure", "give": {"star_shard": 2, "berries": 4}, "tool": "shiny_lure"},
	{"id": "line", "give": {"fish": 5}, "tool": "fine_line"},
	{"id": "lantern", "give": {"firewood": 4, "stone": 3}, "item": "camp_lantern", "n": 1},
	{"id": "pot", "give": {"berries": 5, "stone": 2}, "item": "flower_pot", "n": 1},
	{"id": "chime", "give": {"star_shard": 1, "log": 3}, "item": "wind_chime", "n": 1},
	{"id": "shards", "give": {"firewood": 3, "grilled_fish": 1}, "item": "star_shard", "n": 1},
	{"id": "seed_potato", "give": {"berries": 3}, "item": "seeds_potato", "n": 3},
	{"id": "seed_carrot", "give": {"mushroom": 2}, "item": "seeds_carrot", "n": 3},
	{"id": "seed_tomato", "give": {"fish": 1}, "item": "seeds_tomato", "n": 2},
	{"id": "jam_shards", "give": {"berry_jam": 1, "pebble": 1}, "item": "star_shard", "n": 2},
	{"id": "pebble_line", "give": {"pebble": 3, "feather": 2}, "tool": "fine_line"},
]

## Lake derby: the biggest fish of the day wins a cup.
const DERBY_START := 9.0
const DERBY_END := 17.0
const DERBY_CUPS := [[60, "trophy_gold"], [45, "trophy_silver"], [30, "trophy_bronze"]]

## Campfire stories: four rounds, three cards each (setting, someone, something, ending).
const STORY_DECKS := [
	["On a night just like this one", "Long ago, before the lanterns", "One misty morning", "In the middle of a summer storm",
		"When the lake froze for the first time", "On the night of the first snow"],
	["a lost canoeist", "the old caretaker", "a very polite fox", "two friends who had never been camping",
		"a fisherman with a wooden leg", "a child with a jar of fireflies"],
	["a fish that glowed like a lantern", "a map drawn on birch bark", "a song nobody had heard before",
		"a key that fitted no lock", "a boot full of silver coins", "a star that fell into the lake"],
	["and that is why the lanterns were lit.", "and they still meet here every autumn.",
		"and the lake has kept the secret ever since.", "and if you listen closely, you can hear it on windy nights.",
		"and nobody has ever gone hungry at this camp since.", "and the fox still comes by for leftovers."],
]
## Titles for the third deck ("something"), in the same order.
const STORY_TITLES := ["The Glowing Fish", "The Birch-Bark Map", "The Song Nobody Knew", "The Key Without a Lock",
	"The Boot Full of Silver", "The Star in the Lake"]
const STORY_ROUNDS := ["How does it begin?", "Who is it about?", "What did they find?", "How does it end?"]


## The finished story from the four chosen cards ([setting, someone, something, ending]).
static func compose_story(cards: Array) -> String:
	return "%s, %s came to the shore of the lake. There, among the reeds, they found %s. They sat by the fire all night, %s" % cards


static func fish_size(fish_id: String, rng: RandomNumberGenerator) -> int:
	var f: Dictionary = FISH.get(fish_id.trim_prefix("fish_"), {"size": [10, 20]})
	var t := pow(rng.randf(), 1.6)   # big ones are rarer
	return int(round(lerpf(float(f["size"][0]), float(f["size"][1]), t)))
