# Zenmai: Wind-Up Heart, design and technical contract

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
bevels, panel lines, bolts and grilles; a dark gray inner frame visible at the neck, elbows, waist and knees;
pistons, ball joints and hands with fingers. Helmets with a visor or glowing optics, shoulder guards, weapon forearms,
sturdy legs with armored feet. Two strong colors per family plus metal. The kokoro glows in a hexagonal core
on the chest, and the winding key is a small mechanical piece on the backpack.
Avoid: traditional toy shapes, ceramics, lanterns, teapots, theater masks, round or smooth bodies.
Every design is original: no beetle or stag horns, no cannons over the head, no V-fin. Gold paint belongs to one family alone, Zenith; no other robot is yellow.
Families (internal id → visible name): `tsubame` → **Vector** (interceptor, cobalt blue and white), `kamado` → **Bastion**
(heavy armor, red and graphite), `hanabi` → **Salvo** (gunner, teal and orange), `shirasagi` → **Lance** (duelist,
white and light blue), `komainu` → **Colossus** (demolisher, olive green and steel), `kitsune` → **Specter** (stealth, violet and light
gray), `namazu` → **Dynamo** (electric, petrol and lime), `silent` → **Silent** (black and white, a single optical slit, no key).
**Zenith** (`zenith`, legendary, tier 5, never sold nor sellable) is warm white with gold on the edges and midnight enamel in the dials.
Its motif is noon: a sunrise crest, a sun around the kokoro and a whole dial behind the head whose rays grow toward twelve, the
counterpart of the broken one of the Silents. Right arm: a crystal emitter; left arm: the hour hand of a watch as a blade; legs: sun
kneecaps and a sundial gnomon on each calf. Every piece carries the motif, because it is earned one at a time and worn on other bodies.
The **Dawn** kokoro (`dawn`) is drawn as a sun with rays in place of a gear.
**Stray** (`nora`, tier 1, `found`: only the alleys give it, no shop sells it, though it can be sold and tuned) is a stray cat of odds and ends in three
faded paints, rust, denim and dirty cream: one ear folded over, one lens larger than the other, a tin can and a bottle cap for shoulders, a can
opener and a cap slinger for arms, two different legs, tape at the joints and a bedspring for a tail. Its row has `growth`: 0.2 a level where the rest
gain 0.05 (`Catalog.factor`), and its head is the only one whose effect grows with its level. It starts at some 80 % of the weakest first robot, is
one more of them at level 5 and stands beside tier 3 at level 10, always under Zenith (`content_test`, `balance_test`).
Starters: Vector (light), Bastion (heavy), Salvo (ranged).

## Combat
A duel of two is a timeline ordered by speed. Resource: **winding** (0 to 6). Every action costs winding; "Wind Up" restores 3.
Elements: `strike` > `shot` > `slash` > `strike` (x1.35 / x0.75); `spark` is neutral and steals winding.
You choose a target and a part. The player controls their own karakuri; friends act on their own.
A duel of teams goes by **rounds** (`Battle.by_rounds`, more than two fighters). At the start of each one everybody gets an order
(`begin_round`, `give`, `close_orders`; `BattleAI.order` for whoever is not the player) and then the blows land one after another in order
of speed (`next_order`, `carry_out`), guards first. Nothing is asked in between. An order that lost its aim meanwhile is mended by
`adapt`: another part of the same robot, or another robot if that one fell, or another action if the weapon broke; the banner says so.
Speed still pays: what a robot has over the mean adds up until it grants a second turn in a round. Haste brings one forward.
Who is who in a team duel is told three ways: a ring on the floor under every robot (`TeamRing`: whole and blue for the player's side,
double and red, cut in four, for the rivals), a name tag in the same color over whoever hits and whoever is hit
(`BattleOverlay.cast`), and the panel of the round with every order and its target.
Close-ups of a team duel look for a side where nobody else stands in the way (`BattleScene._clear_side`), and see the target over the
attacker's shoulder when there is none.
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
The AI winds up when it cannot afford a blow and only guards if it can still hit back next turn (`BattleAI`). A rival with `thief` in
`rivals.json` gives that much more weight to blows that steal winding; without it nothing changes. Only Luna's has it.

## Progression
Part level (max 10), kokoro level (max 15, unlocks a skill at levels 1, 5 and 10) and artisan level (max 30).
Currency: **ryo**. Repairs cost according to damage; Grandma Hisa repairs up to 50 % for free, so the player is never blocked.
The first win over a street rival pays half as much again (`FIRST_WIN_BONUS`): meeting everybody is worth more than farming one.
`tests/integration/pacing_test.gd` plays the story on paper: with every neighborhood story done once nobody has to repeat a
duel to reach a story gate. A new story duel is balanced by `balance_test`, which reads its level from the quest.

Besides its parts a karakuri carries one **gadget** (`data/gadgets.json`): a small passive bonus that never breaks and adds to that of the
kokoro. Eight are sold between levels 2 and 17; six come only from stories, among the neighborhood ones that used to pay just ryo.
One of them is no plain number: Luna's Crescent Key (`first_wind`) halves the time of the first wind-up its owner does by hand in a
duel, and only that one (half a turn of tempo when the duel goes by rounds).
Shops show what is still to come, with the level at which it arrives, and a level gained says what is new in them. Tiers open at levels
1, 4 and 8 (`Catalog.SHOP_LEVELS`); gadgets and clothes name their own level, so something arrives almost every level up to 17.
**Tuning**: the workshop raises a part one level for a quarter of its price, up to half the artisan's level plus one
(`GameSession.tune_limit`). It gives ryo a use after level 8 and lets a new part catch up. Parts given as prizes come tuned to that limit
and kokoros at half the artisan's level; shop parts and street spoils start at level 1.
The journal shows the reward of a story from the start, and finishing one that gives items opens the prize screen (`PrizeScreen`).
A story that gains a gadget later gives it, on loading, to saves that had already finished it.

### After the credits
`final` opens Aya's tea, Sora's rematch, Kagami's deliveries (`one_rota`) and a chain of six stories, each unlocked by the one before:
`someone_else` gives the kokoro Dawn, then `longest_day`, `hour_hand`, `first_light`, `keyhole` and `noon` give one piece of Zenith each
(legs, left arm, right arm, torso, head). Amane, the first clockmaker, took it apart and left a piece with every trade so that nobody
would have it all; each keeper duels for theirs. `content_test` keeps every piece above any other part of its slot, stat by stat.
Kagami's brother Ren is seeded before the final: at the lighthouse door (`quarterfinal`), in Dorobo's watch (`semifinal`) and in
`last_stop`, the letter that arrived a day late. `minute_after` is Luna's friendly duel: it asks for `final` and for her Register. Quest steps are saved by number: change one in place or add it at the end, never between.

