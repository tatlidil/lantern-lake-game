# Lantern Lake: Game Design Document (draft v0.1)

> An old, abandoned campsite by a lake. You come alone or with a friend, light the fire, fish, cook
> and relight the five old lanterns around the lake. Nobody dies and nothing is rushed: just a
> crackling fire, the sound of the lake and a warm tent.

| | |
|---|---|
| Genre | Cosy camping / life sim, no violence, no fail state |
| Players | 1 or 2 (online co-op with a room code) |
| View | Same as DiscoDino: top-down 3/4, 16 px pixel art, nearest filtering |
| Engine | Godot 4.7.2 (same as DiscoDino; its art/audio generators and experience are reused) |
| Platform | Browser first, mobile later |
| Sessions | Relaxed 20–60 minute sessions; every session should earn something |

---

## 1. Core loop

```
gather (branches, logs, stone, fibre, mushrooms, berries)
   → craft (tools, rod, stations)
      → fish / explore
         → cook & eat (buffs)
            → grow & decorate the camp (comfort)
               → next lantern → new area, new fish, new recipe  ↺
```

Every loop should give a small "oh, now I can do this" moment. No system punishes: no starving,
no tool breakage, night is never forced.

## 2. Goal: the Five Lanterns (a goal that does not pressure the player)

The old camp keeper's journal is found. Five lanterns around the lake have gone out. Each lantern is
a "chapter": it gives a soft goal with no time limit. Lighting a lantern opens a new area on the map.

| # | Lantern | Goal (example) | Unlocks |
|---|---|---|---|
| 1 | Hearth Lantern | First campfire, a bed and the first rod | Camp area, journal (the tutorial ends here) |
| 2 | Water Lantern | 8 species in the fish journal | Raft → small island, night fish |
| 3 | Kettle Lantern | Cook 6 different recipes | Creek area, smoking rack, new baits |
| 4 | Nest Lantern | Build the log cabin | Pine hill, cabin interior, decoration sets |
| 5 | Moon Lantern | Catch the legendary fish "Old Whiskers" under a full moon | **Lantern Night** finale: lanterns over the lake, fireworks, closing scene |

After the finale the game continues as a sandbox: missing fish, recipes, visitors, decoration,
fish size records. Optional small daily requests ("The fox wants salmon today").

**Why it does not get boring:** the goals are made of things the player already wants to do (fish,
cook, build the camp), the order is free, progress is visible in the journal, and every lantern is a
visual and audio reward moment.

## 3. Systems

### 3.1 Gathering and tools
- Resources: branches (from the ground), logs (axe), stone, fibre (tall grass), resin, clay,
  feathers, worms (dig with a shovel), berries, mushrooms, wild mint (tea).
- Tools: stone axe, shovel, fishing rod, lantern, landing net. They never break; better versions are faster.
- A felled tree leaves a stump, and a sapling grows back after a few days (the forest never runs out).

### 3.2 Crafting
- Simple recipes in the inventory (stick rod: branch + fibre), advanced ones at stations.
- Stations: campfire → workbench → cooking pot → smoking/drying rack → saw bench.
- Recipes collect in the journal; missing ingredients are greyed out with a "where to find" hint.

### 3.3 Fishing
- **Cast:** hold to set the distance; the bobber lands in the water (plop).
- **Wait:** the bobber twitches, with false bites; on a real bite a "tick" sound plays and the bobber sinks.
- **Reel:** a forgiving mini-game: keep the fish icon inside a moving green zone. Rarer fish move
  more. Difficulty setting: Relaxed / Normal.
- **Variety:** ~20 fish + 1 legendary. Each fish has a place (lake, shallows, creek, deep water by
  the island), a time (dawn/day/night), weather (rain) and a favourite bait. Sizes are recorded.
