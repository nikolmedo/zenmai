# Zenmai — guide for agents

Godot 4.8 game in typed GDScript: an open seaside town, karakuri robots built from parts, turn-based duels. The whole
town, the people and the robots are drawn by code; there are no scene files or imported models to look for.

**Start here, not with a survey.** Find the feature in the table, open those files and nothing else. `docs/DESIGN.md`
is long (about 10k tokens): run `grep -n '^#' docs/DESIGN.md` and read only the section you need. `README.md` is for
players.

## Commands

| Need | Run |
| --- | --- |
| All tests, in parallel, about 20 s | `tools/test.sh` |
| Some suites | `tools/test.sh content language` (a file name in `tests/` without `_test`) |
| The contract of the town, 8 s a part | `tools/godot.sh --headless --path . --script res://tools/preview_city.gd -- part:points` (`part:passages`, `part:arms`, `part:climb`) |
| A picture of any place | `HIDE=1 tools/shot.sh res://tools/preview_city.gd -- part:none "name:x,y,z,x,y,z"` (from, to) → `artifacts/city_name.png` |
| The real game, driven | `HIDE=1 tools/shot.sh res://tools/playthrough.gd -- walk` (parts are listed at its top; `story 3 5` plays quests 3 to 5) |
| Robots, people, screens, arenas, feet on stairs | `tools/preview_actors.gd`, `preview_ui.gd`, `preview_battle.gd`, `preview_stairs.gd` in the same way |
| Things that overlap, people inside things | `tools/audit_overlaps.gd`, `tools/audit_people.gd` with `HIDE=1 tools/shot.sh` |

`HIDE=1` keeps windows off the user's screen. `tools/godot.sh` finds Godot by itself, in a worktree too. Run independent
parts at the same time. A new `class_name` is known only after `tools/godot.sh --headless --path . --import`.
Everything written goes to `artifacts/` (ignored by git).

## Where things are

Dependencies point inward: `presentation → application → domain`; `infrastructure` reads and writes files.

| Feature | Files |
| --- | --- |
| Rules: battle, levels, quests, what is saved | `src/domain/` (`battle`, `fighter`, `progression`, `quest_log`, `catalog`, `game_state`) |
| What the player can do: buy, tune, collect, advance a quest | `src/application/game_session.gd` |
| Content | `data/*.json`; Spanish in `data/i18n/es_*.json` |
| The open town at play | `src/presentation/explore/explore_scene.gd`; who stands where and says what: `cast.gd` |
| Things to find: gears, posters, scrap crates, stopped clocks | `explore/gear_hunt.gd`, `poster_hunt.gd`, `scrap_hunt.gd`, `street_clocks.gd` with `wind_dial.gd`; base: `street_finds.gd` |
| What each shop sells (no item in two shops) | `data/shops.json` |
| What turns with the tide: fishing, boards, peddler, riddles, album, bell | rules in `src/domain/tides.gd`, `reel.gd` and `src/application/town_life.gd`; in the street `explore/pastimes.gd` (the hub) with `fishing_spots.gd`, `reel_line.gd`, `tide_boards.gd`, `peddler.gd`, `buried_caches.gd`, `camera_lens.gd`, `tide_bell.gd`; the notebook's pages in `ui/discoveries.gd` |
| Luna, the 11:11 Register, her hints and what became of Knot | `src/application/chronicle.gd`; her two tales in `data/quests.json`; played by `playthrough.gd -- register` (`register heart` for the other answer) |
| What moves in the streets | `explore/npc.gd`, `cyclist.gd`, `sweeper.gd`, `pigeons.gd`; who gives way to whom: `traffic.gd` |
| Plan of the town: roads, lots, shops, points | `src/presentation/world/city_layout.gd` |
| Building the town | `city_builder.gd` calls `city_ground`, `city_buildings`, `city_shops` / `city_branches`, `city_landmarks`, `city_dressing` (props), `city_collision` |
| Light, sky, water, color, air | `shaders/toon.gd` (sun and grade), `world/city_builder.gd` `apply_sky`, `world/city_materials.gd`, `world/atmosphere.gd` and the `*.gdshader` beside them; what costs: `docs/DESIGN.md`, Art direction |
| Mesh helpers | `city_mesh.gd` for the town, `actors/armor_kit.gd` for robots |
| People: bodies and clothes, faces, hair, how they move | `src/presentation/actors/human_body.gd` (tables of cross-sections), `human_parts.gd` (the cache, coats, what is carried), `human_face.gd`, `human_hair.gd`, `human_model.gd`; the looks of the cast in `data/allies.json` and `data/rivals.json`; faces painted for the six of the story: `assets/faces/` (its `README.md`) by `tools/paint_faces.gd`; light, materials and folds: `shaders/human.gdshader`, `tools/bake_cloth.gd`; where a sleeve meets its garment: `shaders/shoulder.gdshaderinc` |
| Robots, by family and slot | `src/presentation/actors/karakuri_{parts,heads,torsos,arms,legs}.gd` |
| Updates from GitHub releases | `src/presentation/updates.gd` (autoload), `src/infrastructure/release_feed.gd` and `update_installer.gd`; shown by `title_screen.gd`; `docs/DESIGN.md`, Updates |
| Screens | `src/presentation/ui/*_screen.gd`; the panel of a part: `ui_detail.gd`; the map's places: `journal_screen.gd` `PLACES` |

