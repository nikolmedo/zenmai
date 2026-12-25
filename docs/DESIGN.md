# Zenmai: Wind-Up Heart — design and technical contract

An original 3D open-world game in third person, with tactical turn-based combat.
Every name, design, text and sound is our own. References to existing franchises are not accepted.
*Zenmai* is Japanese for mainspring: the coil that keeps a clockwork machine moving.

## Premise
In **Shiokaze**, a city of canals by the sea, people live alongside the *karakuri*: handcrafted automata
that move thanks to a **kokoro**, a glass heart with a character of its own that has to be
wound by hand. Ten years ago, at 11:11, the lighthouse's Great Clock stopped. That night
Aya, clockmaker and mother of the protagonist, disappeared. Today you live with your grandmother Hisa at the
**Three Chimes** workshop. The **High Tide Cup** promises its winner the honor of winding the Great Clock.

The company **Perpetua**, run by Kagami Enjo, sells kokoros that never need winding. They work
because they drain everyone else's. Its karakuri, the **Silents**, have no voice.
Twist: the Great Clock is a giant karakuri, and Aya stopped it from the inside so that Perpetua could not
drain the whole city. Ending: the city winds it together.

Friends: **Rin Kurose** (courier, invents shortcuts, karakuri Vector) and **Tobi Hamada** (son of the
ramen cook, good-natured, karakuri Bastion). Rival: **Sora Ibuki** (perfectionist, karakuri Lance).

## Karakuri
Five parts: `head`, `torso`, `arm_r`, `arm_l`, `legs`. Whoever loses their `torso` loses the duel.
A part at 0 is broken: its action cannot be used. Damage persists after combat.
Visual language: **mechanical combat robots**, compact and heroic, in the spirit of robot anime. Faceted armor plates with
bevels, panel lines, bolts and grilles; a dark grey inner frame visible at the neck, elbows, waist and knees;
pistons, ball joints and hands with fingers. Helmets with a visor or glowing optics, shoulder guards, weapon forearms,
sturdy legs with armored feet. Two strong colors per family plus metal. The kokoro glows in a hexagonal core
on the chest, and the winding key is a small mechanical piece on the backpack.
Avoid: traditional toy shapes, ceramics, lanterns, teapots, theater masks, round or smooth bodies.
Every design is original: no beetle or stag horns, no cannons over the head, no V-fin, no yellow robot.
Families (internal id → visible name): `tsubame` → **Vector** (interceptor, cobalt blue and white), `kamado` → **Bastion**
(heavy armor, red and graphite), `hanabi` → **Salvo** (gunner, teal and orange), `shirasagi` → **Lance** (duelist,
white and light blue), `komainu` → **Colossus** (demolisher, olive green and steel), `kitsune` → **Specter** (stealth, violet and light
grey), `namazu` → **Dynamo** (electric, petrol and lime), `silent` → **Silent** (black and white, a single optical slit, no key).
Starters: Vector (light), Bastion (heavy), Salvo (ranged).

## Combat
A timeline ordered by speed. Resource: **winding** (0 to 6). Every action costs winding; "Wind Up" restores 3.
Elements: `strike` > `shot` > `slash` > `strike` (x1.35 / x0.75); `spark` is neutral and steals winding.
You choose a target and a part. The player controls their own karakuri; friends act on their own.
Every part has its own accuracy (`Battle.AIM`) and every healthy arm covers the torso (`COVER`). Breaking a part gives 2 winding
and delays the rival by half a turn. A robot left without weapons still has its Headbutt, so no duel can stall.
Kokoro strikes never miss, so the arms cover the torso from them in another way: each working arm takes a quarter of the
blow (`Battle.SHIELD`). Without it a level-5 strike skipped the cover and every late duel was two strikes to the torso.
An effect that rides on a blow needs the blow to land: a draining arm steals nothing on a miss and a mark is not spent by one.
In the street, the winner keeps a part they broke and did not own.
Every duel may carry a **feat** (`GameSession.challenge_for`, judged by `Battle.meets`): `breaks` N rival parts, win `intact`,
win within N `turns`, keep the whole `team` standing, or be `gentle` and break nothing but the torso. Story duels name theirs in
`quests.json`; street duels take turns through three. A feat only adds experience (`CHALLENGE_BONUS`), it never gates anything.
After a defeat the results screen says what to try (`GameSession._tip`): repair, an element, a level, or where to aim.
The AI winds up when it cannot afford a blow and only guards if it can still hit back next turn (`BattleAI`).