- **Junk catches (humour):** an old boot (becomes a flower pot), a note in a bottle (a page of the keeper's journal).
- **Rods:** stick rod → bamboo rod → fine-line rod (longer cast, wider green zone).

### 3.4 Cooking and food
- **Campfire:** skewers (fish, mushrooms), potatoes in the embers, marshmallows (mini-game: pull it
  out at golden brown; burn it and it turns to charcoal, which is still a funny "edible" item).
- **Pot:** ingredient combinations (fish + mushroom + water = fish soup). Unknown combinations can be
  tried; discovered recipes are written into the book.
- **Kettle:** mint tea, berry tea.
- Food never kills; it gives **buffs**: faster walking, fishing luck, warmth at night, a wider reel zone.
- "Warmth": at night, away from the fire, the screen edges frost slightly and walking slows a little.
  Never any damage; it passes once you return to the fire or the tent.

### 3.5 Camp upgrades
| Level | Structure | Unlocks |
|---|---|---|
| 0 | Bedroll | Sleeping through the night |
| 1 | Canvas tent | Rain-on-canvas sleep sound, 1 chest slot |
| 2 | Large tent (2 beds) | Sleeping together in co-op, camp comfort + |
| 3 | Log cabin | Interior, fireplace, decoration, more storage |
| 4 | Cabin with porch + chimney | Hammock, rocking chair, wind chime, lantern by the door |

- **Comfort score:** rises as lanterns, rugs, flower pots and the hammock are placed. High comfort
  gives a longer "Cosy" buff and brings new visitors, so decorating has a purpose.
- Structures are placed on a grid; they can be moved and picked up again (no material loss).

### 3.6 Chests
- Wooden crate (12) → chest (24) → cupboard (36). They can be coloured and labelled.
- **Quick stack:** one key puts matching items from the satchel into nearby chests. The most important QoL feature.
- In co-op, chests are shared and satchels are personal.

### 3.7 Map and minimap
- Round minimap in the top right: terrain, camp, players (coloured dots), known fishing spots,
  lanterns. Unexplored areas are fogged and clear as you walk.
- **M** opens the full map with markers. In co-op, a "ping" shows your friend where to come.

### 3.8 Day, weather, visitors
- 1 day ≈ 14 minutes of real time. Dawn, golden hour, night (fire and lantern light, fireflies).
- Weather: sunny, cloudy, rain (a separate sound for rain on the tent, rings on the water), fog (mornings on the lake).
- **Visitors:** animals that arrive under conditions; they can be befriended, fed, and are added to a
  "Visitors" page. Fox (fish scraps), raccoon (steals something from an unlocked crate, cutely),
  owl (night), deer (dawn), otter (on the dock), cat (stays if comfort is high; can be adopted).

## 3.9 Mini-games and events

| What | When | How | Reward |
|---|---|---|---|
| Marshmallow roasting | At a burning fire | W/S moves it closer to / away from the fire, E pulls it out; too close and it catches fire | Golden brown gives "Lucky" (rare fish ×2); the charcoal one is edible too |
| Story night | 19:00–03:00, once per night | 4 rounds × 3 cards (beginning, hero, found object, ending) | The story is written into the journal |
| Wood splitting | At the camp chopping block, with the axe | 3 strikes, press E when the marker is centred | 1 log → 1 + good strikes firewood (burns 4 hours) |
| Meteor shower | Some nights (first on the second night) | Press E as a star falls: make a wish | Up to 3 star shards per night (for the merchant) |
| Misty morning | ~30% of days, 04:30–09:30 | World-fixed drifting fog | Mooneye and lake sturgeon bite only in fog |
| Northern lights | Rare nights (after day 4) | Green-violet curtains in the sky | A journal moment |
| Travelling merchant | Days 3, 7, 11, ... 08:00–19:00 | Canoe by the dock; 4 trades (marshmallows always) | Shiny lure, fine line, camp lantern, flower pot, wind chime |
| Lake derby | Every 5th day 09:00–17:00 | The day's biggest fish | 30/45/60 cm: bronze/silver/gold trophy (placed in the camp) |

## 4. Two-player (and single-player) design

**Rule:** everything can be done alone; together it is more fun or faster.

- **By the fire:** when both players sit by the fire they get a "Cosy Together" buff, the fire music
  shifts to soft guitar chords, and a story page opens in the journal.
- **Big log:** two players carry it together (fast); one player drags it on a sled (slow but possible).
- **Canoe:** one paddles, the other fishes. Alone, the player switches between the two.
- **Shared journal:** the fish journal records "first caught by: Onur", plus a shared recipe book and
  shared lantern progress.
- **Emotes:** wave, heart, clap, point; showing off a fish (the character lifts the catch: "look what I caught!").
- **Sleeping together:** the night passes once both are in bed (nobody is forced).
- **Single player:** an optional loyal dog companion helps find visitors and items; the game never
  feels "incomplete".

## 5. Online architecture (rooms)

### Flow
1. Main menu: **Play solo** · **Create room** · **Join room**.
2. Create room → a 5-character code (e.g. `KAMP7`) and a shareable link (`.../?room=KAMP7`).
3. The friend enters the code or opens the link → picks a character → arrives at the camp.

### Model: host-authoritative co-op
- The game of the player who created the room is the **single source of truth** (host). The world save lives with the host.
- The guest sends **requests** such as "chop this tree" or "put this in the chest"; the host validates
  them and broadcasts the result to both. This rules out item duplication bugs.
- Movement: each player moves their own character smoothly and sends its position at ~15 Hz; the
  other side sees it with smooth interpolation. Latency is not noticeable in a cosy game.
- Single player uses the same code (host + nobody), so there are not two separate games to write.

### Transport: a small relay server (recommended)
- Browsers cannot reliably connect to each other directly (NAT), so both players connect to a small
  **WebSocket relay**. The relay knows nothing about the game rules; it only forwards messages by
  room code (~150 lines).
- Hosting options:
  - **Cloudflare Workers + Durable Objects** (recommended): one Durable Object per room; the free
    tier is more than enough for a two-player game, and there is no server to manage.
  - A Node.js `ws` server (Fly.io / Railway): more familiar, small monthly cost.
  - Alternative: WebRTC P2P (lower latency, but NAT/TURN trouble; unnecessary for a cosy game).
- Supabase (already used by DiscoDino) is optional: accounts + cloud backup of the world save.

### Saving
- World: on the host's device (IndexedDB on the Web), with an optional cloud backup.
- The guest's character data (satchel, outfit, personal journal) is stored in the host's world by
  player ID, so the guest continues where they left off every time they return to the same world.
- If the host leaves, the guest is returned to the menu gently ("The campfire went out, your friend
  left"); autosave on every sleep and every 2 minutes.

## 6. Sound and music (half of the cosy feeling)

As in DiscoDino, everything is generated by code (synthesis, deterministic), so files stay small.

- **Place-based ambience:** crackling fire (positional: louder as you approach), lapping lake shore,
  wind in the pines, rain (with a separate sound for rain on the canvas while in the tent!), crickets
  and an owl at night, birds at dawn, a distant loon.
- **Action sounds:** footsteps by surface (grass, dirt, wooden dock, sand, shallow water), the axe's
  "thock", rustling leaves, the rod's cast "whoosh", bobber plop, reel ticks, splashes, a catch
  melody, sizzling pan, bubbling pot, creaking chest, tent zip, lantern "whoomph".
- **Generative music:** soft pluck/flute by day, guitar-like chords in the evening, music-box bells at
  night; a calm "by the fire" theme while sitting at the fire. It should never feel like it repeats.

## 7. Cosy visual touches

- Warm palette; golden-hour tint; at night, soft rings of light around fires and lanterns.
- Particles: fire sparks, chimney smoke, steam from the pot, falling leaves, fireflies, rings on the
  water, morning mist on the lake.
- Small animations: the character holds their hands to the fire, the cat curls up, a caught fish flaps.
- Gentle camera, no screen shake, no sudden sounds.

## 8. Technical plan

- **Godot 4.7.2**, GDScript, Compatibility renderer (web-friendly).
- Reused from DiscoDino: the pixel-art generator (`tools/art/pixelart.py` and its approach), the
  sound generator (`tools/audio/generate_sfx.py` approach), MusicDirector, the save-service pattern,
  the Web build settings and the test runner.
- Services (autoload): `NetService` (relay, rooms), `WorldState` (host authority; item/structure/tree
  state), `InventoryService`, `CraftService`, `CookingService`, `FishingService`, `TimeWeather`,
  `JournalService` (lanterns, fish/recipe journal), `SaveService`, `AudioService`.
- Every action goes through one "command" gate (`WorldState.request(action)`): in single player it is
  applied directly, in co-op it goes to the host over the network. Building the network path this way
  from the start is much cheaper than adding multiplayer later.

## 9. Milestones

| Stage | Content | Done when |
|---|---|---|
| **M0 Skeleton** (done) | Godot project, art/audio generators, camp map, walking, day/night, ambience | You can walk around the camp and hear the fire (completed 2026-10-13) |
| **M1 Single-player core** (done) | Gathering, crafting, rod, 8 fish, cooking at the fire, chest, tent, minimap, saving | A pleasant 20-minute solo session (completed 2026-10-13) |
| **M2 Online co-op** | Relay server, room code/link, synced players, world actions, shared chests, emotes | Two browsers can play together |
| **M3 Content & goal** | 5 lanterns, cabin, 20 fish + legendary, 15 recipes, visitors, decoration, comfort | Playable from start to finale |
| **M4 Polish & release** | Sound/music pass, onboarding, settings, accessibility, Web release, then mobile | Released |

## 10. Decisions

| Date | Decision |
|---|---|
| 2026-10-12 | World: a present-day forest camp (trout, fox, deer, raccoon) |
| 2026-10-12 | Screen: landscape; desktop browser + keyboard/gamepad first, mobile landscape later |
| 2026-10-12 | Relay: Cloudflare Workers + Durable Objects (one object per room) |
| 2026-10-12 | Name: Lantern Lake |
| 2026-10-13 | In-game text is in English (as in DiscoDino) |
| 2026-10-13 | M1: tools (rod, axe) do not use satchel slots and act by context ("Fish" when facing water, "Chop" when facing a tree); no hotbar |
| 2026-10-13 | M1: Hearth Lantern quest = fire + rod + fish + tent; Water Lantern = 8 fish species. The other three lanterns' quests come in M3 |
| 2026-10-13 | Mini-games and events (chosen from a list of proposals): marshmallow roasting, campfire story cards, wood splitting, meteor shower (wish → star shard), misty morning (2 fog fish: mooneye, lake sturgeon), northern lights, travelling merchant (barter, no money), lake derby (trophy). Events are derived from the camp seed + day number, so both games in co-op get the same ones. A light "Moments" page in the journal replaced the planned camp album |
| 2026-10-13 | Playtest feedback ("where are the animals, the map is small, what we gather has no purpose"): an energy bar (work spends it, food/rest/sleep refill it, never any damage) replacing the earlier "no hunger" decision; wild and befriendable animals (no hunting, the cat can be adopted); map ~3x larger with 5 regions; cooking pot, tea, garden; in-game guide (H) |
| 2026-10-13 | M1: resources grow back (branches/stone/mushrooms 1-2 days, grass 1 day, trees and berries 2 days); the forest never runs out |