x grows east, z grows south, the ground is y = 0. Plaza (38, 43), stadium (84, -33), lighthouse (101, 112),
shrine (20, -110), quay z 76–92, canal around x -6, park (-83, -40).

## Recipes

- **A quest**: add it at the end of `data/quests.json`. Step kinds: `talk`, `battle`, `find`, `beat`, `deliver`. Each
  `point` must be in `JournalScreen.PLACES`. A `choice` with a `note` is remembered in `GameState.notes`; an option with `stay` leaves the step for later. Then the Spanish, then `tools/test.sh content language story pacing balance`.
- **Somebody to talk to**: a row in `Cast.HOSTS`, standing at a point of `CityLayout` or at one of `CityLayout.POSTS`.
- **A street rival**: `street_NN` in `data/rivals.json` and `npc_NN` with the same number in `CityLayout.POSTS`
  (13 to 16 are taken by neighbors).
- **One more thing to find**: at the end of its `SPOTS`. Look at the wall first (`preview_city.gd` picture): ivy, washing and
  sheds have no collision to warn you. Then `playthrough.gd -- finds posters` (or `scraps`, `clocks`, `gears`, `posts`) takes them all.
- **A shop away from the plaza**: `CityLayout.BRANCHES` and `OPEN_DEPTH`, `Cast.SHOPS`, `TRADES` and `HOSTS`, a room
  in `city_branches.gd`, a place on the map, and its goods in `data/shops.json` (nothing may be in two shops).
- **A robot family**: `KarakuriParts` (`FAMILIES`, `PAINT`, `PLAN`), one builder in each of heads, torsos, arms and
  legs, and five rows in `data/parts.json`.
- **A fish, a ware of the peddler, a riddle, a subject for the album**: a row in `Tides.FISH`, `TownLife.WARES`, `RIDDLES` (with its place at the end of `BuriedCaches.SPOTS`) or `SUBJECTS` (a sight also in
  `CameraLens.SIGHTS`). What is found and not sold is `"price": 0, "level": 1` and, for clothes, `"found": true`. Then
  `tools/test.sh life language` and `playthrough.gd -- tides fishing` (or `board`, `riddles`, `album`, `subjects`,
  `peddler`, `bell`). A new place is walked to with `tides reach`: `_go` teleports, and would stand you beyond the
  town's invisible limits (z -73 in the north) without a word. Neither audit sees these props.
- **Words on screen**: the English text is the key. Every one needs its Spanish in `data/i18n/es_*.json`;
  `language_test` tells which is missing.

## Rules that are easy to break

- **Saves**: gears, posters, crates, clocks and quest steps are kept by number. Add at the end, never insert, reorder or remove. A new
  field of `GameState` also goes in `to_dict`, and an old save must load without it.
- **The dice of the town**: `CityDressing` and `CityLayout` draw from one seeded sequence. One more or one less draw
  moves every prop after it, onto gears and people. Change what is drawn at a place, not how many times it draws.
  A new entry in `_place_points` counts too: put later additions in `CityLayout.POSTS`.
- **Collision** is boxes set by hand in `city_collision.gd`, plus the drawn faces within 7.5 m of every point.
  What is only light goes in its own mesh (`houses.light`, `houses.holo`), or people walk into it.
- **The tide is a number, not a state**: what a tide brings comes from `Tides.dice(tide, name)` alone. Keep it so: a
  new thing that renews takes its own name for the dice and saves nothing but what the player did.
- **The names of the release packages** (`Zenmai-windows-x64.zip`...) are how installed games find their update: never
  rename them. `config/version` stays `dev` in the repository; `release.yml` writes the tag.
- **Nobody appears in view**: people and vehicles arrive where `_watched` says nobody looks.
- **Duels take the town off the tree**: whatever lives in it must survive `_exit_tree` and `_enter_tree`.
- **Frame cost** is measured against a second worktree in the same minute; numbers from different moments do not compare.
- All designs and names are original: no reference to any existing franchise.
- Code, comments and docs in English. Conventional Commits, without attribution lines. Commit only when asked.