## Progression
Part level (max 10), kokoro level (max 15, unlocks a skill at levels 1, 5 and 10) and artisan level (max 30).
Currency: **ryo**. Repairs cost according to damage; Grandma Hisa repairs up to 50 % for free, so the player is never blocked.
The first win over a street rival pays half as much again (`FIRST_WIN_BONUS`): meeting everybody is worth more than farming one.
`tests/integration/pacing_test.gd` plays the story on paper: with every neighborhood story done once nobody has to repeat a
duel to reach a story gate. A new story duel is balanced by `balance_test`, which reads its level from the quest.

## Exploration
30 loose gears (`GearHunt.SPOTS`, generated by `tools/gear_spots.gd`; saves store their order, so it does not
change after release). Every ten, a part. The wind-up rickshaw links the stops already visited.
Quest steps: `talk`, `battle`, `find` (gears), `beat` (street rivals, any `count` of a list; the guide leads to the next one
and wins from before count) and `deliver` (against the clock; when time runs out, you pick it up again).
Saves store the step number, so a released quest only grows at the end: change a step in place or append, never insert.
A step may end in a `choice` (`prompt`, `options` with their own `lines`): it changes what is said, never the outcome.
A line written `[speaker, text, quest]` is only said once that quest is done, so finished stories show up in later scenes.
A quest with a `page` leaves a page of Aya's notebook in the journal when it ends. Rivals have a `victory` line for when
they win, street rivals a `rematch` greeting, and `look_of` borrows another rival's look.

## Saving
From the pause menu at any point while exploring, with 3 slots plus the automatic slot.
`GameState.autosave` starts at `ASK`: nothing saves by itself until the player agrees, and they are asked after the first
duel. Every automatic save goes through `Game.autosave()`, which reads the file back and emits `autosaved(ok)`; `UiSaveBadge`
shows the gear while saving and then a tick or a cross. The game does not save during combat.

## Art direction
Sets **how things are drawn**, not what is drawn: robots, characters, city, shops, signs,
brands and interface belong to Zenmai. No names, silhouettes or logos from other games or series.

- **Rendering:** 3D anime NPR with crisp cel shading. Two or three hard bands: base, mid shadow and a sharp rim light.
  No photorealistic gradients or noisy PBR microtextures.
- **Outlines:** thin, clean and dark, warm charcoal `2b2430`, never pure black. Pronounced on characters and robots;
  in the background they thin out and fade with distance through atmospheric perspective.
- **Light and color:** sunny midday, vibrant cyan sky and painted clouds. Slightly desaturated surroundings (warm greys, muted
  brick, soft greens) so that protagonists and robots stand out (yellow, orange, red, blue, metallic white).
  Blue-grey shadows, no longer lavender.
- **Materials:** hand-painted architecture and streets, with little noise. Smooth robots, with hard white bands of shine and
  thin panel lines, like polished metal or quality plastic.
- **Reflections:** water reflects the real scene (`WaterMirror`, only near the water and at low resolution). Glass, and the ground
  seen at a grazing angle, reflect a fixed panorama (`sky/street.png`): after big changes to the city, bake it again with
  `tools/shot.sh res://tools/bake_street.gd -- bake` and an import. Always soft and stepped, never realistic mirrors.
- **World:** a futuristic, everyday Japanese neighborhood: canals, poles with cables, small shops, elevated transport,
  holographic duel rings and discreet cyan/blue neon. Landmarks: lighthouse with the Great Clock, cable car, canal, bridges, shrine.
