# Development

## Engine

Godot **4.7.2-stable** (official build), the same engine version as DiscoDino. The scripts look for
the engine at `tools/Godot.app/Contents/MacOS/Godot` (git-ignored); set `GODOT=/path/to/godot` to use
another install. Web export templates for 4.7.2 (single-threaded) go in `tools/templates/`
(`web_nothreads_release.zip`, `web_nothreads_debug.zip`), or install them from the editor and clear
the `custom_template/*` fields in `export_presets.cfg`.

## Layout

```text
assets/pixel/        GENERATED pixel art (tools/art/generate_art.py)
assets/audio/        GENERATED sounds and instrument notes (tools/audio/generate_sfx.py)
data/maps/camp.map   GENERATED camp map (tools/art/generate_map.py), legend in data/maps/README.md
scripts/autoload/    GameState (inputs, debug args, mode), Clock, WorldState (the one change gate), SaveService,
                     Events (daily calendar: meteors, aurora, fog, merchant, derby), AudioService
scripts/data/        Items: items, tools, recipes, cooking, pot, teas, harvests, crops, energy, friends, fish, lanterns
scripts/animals/     AnimalData (species, populations), Animal (wander, flee, friendship), AnimalDirector (placing)
scripts/audio/       MusicDirector (generative music, from DiscoDino), Soundscapes (music profiles)
scripts/world/       MapBuilder, PixelArt, Interactable + Pickup / Harvestable / TreeObject / Campfire / CampObject / ChestObject,
                     Merchant, LightOverlay, SkyFx (meteors, aurora, mist), Sparks, Fireflies
scripts/player/      Camper, Fishing (cast, bite, line drawing), CampCamera (pixel-perfect zoom)
scripts/ui/          UiKit, Hud, TitleScreen, CosyPanel + Satchel / Chest / Campfire / Journal panels, SlotButton,
                     MapView, ReelGame, CatchCard, RoastGame, SplitGame, StoryPanel, MerchantPanel,
                     KitchenPanel (pot, garden), TeaGame, GuidePanel
scripts/camp/        CampLevel (main scene: wiring, living soundscape), Placer (building mode), CampMapData (map + fog)
tests/               headless test runner
```

Canvas layers: world (0) → LightOverlay (2: time-of-day multiply + warm lights) → Glow (3, follows
the camera: sparks, fireflies) → HUD (10) → title (20).

## Multiplayer-ready rules (keep these from day one)

- Scene nodes never change shared state themselves: they call `WorldState.request({"do": ..., "id": ..., "pid": ...})`
  and react to `WorldState.changed(id)`. In M2 a guest's request goes to the host over the relay;
  the host validates, applies and broadcasts.
- Every stateful object has a stable ID built from its map cell (`kind@x,y`).
- Only the authority simulates time-based state (fire fuel): see `GameState.is_authority()`.

## Commands (from the project root)

```bash
python3 tools/art/generate_art.py --preview
```
```bash
python3 tools/art/generate_map.py --preview
```
```bash
python3 tools/audio/generate_sfx.py
```
```bash
"${GODOT:-tools/Godot.app/Contents/MacOS/Godot}" --headless --import
```
```bash
"${GODOT:-tools/Godot.app/Contents/MacOS/Godot}" --headless res://tests/test_runner.tscn
```
```bash
sh tools/capture.sh night --skip-title --time=22 --lit --guest
```
```bash
sh tools/build_web.sh
```

`capture.sh` renders the real game for ~2 seconds and keeps the last frame in `build/capture/`.
Debug options after `--`: `--time=H`, `--skip-title`, `--fresh` (ignore the save), `--lit`,
`--pos=X,Y` (tile), `--face=up|down|left|right`, `--guest` (shows a second camper), `--speed=N`
(clock speed), `--kit` (tools and a satchel of materials), `--lantern` (Hearth Lantern lit),
`--panel=satchel|journal|map|campfire` (`--page=fish|moments`), `--cast`, `--reel`, `--card`, `--place=tent`,
`--game=roast|split|story|merchant`, `--day=N`, `--seed=N`, `--force=meteors,aurora,fog,merchant,derby`
(turns those events on for the day), `--garden` (beds at three stages and a pot by the fire),
`--noanimals`, `--bench` (prints FPS after 8 s and quits). zsh does not split `$VAR`, so write the
options out.

Performance (M1 Pro, native, 1280x720): ~360 FPS on the big map with ~5600 nodes; game logic is cheap,
most of the frame is drawing the y-sorted props. Interactables sit in a coarse spatial grid
(`MapBuilder.interactables_near`); moving things (animals, the merchant) are in the "mobile" group.

The Web build registers a service worker (PWA): after a new export, an open tab may show the old
build until it reloads twice (or clear the site data).

Run the editor build directly: `tools/Godot.app/Contents/MacOS/Godot --path .`
