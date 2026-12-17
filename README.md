# Lantern Lake

A calm top-down pixel-art camping game for the browser, made in Godot 4: gather, fish, cook and relight five lanterns around a lake.

<p>
  <img src="docs/screenshots/camp.png" width="420" alt="The camp at golden hour: campfire ring, notice board, bedroll and crate among oaks, birches and maples">
  <img src="docs/screenshots/fishing.png" width="420" alt="Fishing from the dock with the bobber out and the minimap in the corner">
  <img src="docs/screenshots/night_fox.png" width="420" alt="Night at the lit campfire with a fox nearby">
</p>

## What it does

- A 128x84-tile world in five regions (lake and camp, pine hills with a waterfall, river and marsh, meadow, Pebble Cove), with a 14-minute day: golden hour, dusk, night lighting around the fire and lanterns, fireflies and sparks.
- Gathering and crafting: branches, stones, mushrooms, fibre and berries, plus felling trees with an axe. Resources grow back after one to two in-game days. The player crafts a rod, an axe, a workbench, chests, a tent and a bench, and places them on a grid with a green/red footprint.
- Fishing: hold to cast, wait for the bite, then a reel mini-game (keep the fish inside a moving zone). There are 12 species, each with its own water (shore, deep end of the dock, stream, marsh, cove), hour and weather. Two of them bite only on misty mornings. The fish journal records counts and size records.
- Cooking and kitchen: skewers at the fire, a cooking pot, a kettle and tea (a timing game), and a garden that needs daily watering. Food refills an energy bar and gives timed buffs. Energy never causes damage: an empty bar only makes the camper slower.
- Animals and events, with no hunting: wildlife flees if approached quickly, and the fox, raccoon, squirrel and cat can be befriended with daily favourite foods. Events include meteor showers, northern lights, a travelling merchant (barter only), a lake derby with trophies, marshmallow roasting, wood splitting and campfire story cards.
- A goal without pressure: five lanterns, each with a quest kept in the journal. The first two (Hearth and Water) are implemented.

## Tech

- **Engine:** Godot 4.7.2, GDScript, Compatibility renderer, 2D, landscape 640x360 base resolution scaled in whole pixels. Around 8,600 lines in 52 scripts.
- **One change gate for multiplayer:** scene nodes never change shared state themselves. They call `WorldState.request({"do": ..., "id": ..., "pid": ...})` and react to `WorldState.changed(id)`. Solo play applies a request locally. The planned co-op mode sends it to a host that validates, applies and broadcasts it, so the network layer can be added without rewriting gameplay. Every stateful object has a stable ID taken from its map cell (`kind@x,y`), and only the authority simulates time-based state such as fire fuel (`GameState.is_authority()`).
- **Deterministic events:** `scripts/autoload/events.gd` derives each day's events (meteors, aurora, fog, merchant, derby) from a hash of the camp seed and the day number. Two co-op games therefore agree without syncing a calendar.
- **Data-driven content:** `scripts/data/items.gd` holds items, tools, recipes, cooking, teas, crops, energy costs, buffs, fish (habitat, hours, weather, size range, reel difficulty), lanterns, trades and story cards as plain constants.
- **Generated world and assets:** `tools/art/generate_map.py` writes `data/maps/camp.map`, a text format with ground, object and region grids ([data/maps/README.md](data/maps/README.md)). `MapBuilder` turns it into an auto-tiled `TileMapLayer` with y-sorted props. All pixel art (`tools/art/*.py`) and all sound (`tools/audio/generate_sfx.py`) come from dependency-free Python generators. The music is generative (`scripts/audio/music_director.gd`), with profiles per time of day in `soundscapes.gd`.
- **Performance:** interactables sit in a coarse spatial grid (`MapBuilder.interactables_near`), and moving things are kept in a separate group. A native build ran at about 360 FPS with ~5,600 nodes on the full map.
- **Saving:** one JSON save in `user://` (IndexedDB on the Web), written on sleep, every 90 seconds and whenever the tab is hidden.
- **Visual checks:** `tools/capture.sh` runs the real game for a few frames with debug arguments (`--time=22 --lit --pos=X,Y --panel=journal --force=meteors ...`) and keeps the last frame as a PNG. The screenshots above were made this way.

## Project layout

```text
scripts/autoload/   GameState, Clock, WorldState (the change gate), SaveService, Events, AudioService
scripts/data/       items.gd: all game data tables
scripts/camp/       CampLevel (main scene wiring), Placer (build mode), CampMapData (map + fog)
scripts/world/      MapBuilder, interactables (pickups, trees, campfire, chests), lighting, sky effects
scripts/player/     Camper, Fishing (cast, bite, line), CampCamera
scripts/animals/    species data, wandering/fleeing/friendship, placement
scripts/ui/         HUD, satchel/chest/journal/map panels, mini-games (reel, roast, split, tea, story)
data/maps/          camp.map (generated)
tools/              art, map and sound generators; build_web.sh; capture.sh
tests/              headless test runner
docs/               game design document, development notes
```

## Run it

You need [Godot 4.7.2](https://godotengine.org/download) (standard build) and Python 3.

```bash
# open in the editor and press Play
godot --editor --path .

# or regenerate art/map/sound, run the tests and export the Web build
GODOT=$(which godot) sh tools/build_web.sh
python3 -m http.server 8070 --bind 127.0.0.1 --directory build/web    # then open http://127.0.0.1:8070/
```

The Web export needs the 4.7.2 single-threaded Web templates, either in `tools/templates/` or installed from the editor (see [docs/development.md](docs/development.md)).

Controls: WASD/arrows to move, E or Space to interact, Tab for the satchel, J for the journal, M for the map, H for the field guide, Shift to walk quietly. A gamepad is mapped as well.

## Tests

```bash
godot --headless --path . res://tests/test_runner.tscn
```

`tests/test_runner.gd` has 31 test groups with 273 `check()` call sites, and some run in loops. The last recorded run passed 428 checks with 0 failures. The tests cover the clock, the camp build, fire fuel, sitting and sleeping, walking and collision, gathering, crafting and chopping, placement and chests, cooking and buffs, fishing spots and the reel game, the Hearth Lantern quest, regrowth, UI panels, save round-trip, the event calendar, the merchant and derby, energy, the garden and kitchen, animals, and the guide and big map. The runner exits with a non-zero code on failure, and `tools/build_web.sh` stops if a test fails.

## Status

The single-player core (milestone M1) is complete. Online co-op for two players through a small WebSocket relay (M2) is designed but not built. The design document is in [docs/game_design.md](docs/game_design.md).

## How it was built

This is a personal project. It was built with an AI-directed workflow: I set the product direction, the design rules (no fail state, no hunting, nothing that punishes the player, every change through one gate so co-op can be added later) and the acceptance tests, and Claude Code agents wrote most of the implementation under that review. It reuses the art, sound and map tooling of my earlier Godot game, DiscoDino.

## License

Copyright (c) 2026 Onur Tatlidil. All rights reserved. The source is published for review only.