- **Interface:** dark translucent glass, geometric, with thin cyan or white borders and crisp sans lettering. In play, little of it and in the
  corners. Menus with the large 3D model, icon filters and short data bars. Amber for the current choice.

Accents: cyan `5fe0e6`, amber `ffb83d`, glass `101c2b` at 80 %, text `f2f8fb`, soft text `9fb6c6`, danger `ff6b57`, good `63d98a`.
Every test run uses `tools/godot.sh` or `tools/shot.sh`, which render on an invisible desktop and without sound.

## Architecture
`src/domain` pure rules (RefCounted, no nodes) · `src/application` use cases · `src/infrastructure`
files · `src/presentation` nodes. Dependencies only point towards the domain. Content lives in `data/*.json`.

## Contracts between modules
Part families: `tsubame`, `kamado`, `hanabi`, `shirasagi`, `komainu`,
`kitsune`, `namazu`, `silent` (their looks are described in the Karakuri section).

`KarakuriModel` (Node3D, `src/presentation/actors/karakuri_model.gd`)
- `build(families: Dictionary, kokoro_color: Color)`; slot as key, family as value. About 1.1 m tall.
- `play(anim: String)`: idle, walk, melee, ranged, guard, hit, wind, defeat, victory. Signal `anim_finished(anim)`.
- `set_broken(slot: String, broken: bool)` · `slot_position(slot: String) -> Vector3` (global).

`HumanModel` (Node3D, `src/presentation/actors/human_model.gd`)
- `build(look: Dictionary)`: `skin`, `hair_color`, `top_color`, `bottom_color`, `shoes_color` (hex);
  `hair` (short, long, ponytail, bun, spiky, buzz), `top` (haori, jacket, apron, uniform),
  `hat` (none, cap, straw_hat, headband), `accessory` (none, scarf, backpack, glasses). 1.6 m tall.
- `play(anim)`: idle, walk, run, talk, wave, cheer.
- `sit` and `perch` rest the hips at the height in `SEATS` and work out the legs from the body. The look carries `seated` so that
  coats and skirts do not go through the seat. Checked by `playthrough -- seated`.
- `every`: frames between poses; only people off camera are animated less often.

`CityBuilder` (Node3D, `src/presentation/world/city_builder.gd`)
- `build()`: geometry with collisions, sea, sky and vegetation. `point(id: String) -> Transform3D`, `has_point(id)`.
- Points: `spawn`, `workshop`, `bazaar`, `boutique`, `clinic`, `plaza`, `stadium`, `pier`, `shrine`, `lighthouse`,
  `cable_car`, `ramen` and `npc_01` … `npc_16`. `routes() -> Array[PackedVector3Array]` for pedestrians.
- `map_shapes() -> Array[Dictionary]`: `{kind: "road|water|building|park", rect: Rect2}` for the minimap.

Every model faces **-Z**. Units are meters.

### Screens and services
Autoloads: `Game` (`session`, `catalog`, `saves`, `start_new`, `load_slot`, `save_slot`, signals `changed`, `notice`) and
`Audio` (`play(sound)`: move, accept, cancel, buy, equip, repair, hit, heavy_hit, miss, break, wind, guard, skill, victory,
defeat, level_up, step, talk · `music(theme)`: title, city, battle, boss, final, ending, "" for silence).

