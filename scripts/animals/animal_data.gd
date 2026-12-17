class_name AnimalData
extends RefCounted
## Species: sprite sheet (assets/pixel/animal_*.png, tools/art/animals_art.py), how they move, when
## they are about, how shy they are. Speeds in pixels per second, distances in pixels.
##   terrain  "land" or "water" (ducks)
##   flee     distance at which they bolt from a camper walking normally (quiet steps: 40%)
##   rest     animation frame used while resting / grazing
##   hide     squirrels dart up a tree and vanish for a while instead of running far

const SPECIES := {
	"deer": {"sheet": "animal_deer.png", "frames": 5, "speed": 22.0, "run": 95.0, "flee": 72.0, "roam": 7,
		"active": ["dawn", "day", "dusk"], "terrain": "land", "offset": -13},
	"rabbit": {"sheet": "animal_rabbit.png", "frames": 5, "speed": 18.0, "run": 80.0, "flee": 48.0, "roam": 5,
		"active": ["dawn", "day", "dusk"], "terrain": "land", "offset": -6},
	"squirrel": {"sheet": "animal_squirrel.png", "frames": 5, "speed": 26.0, "run": 85.0, "flee": 40.0, "roam": 4,
		"active": ["dawn", "day"], "terrain": "land", "offset": -6, "hide": true},
	"duck": {"sheet": "animal_duck.png", "frames": 5, "speed": 10.0, "run": 40.0, "flee": 40.0, "roam": 4,
		"active": ["dawn", "day", "dusk", "night"], "terrain": "water", "offset": -4},
	"bird": {"sheet": "animal_bird.png", "frames": 4, "speed": 10.0, "run": 120.0, "flee": 44.0, "roam": 3,
		"active": ["dawn", "day"], "terrain": "land", "offset": -4, "fly": true},
	"fox": {"sheet": "animal_fox.png", "frames": 5, "speed": 24.0, "run": 90.0, "flee": 60.0, "roam": 5,
		"active": ["dusk", "night", "dawn"], "terrain": "land", "offset": -7},
	"raccoon": {"sheet": "animal_raccoon.png", "frames": 5, "speed": 18.0, "run": 70.0, "flee": 50.0, "roam": 4,
		"active": ["night"], "terrain": "land", "offset": -7},
	"cat": {"sheet": "animal_cat.png", "frames": 5, "speed": 22.0, "run": 70.0, "flee": 40.0, "roam": 3,
		"active": ["dawn", "day", "dusk", "night"], "terrain": "land", "offset": -6},
	"owl": {"sheet": "animal_owl.png", "frames": 2, "speed": 0.0, "run": 0.0, "flee": 0.0, "roam": 0,
		"active": ["night"], "terrain": "tree", "offset": -40},
}

## How many of each live in each region (c centre, n north, e east, s south, w west).
const POPULATION := {
	"deer": {"n": 3, "c": 2, "e": 2},
	"rabbit": {"s": 5, "c": 3, "w": 2},
	"squirrel": {"c": 3, "n": 2, "s": 2},
	"duck": {"lake": 4, "v": 2, "m": 2},
	"bird": {"c": 6, "s": 6, "w": 3},
	"owl": {"n": 2, "c": 1},
}

const FRIEND_NAMES := {"cat": "Mochi"}