## Exploration
40 loose gears (`GearHunt.SPOTS`: the first 30 generated by `tools/gear_spots.gd`, the last ten in back alleys; saves store
their order, so it only grows at the end). Every ten, a part. The wind-up rickshaw links the stops already visited.

Three more things are found by looking, all `StreetFinds`, taken with the interact key and saved by number:
- **Old Cup posters** (`PosterHunt`, 12): one print and one line of the Cup's past each, on alley walls. A part at 4, 8 and 12.
- **Scrap crates** (`ScrapHunt`, 10): a part each, at level 1 (`GameSession.SCRAP`): the five Stray ones and five first-tier ones.
- **Stopped street clocks** (`StreetClocks`, 8): stuck at 11:11 until wound on `WindDial` (three turns of the key as the hand
  crosses the mark, one lost for each miss). From then on they tell the player's own time.

A sign shows them from 11 m, and whoever asked for them tells the way to the closest one left (`ExploreScene._hint`).

`CityLayout.POSTS` holds where the people of the outer quarters stand: six hosts with errands and the street rivals 17 to 22,
and Luna by the canal with Nobu on the quay.
They are kept apart from `points` so that the seeded dressing does not move. Nowhere on foot is much more than 40 m from
somebody with something to say or do.

Quest steps: `talk`, `battle`, `find` (one of `QuestLog.FINDS`: gears, posters, scraps or clocks), `beat` (street rivals, any `count` of a list; the guide leads to the next one
and wins from before count) and `deliver` (against the clock; when time runs out, you pick it up again).
Saves store the step number, so a released quest only grows at the end: change a step in place or append, never insert.
A step may end in a `choice` (`prompt`, `options` with their own `lines`): it changes what is said, never the outcome.
A choice with a `note` is remembered as `note:key` in `GameState.notes`, with the `key` of the option taken, so people can speak of it
later; an option with `stay` leaves the step as it was, to be asked again.
A line written `[speaker, text, quest]` is only said once that quest is done, so finished stories show up in later scenes.
A quest with a `page` leaves a page of Aya's notebook in the journal when it ends. Rivals have a `victory` line for when
they win, street rivals a `rematch` greeting, and `look_of` borrows another rival's look.