Every screen is a full-screen `Control` created with `.new()`, fully navigable by focus (keyboard and
gamepad), with optional mouse, `ui_cancel` to go back and a `closed` signal. Folder `src/presentation/ui/`:
- `TitleScreen`: signals `new_game`, `load_requested(slot)`, `quit_requested`.
- `CreationScreen`: name, looks with a 3D model, kokoro and one of three karakuri. Signal `finished(name, look, kokoro_id, starter)`.
- `WorkshopScreen`: equipped parts and kokoro, inventory, comparison, levels.
- `ShopScreen`: `open(kind)` with `bazaar` (parts and kokoros, buy and sell) or `boutique` (clothes with a 3D fitting).
- `ClinicScreen` · `PauseScreen` (continue, save, load, controls, options, quit; signal `action(id)`) · `JournalScreen` (quests, choosing which one to follow).
- `DialogueBox`: `play(lines: Array)`, lines `[speaker, text]`, replaces `{name}`; signal `finished`; `ask(text, options) -> int` with await.
- `Hud`: `setup(map_shapes)`, `update_player(position, yaw)`, `set_markers(Array[{position, kind}])`, `set_prompt(text)`, `set_objective(title, text, distance)`, `toast(text)`.
- `ResultsScreen`: `open(report)`.
- `MapScreen`: map (`UiCityMap`) with stories and places; choosing one sets the destination, signal `travel(stop)` for the rickshaw.
- `UiPointers`: signs over people: `main`, `side`, `locked`, `goal` (diamonds) and `duel`, `shop`, `talk` (small). Out of
  frame, the one being followed stays as an arrow at the edge.
- `StreetGuide` (`explore/`): `path(from, to)`, a walking route with A* over 2 m cells on `map_shapes()`.
- `DialogueBox.ask(text, options, kinds)`: a story option is shown in full color, with an icon and a label.
- `UiSettings.fit_detail()`: with the smoother picture it caps the 3D world at 1.75 million pixels; text and menus use
  the full resolution. It also grades edge smoothing by the pixels drawn (four samples up to 2.5 million, two up to
  4 million, none beyond) and widens the step between levels of detail in the same proportion.

Destination: `GameSession.head_for(point)` sets `GameState.goal`; it is cleared on arrival or when a story is followed.

`BattleScene` (Node3D, `src/presentation/battle/battle_scene.gd`): `start(rival_id: String, seed: int)`, signal `finished(report: Dictionary)`.

### Languages
English (source) and Spanish. The English text is the key; the translation lives in `data/i18n/es_<module>.json`
(`{"English text": "texto en español"}`). Every visible text goes through `tr("...")` or `I18n.text(...)` **before**
being formatted with `%`, including data (names, descriptions, dialogue) and anything drawn in `_draw`.
Two different Spanish texts need two different English texts, since each English text has a single translation.
Screens refresh when the language changes. City signs are translated while the city is built (`es_signs.json`), so they
change the next time it loads.

## Visual quality bar
The reference images set the **level of finish**, never the content: robots, characters, places,
signs and interface are our own. Each round is scored from 1 to 5 at eye level and with the game camera.

| Criterion | Goal | Today |
| --- | --- | --- |
| Ink outline on buildings and nearby objects | thin, even lines, also inside the shape | 4.5 |
| Materials | joints, brick, plaster, wear and soft painted stains | 4 |
| Light | warm and cool gradients, corner occlusion, reflections in glass and water | 4.5 |
| Urban density | cables, pipes, signs, plants and equipment on every facade | 4.5 |
| Street life | varied people and robots in view from any point | 4 |
| Depth | layers: foreground, street, distant towers, misty hills | 4.5 |
| Robots | plates with volume, painted shine, thin panel lines, silhouettes with character | 4.5 |
| People | hands, clothes with folds, natural proportions and poses | 4 |

Polishing continues until no criterion is below 4 and the game holds 60 fps on the development PC.

The scores are those of the last round, the fourth, given by a reviewer who had seen neither the earlier scores
nor the earlier pictures, from renders at 1600 x 900 with four edge samples. Earlier rounds differed by half a
point on work nobody had touched, and in this one Ink, Light and Depth rose half a point untouched: half a point
is the noise of the method. No criterion is below 4, but the three that stood at 4 could not be told from 3.5.

What held each of the three down has been worked on since, and **no reviewer has scored it again**: the table
still shows the fourth round.

- **Materials**: every kind of tree has its own bark, the station's band has panels, joints and a stone foot,
  house plinths are coursed stone, shelf goods carry print and planter flowers have notched petals and an eye;
  arena floors are worn. Still plain up close: teapots, cups and cones in the windows, the drum of the cable
  pylon's base.
- **Street life**: the seven spots the round named have people near them. Of 136 views on a grid over the
  streets, 127 show three figures or more and none is empty, against 105 and 8 before; twelve are still thin,
  along the quay at its ends, on the north road and at (40, 0) looking west. The people added are mostly single
  standers: nobody was added walking or sitting, and nobody sweeps or carries more than a bag.
- **People**: hair is layered locks with a highlight from behind, a standing apron is two halves that follow
  the legs, the wave bends the elbow, clothes have hems, cuffs, pockets and turn-ups, and the stadium crowd has
  collars, bands, four lengths of hair and varied trousers. Known flaws: pocket strokes on a lifted thigh when
  leaning, the rear half of the apron swings back with the leg, trousers show through a jacket's back hem at
  full stride, a braid clears the arm by a millimetre when cheering. The dock's spectators were not judged.

Lapses the round found where the score is 4.5: collectible gears now have a closed outline, arenas are lit by
their own hour with haze and a backdrop of ridges, roofs and landmarks; robots far away are still plain boxes.

The sharper picture at 2880 x 1920, which draws without edge smoothing, was looked at in five street views:
ink lines hold, thin diagonals show mild stair-stepping. Nothing in motion has been reviewed.

### Feet on the ground
The floor that carries everybody is one slab at the level of the roads, and pavements, lawns, the canal's bank,
coloured paving and the duel rings are drawn up to a kerb above it. `CityLayout.lift(point)` tells how far:
`CityGround` and `CityDressing` record what they lay (`lay`, `inlay`), and the player, their karakuri, every
`Npc`, its karakuri and the riders are shown that much over their body. Kerb stones count only for whoever
stands still; walking, nobody steps up for one, and a foot goes through the stone for an instant. Over the whole floor the rule and the drawn ground agree within
12 mm in 97% of 247,000 samples, and within 4 cm in the rest (tufts of grass, covers and painted guides).
A person's rig is set down on the lowest point of its shoes in every pose.

### Nobody appears where the player looks
The street fills while the game goes on, for the town to open sooner. Whoever arrives at a place that is on
screen, or within 15% of its edge, and nearer than their sight, waits hidden until the player looks elsewhere
(`Npc.arrive`, `ExploreScene._watched`); a karakuri changes side, and a rider sets out, the same way. People for
the seats, meeting spots and rings of the first view are made ready on other threads while the town goes up
(`ExploreScene.SPARES`), and the loading card stays until they stand there. Left as it was: people are cut in
and out at 48 m (70 m for the cast), which shows on long streets, and somebody spoken to turns at once.

Nobody stands inside what is drawn: `tools/audit_people.gd` checks everyone who stands, every walking pair and
the player's karakuri along every shop front and landmark against a hollow copy of the drawn town.

Frame time on the development PC, full screen at 2880 x 1920, mean of 120 frames at five points of the town,
in runs taken in turn with the build before this round, so that both share the state of the machine: 11.2 to
18.2 ms in the sharper picture over seven runs (the build before: 11.2 to 18.6 ms) and 10.2 to 13.8 ms in the
smoother one over two (9.1 to 15.0 ms), against 16.7 ms for 60 fps. Run against run, the graphics card takes
longer than before at the plaza in the sharper picture in all seven, by 0.1 to 0.4 ms in five of them, and
about as much at the shrine in six; the stadium and the ramen stall are even and the first street a little quicker. The plaza and
the ramen stall pass 16.7 ms in the sharper picture in some runs, in this build and in the one before. Single
frames reached 31 ms in both builds. Entering the town takes 7.3 to 7.6 s, a second more than before (5.7 to
6.5 s): the loading card now stays until the people of the first view stand there, and people and trees have
more faces; how much each of the two costs was not measured.
Seven still frames of duels, taken on the order screen, cost the graphics card 10.4 to 13.3 ms each; they
were not measured again.