Shops: the four around the plaza (workbench, parts, clothes, repairs) and seven branches in other quarters that ply
the same trades under their own names (`CityLayout.BRANCHES`, `Cast.TRADES`): Second Wind Spares on the west
street (parts), Slipway Fitters on the quay (repairs), The Pit Stop north of the plaza (a workbench, without
Grandma's free patch-up) and Needle & Tide on the east street, between the cable car and the lighthouse
(clothes). A branch takes over a lot the layout already has, so the rest of the town keeps its dice.
Stock is the shop's own (see "Whose goods"); prices, repairs and saves are those of the trade.
The Stopped Kettle, on the north-west street, repairs; Lost & Wound, behind the stadium, sells parts; Blue Vat, on the
lane north of the plaza, sells clothes. They wind up the edges of the map, where there was nobody to call at.

Whose goods: two shops of one trade never sell the same thing. `data/shops.json` gives each its families of parts, its
kokoros, its gadgets or its clothes, and `sells`, the line the map shows under it. `Catalog.seller(id)` tells who sells
something and the shop screen, the news of a new level and the advice after a defeat all ask it; `GameSession` refuses
what is bought at the wrong counter. What is priced must be in exactly one shop, and every shop has something for level 1
(`content_test`). Free clothes are nobody's goods, and what is in the closet can be worn at any clothes shop.

### The tide and what turns with it
The town has one more clock: `Tides.number(play_seconds)`, a tide every 12 minutes of play, in four phases (low, rising,
high, falling). Everything below is a pure function of that number and a name (`Tides.dice`), so nothing has to be saved
to bring the same tide back, and a test can ask for any tide it wants. What the player did *in* a tide is kept in
`GameState.tide_log` and thrown away when the number changes (`TownLife.page`). `TownLife`, held by `GameSession.life`,
owns the rules; `Pastimes` is the one node of the street that knows them, and `ExploreScene` only asks it what is near.

- **Fishing** (`fishing_spots.gd`, `reel_line.gd`, `Reel`). Seven posts with a painted fish: two piers, the quay wall,
  the rocks under the light and three on the canal. A post gives three bites a tide; which of the twelve fish
  (`Tides.FISH`) depends on the water, the phase and sometimes the post: two legends bite at one post in one phase only.
  The line is played by hand: strike when the float goes under, hold to reel, let go while the fish runs or the strain
  parts the line (`Reel` is the whole rule, and a test plays it with a patient and a stubborn hand). A catch pays a few
  ryo by length; a first of its kind pays xp and fills the fish log, which gives a garment at 4 kinds, a gadget at 8 and
  a purse and a dye at 12.
- **Tide boards** (`tide_boards.gd`). Four boards (plaza, quay, park, forecourt) with a dial that shows the phase. Each
  tide asks for three errands out of five kinds: land a named fish, land a long one, bring a fresh photograph, win a
  street duel, walk a round of three places. They count whether the board was read or not and pay on the spot: ryo and
  one stamp each, one stamp more for all three. A tide can pay 520 ryo by line and 720 in all at the very most
  (`life_test` holds it under what one side story pays).
- **The peddler** (`peddler.gd`). Six tides in ten he is at one of five corners, a different one each time; the notebook
  says only that he was seen. He packs and unpacks where `_watched` says nobody looks,
  from any distance, and is drawn as far away as his cart: the long lens reaches both. He takes stamps: a dye, trousers,
  sneakers and two gadgets that no shop sells (price 0, `found: true`, so they are neither free at the start nor anybody's stock), a
  bottle when there is no riddle in hand, or a purse.
- **Riddles in bottles** (`buried_caches.gd`). The first fish, and every third after it, brings up a bottle while no
  riddle is in hand. The riddle names a place and nothing marks it: the prompt to dig exists only for whoever stands
  within a meter and a half of the spot *with that riddle*. Seven of them, in order; the open tin box stays where it
  was dug. They pay 120 to 400 ryo and a thing each: garments, a gadget and two parts. Every spot is inside the limits
  of the town and `playthrough.gd -- tides reach` walks to each with the stick held: riddles come in order, so one
  that cannot be stood on would close all the ones after it.
- **The album** (`camera_lens.gd`). `C` raises a box camera: the view goes to the eye, `Shift` changes between three
  lenses and the shutter keeps the best subject in the frame. Eighteen subjects: eight sights, seven that move
  (a pigeon, pigeons on the wing, a sweeper, a rider, a bout, a duelist, the karakuri) and three that have to be
  earned first (a clock wound again, the peddler's cart, the bell). One to three stars for being in the frame, centered,
  and filling it; a page can be taken again for a better one. The first plate of a subject pays 15 ryo and 8 xp; 6, 12
  and 18 pages give a dye, the camera to wear and a gadget. The lens sees through the walls that close the town, and
  through nothing else: whoever stands in front hides a subject (over 60 % of it), and a plate with a quarter of it,
  or of the whole frame, behind people or robots gets one star at most.
- **The tide bell** (`tide_bell.gd`). Under the clock tower, on its seaward side, hangs a bell green with salt. Its frame
  has four hollows: 8 kinds of fish, 5 riddles, 12 pages of the album, 12 stamps ever earned (`TownLife.SEALS`). With
  all four it rings: 500 ryo, 200 xp, a gadget, and from then on the bell is bronze, flies its pennants and rings
  whenever asked.

The notebook has a third tab, Discoveries (`Discoveries`): this tide with its errands, the fish log, the album, the
riddles, the bell and Luna's Register. A page is `???` with one line of rumor until its thing has been met, and a fish, a subject or a
riddle not yet found is never named.

### Luna and the 11:11 Register
Luna stands at the canal steps (`CityLayout.POSTS`), between the water and the lighthouse clock. `Chronicle`, held by
`GameSession.chronicle`, owns what she knows; there is no field of its own in the save, only `notes`.
- `register` opens after `pier_seven` and has no duel. Three stopped clocks wound (those wound before count), then Knot, a
  karakuri back from the harbor without a voice, whose habits are observed at Nobu's mooring and on the pier, then a
  choice: a Perpetua heart, or its winding by hand. Both pay the same, and Luna and Nobu speak of either without a verdict.
- The Register is a page of Discoveries: what each of the eight streets was doing at 11:11 and, once its clock is wound,
  what has changed there (`Chronicle.ENTRIES`, in the order of `StreetClocks.SPOTS`).
- Once met she can be asked what she has noticed: one thing left undone (`HINTS`), once a tide at most, never the same twice.
- Some tides she carries a lantern (`Chronicle.lantern`).
- What she is stays open: no line says human or karakuri, and nobody sees her wound. She neither sells, repairs nor courts,
  and says nothing about Aya or the Great Clock that the story has not said.

## Saving
From the pause menu at any point while exploring, with 3 slots plus the automatic slot.
`GameState.autosave` starts at `ASK`: nothing saves by itself until the player agrees, and they are asked after the first
duel. Every automatic save goes through `Game.autosave()`, which reads the file back and emits `autosaved(ok)`; `UiSaveBadge`
shows the gear while saving and then a tick or a cross. The game does not save during combat.
What turns with the tide is saved as `fish`, `photos`, `caches`, `riddle`, `stamps`, `stamped`, `tide_log`, `bell` and
`notes`; a save without them loads as a town where none of it has been touched.

## Art direction
Sets **how things are drawn**, not what is drawn: robots, characters, city, shops, signs,
brands and interface belong to Zenmai. No names, silhouettes or logos from other games or series.

- **Rendering:** 3D anime NPR. Base, mid shadow and a sharp rim light still read at a glance, with soft edges between them and
  wide, soft shadows. Each surface answers as what it is made of (see Materials). Fine grain only close by, and faint.
- **One sun:** `Toon.sun_direction` gives it and `CityMaterials.set_sun`, called by `apply_sky`, tells the surfaces and the leaves; sky,
  water, canal mirror and `Atmosphere` take it when they are built. Robots have the direction written in `toon.gdshader`, so a new
  hour for the town changes it there too.
- **Outlines:** thin, clean and dark, warm charcoal `2b2430` (`251f2b` on the town), never pure black. Pronounced on characters and robots;
  in the background they thin out and fade with distance through atmospheric perspective.
- **Light and color:** a warm afternoon sun, a sky that goes from deep blue to pale at the horizon, lit clouds and thin
  cirrus above them. Far things melt into that horizon, warmer toward the sun. Slightly desaturated surroundings (warm grays, muted
  brick, soft greens) so that protagonists and robots stand out (yellow, orange, red, blue, metallic white).
  Shade is blue from the sky above and warm from the pavement below, darker in corners, joints and under ledges.
- **Materials:** hand-painted architecture and streets, with grain that is only felt close by. In `city.gdshader` every kind of surface has its
  roughness (`rough`), what it reflects head on (`glint`: near 4 % of white for stone, 9 % for lacquer, its own color for
  bare metal) and a shallow `relief` in joints and grain, which widens with distance so that it never sparkles. One highlight of the
  sun, as wide as the surface is rough, serves them all. Robots are lacquer over bare metal: `gloss` in `toon.gdshader` is
  how polished they are, and with `metal` the grays of frames and rods are steel. White armor is lifted
  by 18 % in the shader, so that it stays white under the exposure of the grade. People are lit the same way in
  `human.gdshader`: light turns round the form, sky and pavement fill the shade, and each thing has a highlight as wide as
  it is rough (`rough`, `shine`), with a soft edge of light on fibers (`fuzz`). They were once flat cel color without gloss, and
  beside the robots they looked unfinished: never take the volume out of them again.
- **Grade:** `Toon.grade` serves the town, the duels and the 3D of the screens. ACES at exposure 0.86, then `Toon.film()`, a table of
  colors made in code for what ACES gives: teal in the shade, warm light, highlights that bend before they burn.
- **Air:** `Atmosphere` hangs shafts of light over chosen places and keeps dust, petals and sea mist around the camera. The
  vertex shader moves all of it, so it costs nothing in script, and next to nothing on the card.
- **What light costs:** reading shadows is the dearest thing in a frame. Blending their splits reads them twice (2 ms on an Adreno
  X1-85). The clouds move, so the sky's own light is painted again in every frame: at 32 it looks like 128 for 2 ms less.
- **Reflections:** water reflects the real scene (`WaterMirror`, only near the water and 960 pixels wide), bent by its waves, and farther off
  the painted sky; its own color goes from turquoise by the banks to deep blue. Everything smooth enough
  within 60 m reflects a fixed panorama (`sky/street.png`, baked without the grade) and over it the sky painted by `hdri_sky`, more at
  a grazing angle; robots, a sky and a ground painted in their shader: after big changes to the city, bake it again with
  `tools/shot.sh res://tools/bake_street.gd -- bake` and an import. Always soft, never a mirror.
- **World:** a futuristic, everyday Japanese neighborhood: canals, poles with cables, small shops, elevated transport,
  holographic duel rings and discreet cyan/blue neon. Landmarks: lighthouse with the Great Clock, cable car, canal, bridges, shrine.
- **Interface:** dark translucent glass, geometric, with thin cyan or white borders and crisp sans lettering. In play, little of it and in the
  corners. Menus with the large 3D model, icon filters and short data bars. Amber for the current choice.

Accents: cyan `5fe0e6`, amber `ffb83d`, glass `101c2b` at 80 %, text `f2f8fb`, soft text `9fb6c6`, danger `ff6b57`, good `63d98a`.
Every test run uses `tools/godot.sh` or `tools/shot.sh`, which render on an invisible desktop and without sound.

## Architecture
`src/domain` pure rules (RefCounted, no nodes) · `src/application` use cases · `src/infrastructure`
files · `src/presentation` nodes. Dependencies only point toward the domain. Content lives in `data/*.json`.

## Contracts between modules
Part families: `tsubame`, `kamado`, `hanabi`, `shirasagi`, `komainu`,
`kitsune`, `namazu`, `silent` (their looks are described in the Karakuri section).

`KarakuriModel` (Node3D, `src/presentation/actors/karakuri_model.gd`)
- `build(families: Dictionary, kokoro_color: Color)`; slot as key, family as value. About 1.1 m tall.
- `play(anim: String)`: idle, walk, melee, ranged, guard, hit, wind, defeat, victory. Signal `anim_finished(anim)`.
- `set_broken(slot: String, broken: bool)` · `slot_position(slot: String) -> Vector3` (global).

`HumanModel` (Node3D, `src/presentation/actors/human_model.gd`)
- `build(look: Dictionary)`: `skin`, `hair_color`, `top_color`, `bottom_color`, `shoes_color` (hex);
  `hair` (the styles in `HumanHair.STYLES`), `top` (haori, jacket, apron, uniform, and for the cast tshirt, blazer,
  hoodie, vest), `bottom` (trousers, short, skirt), `shoes` (trainers, boots, loafers),
  `hat` (none, cap, straw_hat, headband), `accessory` (none, scarf, backpack, glasses, register), `body` (m, f). 1.6 m tall.
  Optional, for somebody in particular: `streak` (hair), `eyes`, `earrings`, `tights`, `trim` (the shoulders of a
  jacket) (hex), `cuffs` (`rolled`), `hood`, `crop` (a jacket cut at the waist), `cargo` (pockets on the legs)
  (true), `belt` (`pouch`, `tools`) and `hold` (`tablet`). No shop sells these, and no save needs them: a look
  without them is drawn as before. Faces from `HumanParts.TOWN_FACES` on are never drawn for passers-by.
- A body is not turned on a lathe: `HumanBody` holds one table of cross-sections for each trunk (`TRUNK.m`,
  `TRUNK.f`) and limb, drawn with `MeshKit.form`. What differs between a feminine and a masculine body is in those
  tables and nowhere else; clothes are the same tables with ease added (`HumanBody.worn`), so a garment fits
  whoever wears it. The head is such a form too, with the face (`HumanFace`) laid flat on its front, and hair
  (`HumanHair`) is a cap with flat pointed locks on it (`MeshKit.strand`). Joints and bone lengths are a contract
  with the animations: change a silhouette in a table, never a joint. The six of the main story are on the sheet
  `preview_actors.gd -- heroes` (`heroes_back`, `heroes_faces_0`, `heroes_moves`).
- What is sewn on a garment is cut on it: pockets, flaps and patches are sheets that follow the cloth
  (`HumanBody._flap_pocket`, `_patch`, over `HumanBody.Outer`), never boxes set in front of it, which float on one
  body and sink in another. On an open coat they go between its edge and the straps of a pack (`Outer.aside` moves
  the straps out of their way). An apron hangs like a skirt, on the same bones, over trousers too.
- Faces have their volume in the light: `Toon.RELIEF` lists the rises and hollows (sockets, nose, cheeks, lips, chin),
  baked once into a small picture that `human.gdshader` bends the normal with. The mesh (`HumanParts._features`) only
  has their outline, for the profile; carve them there and the painted eyes warp.
- Legs give way to what is worn over them. Thighs and seat are written 4.5 cm further away in depth (`yields` in
  `human.gdshader`, and the same in `outline.gdshader`), so a leg that swings forward stays under the hem of a shirt
  or a coat; their shadow does not move. Depth cannot help the outline seen from the side, so there the cloth of a
  swinging thigh turns back a little about the knee (`HumanModel._bend_limbs`), and no joint moves. More than that and
  the seat stands out behind. Trousers go into a boot, and a boot is one form from the foot to its top.
- A face is a picture laid flat on the front of the head, 25 cm wide and 29.5 cm high (`HumanFace.SPAN`): what is
  drawn in its square is seen `TALL` times as high as wide, which puts the eyes four tenths of the way up the head
  and leaves a whole cheek between them and the chin. Lower, and the features crowd at the bottom of a wide blank
  ball. What follows the features is measured on the picture too: the tip of the nose in the mesh, the shades and
  `Toon.RELIEF` in the shader, the points of a fringe.
- The six of the story have a picture of their own: a PNG in `assets/faces/` named after one of them
  (`HumanFace.PAINTED` by row of `FACES`, and `hero` for the look a new game starts with) is used instead of what
  `HumanFace` draws, with skin under whatever is clear. `tools/paint_faces.gd` paints all six from a table of
  measures, one row a face, so a face is changed there and painted again; one painted by hand in the same place
  works as well (`tools/face_templates.gd` writes the drawn faces and a guide to `artifacts/faces/`; the steps are in
  `assets/faces/README.md`). Everybody else, and a player who changes skin, hair color or body, keeps the drawn face.
- Everybody's head is `HumanParts.SKULL`. Tobi and Luna have one of their own: `MOLDS`, by row of `FACES`, says how much
  wider it is at each height, how much lower the chin and how high the crown, and head and hair go through the same mold
  so that neither comes out of the other. Tobi laughs with his eyes closed and opens them now and then, and to talk.
- The picture does not move; `human.gdshader` moves it. `face_at` bends where it is read, by the instance uniform
  `mood` (lids, smile, mouth, brows), so every face, painted or drawn, blinks, talks, laughs and raises its brows
  without a second picture: `HumanModel._feel` decides when. `HumanFace.manner` says where the lid of a look ends, so
  that low brows stay when it closes, and whether its mouth is open. `HumanModel.still` stops all of it, for stills that must match.
  Only heads get `mood` (a variant of the shader, `Toon._with`): the engine has room for about 4000 meshes with an instance uniform, and
  a full town of people in pieces has more. Past that it only prints errors, which `tools/shot.sh` cuts to 60 lines.
- Hair hugs the skull: every lock is placed with `HumanHair.on(azimuth, elevation, reach)`, on a volume a
  centimeter off the head (`REACH`) that goes in under it at the nape, and what hangs beside the face reads the
  width of the head from `HumanParts.SKULL` (`beside`). A head of hair wider than that makes the head look big
  before it looks like more hair. A braid is not the head's: it lies on the collar and the shoulder and is
  drawn with the trunk (`HumanParts._plait`). Hats are fitted with `HAT`, and `_press` puts the hair inside
  them. All twelve styles from four sides, and under each hat: `preview_actors.gd -- hair_front_0` (`hair_side_0`,
  `hair_back_1`, `hair_above_0`, `hats_front_0`...; six styles a sheet, so `_0` and `_1`).
- Folds are of two kinds. Where cloth gathers (above the elbow, over the cuff, over the shoe) the garment has
  rolls in its sections (`HumanBody.ROLLS`), which show in the outline. Everywhere else the relief is a texture,
  `assets/cloth/folds.png`, sculpted by `tools/bake_cloth.gd`: the shader bends the normal with it, so folds take light and
  shade, and `gathers()` says where and how deep by garment. `_cut_as` leaves the kind (`HumanParts.Cut`) and the side in
  the UV. No fold is painted as a line. What each thing is made of (skin, leather, knit, denim, nylon, cotton: the
  constants of `MeshKit`) goes in the alpha of the vertex color, set with `MeshKit.stuff` before
  drawing. What shares the material without a cut (pigeons, kites) gets no folds. What has no band at its hem hangs straight from the hips (`HumanBody._hang`).
  Keep them few, long and shallow, and only where cloth bunches: more than that and everybody looks slept in.
- A skirt (`HumanBody.skirt`) is cut on the trunk it is worn over, with a band that hugs the waist, and
  bends on a skeleton of the chest, the hips and both thighs that `HumanModel._hang_skirt` poses, so it covers the lap
  on a bench and on a bicycle. The hem of a shirt that hangs free bends in the same way, only on those who sit (`_hang_hem`). Shirts are drawn in to go inside the band (`_tuck`).
- A haori (`HumanParts._haori`) is one shell from the shoulders to the hem, cut on the trunk like any coat, with one
  flat band (`_ribbon`) along its whole edge: up a front, round the neck, down the other. It hangs on the bones of a
  skirt (`HumanModel._hanging`): on the chest down to the waist, on the thighs below it; its back has bones of its
  own, which lie on the leg that is further back. Never split it at the hips to follow the legs: that shows as two coats. Its folds are measured before
  it bends (`Cut.COAT`, `CUSTOM0`), across the trunk above and falling below. Over a skirt it is cut short. Its sleeve
  is one piece too. A scarf (`_scarf`) is made of the same flat strips: two turns that rest on the shoulders outside
  of the collar, and two ends side by side on the right of the chest, where neither hair nor the braid lies.
- An arm or a leg is one skin from the shoulder to the hand, and one sleeve over it, with no joint in sight.
  `HumanBody` still writes its halves apart, each measured on its own joint; `HumanBody.Limb` joins the sections of both
  into one loft, and `MeshKit.bend` gives its vertices to three bones: the upper joint, the lower one, and one between them
  that turns half as much and grows with the angle, as the cut between two pipes does, or the bend would pinch. The
  joints are the nodes they always were and `HumanModel._bend_limbs` copies them to the bones, so animations know
  nothing of this. What is rigid at the end, fingers or a shoe, is a mesh of its own on the lower joint. The shader
  measures folds and weave on the limb before it bent (`CUSTOM0`), or cloth would swim. For a picture of half a limb:
  `show_halves`. For the points of a posed person: `ActorRig.points`.
- A sleeve grows out of its garment, with no line at the shoulder. Above `Limb.CUFF` its rings open into an armhole on
  the trunk (`ARMHOLE`, `Limb.trunk`: the `Outer` of that torso), as a smooth curve between the two. Each vertex of it is a
  part that is the arm's and a part that is the trunk's; `shoulder.gdshaderinc` turns the second back as far as the arm turns
  (`HumanModel._sew`), so the curve is exact in every pose. Bones alone crushed it under a raised arm. The outline needs the
  same shader, and only arms carry these instance values, for the renderer has room for some 4,000. Bands of color go on
  round the sleeves by themselves at the heights of `Outer.level`. Where sleeve and trunk differ in color, `MeshKit.dye`
  paints the inside of the `_armhole` like the sleeve, or both show through each other. `dye` cuts the cloth along planes:
  that is how a yoke, a side panel or a stripe has a clean edge.
- Nothing worn over the clothes is placed by numbers of its own. `HumanBody.top` returns the `Outer` of what is
  worn, and a strap, a pack, a bag or a belt pouch asks it where the cloth is (`at`, `out`, `over_shoulder`,
  `hung`) and lies there as a flat `MeshKit.band`; cloth under an open garment, whose sleeves are not its own, is `Outer.sleeve`. An open
  coat is a shell whose open edge is given in meters from the middle (`MeshKit.shell`, `LoftSurf.edge`): lapels
  (`_lapels`) and the collar (`_collar`) start from that edge, so they cannot stand apart from the coat.
  Seen in `preview_actors.gd -- gear_0_front` (`_left`, `_back`, 0 to 3) and `tops_0_front` (`_side`, `_back`).
- `tools/compare_people.gd` lays the sheets `match_front_0`... beside reference drawings, which are not in the
  repository: its header says where they go.
- Hands rest where the body is: `HumanModel._hip_out` and `_back_out` are measured from the trunk and feed the
  postures (pockets, hand on the hip, hands behind the back). Each posture on ten people: `pose_0_a` to `pose_9_b`.
- `play(anim)`: idle, walk, run, talk, wave, cheer.
- `sit` and `perch` rest the hips at the height in `SEATS` and work out the legs from the body. The look carries `seated` so that
  aprons and skirts do not go through the seat; `Cyclist` sets it for a skirt, which then has shorts under it. Checked by `playthrough -- seated`.
- `every`: frames between poses; only people off camera are animated less often.

**Stairs.** The body climbs a smooth ramp; the feet do not. `CityStairs` describes each flight (shrine, lighthouse,
station) from the same constants that draw it, and tells where a tread is and where on it a shoe fits. `StairGait`
gives every step a foothold: the standing foot stays on its tread, the other passes over the edge with a bent knee,
and the stride stretches to whole treads. The hips follow on a damped spring, low enough for both feet to reach.
Standing still is the level pose on one tread: both feet keep to it, the pair moves as one off its edges and the model
is shown over its feet, up to 24 cm off its body, so nobody crouches or crosses their legs by a nose. At an angle to
the steps a foot takes any clear place on a tread and goes along it back to its own side, with shorter strides. A foot
left out of reach by a run comes after the body close over the noses. Only rigs that are given `stairs` (player and
companion) use it, and it fades out on level ground. People are slower on steps, the more so the steeper they are.
`tools/preview_stairs.gd` measures how far soles sink, float and slide; add `shots` for stills, `flat` to compare
without the gait, `slant` to cross the steps at an angle (`slant run` at a run), `stand` to stand about their edges,
`as=<family>` for another karakuri. A new stair needs an entry in `CityStairs`. Known: a karakuri with wide feet still
clips edges for a few frames, up to 20 cm on the five high steps of the lighthouse; whoever stops short going down at
about 60 degrees to the way may leave a shoe in an edge for a fifth of a second. Nobody has watched it in motion, only
in stills.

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
- `ShopScreen`: `open(kind)` with `bazaar` (parts, kokoros and gadgets, buy and sell) or `boutique` (clothes with a 3D fitting); `place`, set before, is the shop whose goods it shows.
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

### Updates
Autoload `Updates` (`src/presentation/updates.gd`): `state`, `version` on offer, `installed`, `install()`, `open_page()`,
signal `changed`; `TitleScreen` is the only one that shows it. It only works in exported builds whose
`application/config/version` is a version: the repository says `dev`, and `release.yml` writes the tag there.
- `ReleaseFeed` picks the newest final release that already has the package of this build (system and architecture). A
  release is published some minutes before its files are attached; until then the one before is offered, or none.
- The package is the same zip that people download, whole. It is kept in `user://updates`, goes on from where it was cut, also after closing the game,
  and is checked against the SHA-256 that GitHub gives for it, once downloaded and again just before it is used; a damaged one is downloaded again.
- `UiUpdateNote` is the corner note of the title (download, or why it must be done by hand) and makes the card that asks and
  the one that waits; `preview_ui.gd -- title_update` pictures them all. No loose text over the picture.
- `UpdateInstaller` renames the running program to `.old`, puts the new one in its place and the game restarts; the next
  start removes the `.old`. If the folder cannot be written, or macOS runs the app from a read-only copy because it was
  never moved out of Downloads, the menu offers the releases page instead.
- `-- update-from=<zip>` puts a local package in place and restarts. The release workflow tries it so on each system.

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
  arena floors are worn. Since then the goods in the windows, the doors of the plain stores, the barrel, the
  street cabinet and the newspaper box were built again; the piers of the rail have striped bands, a hatch, a
  conduit and their number, the stadium's ticket windows frames, grilles and price boards, and the charger
  vents, seams and a socket. Still plain up close: the blinds of the mid-rise fronts, flat and very white in
  the sun, and the rooms of the optician and the florist, which are thinly stocked.
- **Street life**: the seven spots the round named have people near them. Of 136 views on a grid over the
  streets, 127 show three figures or more and none is empty, against 105 and 8 before; twelve are still thin,
  along the quay at its ends, on the north road and at (40, 0) looking west. The people added are mostly single
  standers: nobody was added walking or sitting, and nobody sweeps or carries more than a bag. Since then
  whoever stood alone with empty hands strolls, keepers have customers and seven shops stand away from the plaza
  (see "A street with reasons"); the grid of views was not counted again.
- **People**: hair is layered locks with a highlight from behind, a standing apron is one cloth that bends
  with the legs, the wave bends the elbow, clothes have hems, cuffs, pockets and turn-ups, and the stadium crowd has
  collars, bands, four lengths of hair and varied trousers. Known flaws: pocket strokes on a lifted thigh when
  leaning, trousers show through a jacket's back hem at
  full stride, a braid clears the arm by a millimeter when cheering. The dock's spectators were not judged.

Lapses the round found where the score is 4.5: collectible gears now have a closed outline, arenas are lit by
their own hour with haze and a backdrop of ridges, roofs and landmarks; robots far away are still plain boxes.
The first painted shine of a karakuri's plates, flat white bands, read as a wet reflection in street sun and was taken down (since then `gloss` is polish, not the strength of a band, and 0.5 is right again; `rim` 0.3 to the shader's floor of 0.18 in `KarakuriModel`, and plates are tinted `PAINT`, a little under full white): the color of a plate now holds across it and the highlight is a
soft band. Not scored again.

The sharper picture at 2880 x 1920, which draws without edge smoothing, was looked at in five street views:
ink lines hold, thin diagonals show mild stair-stepping. Nothing in motion has been reviewed.

### Feet on the ground
The floor that carries everybody is one slab at the level of the roads, and pavements, lawns, the canal's bank,
colored paving and the duel rings are drawn up to a curb above it. `CityLayout.lift(point)` tells how far:
`CityGround` and `CityDressing` record what they lay (`lay`, `inlay`), and the player, their karakuri, every
`Npc`, its karakuri and the riders are shown that much over their body. Curb stones count only for whoever
stands still; walking, nobody steps up for one, and a foot goes through the stone for an instant. Over the whole floor the rule and the drawn ground agree within
12 mm in 97% of 247,000 samples, and within 4 cm in the rest (tufts of grass, covers and painted guides).
A person's rig is set down on the lowest point of its shoes in every pose.

### Nobody appears where the player looks
The street fills while the game goes on, for the town to open sooner. Whoever arrives at a place that is on
screen, or within 15% of its edge, and nearer than their sight, waits hidden until the player looks elsewhere
(`Npc.arrive`, `ExploreScene._watched`); a karakuri changes side, and a rider sets out, the same way. People for
the seats, meeting spots and rings of the first view are made ready on other threads while the town goes up
(`ExploreScene.SPARES`), and the loading card stays until they stand there. Left as it was: people are cut in
and out at 48 m (70 m for the cast), which shows on long streets. Somebody spoken to turns to the player over a
few frames, and their karakuri looks up from where it stands (`Npc.face`).

### Who a rider brakes for
Whoever is on the road ahead or crossing it: the player and their karakuri, another rider, a stroller. Not a
stroller who keeps to the pavement beside the lane, walking the way the road goes or stopped at a window
(`Npc.keeps_off`, asked through `Traffic.walker_near`): the rider passes, no nearer than 0.62 m between the
line of the road and them (0.82 m for a cargo trike), and 0.15 m more for their karakuri. Before that a rider
behind somebody strolling 0.7 m off its lane rode at their walking pace until their ways parted. Watched for
ten minutes at six places, the nearest a rider came level with a person was 0.70 m between centers, and
1.65 m with a karakuri; none overlapped. Riders stand or crawl as rarely as before (under 1.5 m/s in 1.8% of
samples, against 1.9%).

### Open fronts
Shops are seen into, not walked into. The four plaza shops lost their glass and show a room behind each bay;
the seven branches are one open room each, with the keeper behind the counter (`<id>_counter`), called at from
the pavement across it; and 18 of the 50 plain stores, chosen by a dice of their own per lot, open onto a room
stocked after their sign (`CityInteriors`). A lot stays solid: a branch is felt as its counter (1.3 m: seen and spoken
over, and above the 1.18 m a running jump reaches, which `playthrough -- shops` tries at each one), its walls and the place its keeper has (`CityCollision`), and its occluder begins behind the room
(`CityLayout.OPEN_DEPTH`). Before a front that is seen into stands nothing taller than its sill: a board where
another store has a vending machine. Only who sells food sets produce out on the pavement (`CityBuildings.FRESH`);
the rest have a delivery of cartons there.

### A street with reasons
Whoever stands has a reason to. The two karakuri in a ring fight in bouts with a breather between them
(`Sparring.landed`, `rested`), and the people round it answer: a few cheer a blow that lands, most of them the
one that ends a bout, some talk it over in the breather, and nobody cheers otherwise. Two who stand face to face
take turns talking (`Npc.chat`), as do a keeper and the customer at a branch counter; somebody alone is on a
call or has a word for their karakuri, or waits and looks up and down the street (`looks_about`); every other
one with nothing in their hands strolls the town instead. A waver greets whoever comes by, once
(`greets`). Strollers stop at a shop front now and then, take a step toward it, look, and walk on
(`Npc.browse`, `CityBuilder.shop_fronts`).
Whoever comes upon somebody brakes in the last step (`Npc._share`) and stops for good, and `ActorRig.travel` closes the
legs only once the body has halted: nobody slides.
A quick stroller stays behind a slower one (`Traffic.queue`). A stroller's karakuri walks at their right and tucks
in behind while somebody is at or near that side; the karakuri of whoever stands keeps off the walks (`in_the_way`)
if there is any other side.

### Cleaning robots
`Sweeper` works the spots its `Beat` felt out: 0.62 m of room along the way, 0.78 m to turn. Its arm reaches 1.12 m, so it is
held out only where that much is free and held up elsewhere; on the way it points straight ahead.

### Pigeons
Fifty-one of them (`Pigeons`): eight on the plaza, nine smaller flocks of two to five on quiet open ground
about town, and three flocks in the air, of five, five and four. A flock on the ground pecks, looks about and
walks a few steps until somebody comes too near: the player at 2.4 m (3.7 m at a run), their karakuri at 1.5 m,
a rider at 2.4 m, a stroller or a stroller's karakuri at 0.8 m. Then it goes up, the nearest bird first, flies
together to another of its places 20 to 95 m off and at least 14 m from the player, comes down there and stays
until it is come upon again; come upon somewhere else, the flock of the plaza tries the plaza first six times
in ten.

The flocks in the air fly where they are seen from the street. Each next stretch goes to a place before the
player that their eye has a clear line to, 5 to 13 m up over a street or a square and under the upper edge of
the picture (`_sight`); a flock that has flown past banks round on an arc of 7 to 11 m to come by again, and
where it finds no such place it flies on over the roofs. From each of them one bird comes down every 30 to
70 s, 6 to 24 m from the player and mostly where the camera looks, on open floor, street or pavement; it stays
22 to 60 s, or until come upon, and goes back up to where its flock passes.

What the player has left behind comes nearer only where they do not see it. A flock of the air that has been
out of their view for 4 to 9 s comes in again from beside it, 42 to 60 m off, and takes with it a bird of its
own that was left more than 70 m behind; one that is down nearer than that stays down. A flock on the ground
more than 60 m away and behind them, or more than 90 m away, turns up at a place 36 to 80 m off, to one side of
where they look, when every bird's old and new standing place is at least 6 m outside their view. What is inside
the view counts as seen even behind a wall: a first version went by the colliders, and set birds down behind
glass, railings and trees where the camera saw them. The flock of the plaza is never moved so: it stays where
it came down until somebody comes up to it.

Nothing that stands is flown through. While the town opens, a worker thread surveys how high everything drawn
stands, in squares of 1.5 m (`CitySkyline`: the buildings and their trim, raised paving, the stadium, the
slopes at the edge of town, street kit, the railway with a train on it, the cable masts; every triangle is
walked along its edges and across, so a long beam counts between its ends too), and every stretch of flight is
laid over that before a bird takes it: 1.3 m clear of whatever lies under it and a meter to either side, no
steeper than a pigeon climbs, never above 30 m. A stretch over the roofs ends only where there is room for a
circle of 3 m, on which a flock that finds no way on turns and looks again; one that ends low in a street is
taken only if the flock could climb straight out of it to such room. A flock on the ground with no way out
stays on the ground. They are three meshes drawn in instances: the standing bird, the body in flight and the
wing, which casts no shadow.

Two checks stay in the tools. `tools/playthrough.gd -- pigeons` walks into the flock of the plaza twice and
waits for a bird to come down: over three runs the flock flew 34 to 89 m and came down within 1.3 m of the
middle of its place, and a bird landed 17 to 22 m from the player 7 to 35 s into the wait and went back up when
walked up to. One of the three failed its first check: the flock was not where it had come down three seconds
before, with the player eleven meters off. What flushed it was not found; the check now waits for it to land again and names
how far from the player the cause was. `tools/audit_people.gd -- flights` takes the player along the walks of
the town and feels every bird in the air against the hollow copy of what is drawn: in 180 s and 93,863 sights
none was inside anything, none skipped from one place to another, and of 13 flocks moved nearer none was set
down or taken away where the camera had a clear line to it, by the hollow copy alone.

How often they are seen was counted with the player's own camera, a bird counting when it is in the picture
within 60 m with nothing drawn before it. Each figure is one run, and runs differ. Along the walks, which hug
the fronts and turn every few seconds: a bird in the air 11% of the time, one on the ground 18%, either 26%
(12 to 19%, 21 to 30% and 26 to 40% in four runs before the last changes). On five routes along the streets
with the game's own controls, walking and running: 37%, 29% and 50% (35 to 43% in the air in four runs
before), 296,437 sights, none inside, none skipped, none of 23 moves in sight; standing still at three places
78%, 84% and 90%. The routes are not alike: on the way from the plaza to the pier a bird in the air was in the
picture 7 s of 48, on the short run to the lighthouse 1 s of 16, and a run up to the shrine, which showed none
in 67 s because the plateau lies beyond the survey, was swapped for one to the plaza. With the first version of
these flights, which kept the flocks over the roofs round the player, the figure was 5%. Four minutes with the
player standing at the start flushed no flock on the ground, and the plaza's stayed on the plaza throughout.

### The karakuri at your heel
The player's karakuri keeps a step behind on the side it is on, seen along the way the player has come
(`Companion`): it does not swap sides while they stand or turn, never crosses through them, goes round street
kit by one side, and where there is no straight way it follows the player's own trail. Held up for a second and
a half, or 18 m behind, it rejoins: at a free spot behind the camera with a clear way to the player, or, failing
that, set down beside them with a short drop. Its height is eased, but on the way up it gains at least 15 cm a frame: up a stair at a run
it stays on top of the steps.

Nobody stands inside what is drawn: `tools/audit_people.gd` checks everyone who stands, every walking pair and
the player's karakuri along every shop front and landmark against a hollow copy of the drawn town.

Frame time on the development PC, full screen at 2880 x 1920, mean of 120 frames at five points of the town,
in runs taken in turn with the build before this round, so that both share the state of the machine. The
whole frame moves more with that state than between builds: 11.3 to 17.7 ms in the sharper picture over the
last three runs (the build before: 13.0 to 18.4 ms), and 11.4 to 14.9 ms against 11.2 to 14.8 ms in three
quieter ones taken before the last pass on the shops; 9.5 to 16.6 ms in the smoother picture over two (9.2 to
16.2 ms); against 16.7 ms for 60 fps. The graphics card's share is the steady figure. Run against run it takes
the same at the plaza (13.4 to 13.6 ms against 13.6), the ramen stall and the shrine, 0.1 to 0.2 ms more on
the first street and 0.3 ms less at the stadium. In the quieter runs the first street, measured right after
arriving, took 0.6 to 1.4 ms longer per frame than before, and measured again later in the same run it did
not: the customers are still taking their places at the counters. At the four branches a frame takes 7.8 to
12.4 ms. Single frames reached 30 ms in both builds. Entering the town takes 7.9 to 8.2 s, over half a second
more than before (7.1 to 7.5 s). Two more pairs after the rule for riders went in, at the first street, the
plaza and the stadium: 13.2 and 14.6, 12.6 and 13.2, 11.4 and 12.3 ms, against 12.6 and 13.9, 12.1 and 12.5,
10.7 and 12.2 ms before; the card's share within 0.4 ms; the town opened in 7.4 and 8.0 s against 7.3 and 7.4 s.
Seven still frames of duels, taken on the order screen, cost the graphics card 10.4 to 13.3 ms each; they
were not measured again. The pigeons were measured apart, three rounds of the same three points with them,
without them and on the build before, in turn: with them 15.3 to 15.8, 15.6 to 15.9 and 13.3 to 13.6 ms,
without 12.9 to 14.9, 13.8 to 15.2 and 11.4 to 12.8 ms, the build before 13.5 to 14.5, 14.0 to 15.3 and 12.1 to
12.9 ms. In the two rounds where the machine held still they cost a frame 0.4 to 1.1 ms, of which the card's
share is 0.3 to 0.8 ms; the third round moved by more than that between runs. The town opened in 7.6 to 7.7 s
with them, 7.3 to 7.7 s without and 6.8 to 7.3 s on the build before. The survey of the skyline takes a worker
thread about 5 s after that, and until it is done only the plaza's eight are out.

### Left as it is
- People are cut in and out at 48 m (70 m for the cast), and robots far away are plain boxes.
- Nobody steps up for a curb stone while walking; a foot goes through it for an instant.
- Shops are not walked into, and each branch offers what its trade does on the plaza: nothing is sold only there.
- Pigeons make no sound, perch only on the ground and keep to the town: the survey does not reach the plateau
  of the shrine, and none flies there. What is only light is flown through, holograms and the glass of the
  duel rings, and so are the cables and cabins of the cable car, which are not in the survey. A flock come
  upon in a place with no way out stays where it is and can be walked through. How often they are seen depends
  on the way taken: little along the waterfront, and on a short hop after a rickshaw ride the flocks of the air
  have not come by yet. They cost a frame about half a millisecond to one. Nobody has watched them in motion:
  all of the above is counted by the tools and read off still pictures.
- Called at from straight on, the player's own head covers the keeper of a branch: the two stand on one line
  with the camera. A step to either side shows them.
- In the shops: the planter of the clinic hides a patient's feet, the awning of the bazaar cuts the parts hung
  under it as seen from the pavement, a tree and a lamp cover the east end of the spare-parts stall, a pier of
  the rail stands before one end of the tailor's board, the tea shop and the café share a room, and the cellar
  fittings of the houses repeat.
- How the karakuri follows was measured with a probe that was not kept as a tool: over seven routes (along the
  plaza's fronts, turning on the spot and five ways across town at a run) it never rose or dropped more than
  5 cm in a frame and, in three runs of four, made no jump and never stood held; in the fourth it was held for
  a second and a half on the way from the cable car to the workshop and rejoined 9 m on, out of view. The build
  before made eight jumps, two of them in view. Nobody has yet watched it in motion with their own eyes.
