<div align="center">

# Zenmai: Wind-Up Heart

**Build a robot. Wind its heart by hand. Wake up a city where time stopped at 11:11.**

An original open-world robot RPG with tactical, part-by-part duels, made with Godot 4.8.

![Title screen of Zenmai: a robot built from mixed parts in front of the lighthouse and its Great Clock](docs/media/title.webp)

[The game](#the-game) · [Features](#features) · [Controls](#controls) · [Run it](#run-it) · [Development](#development)

</div>

## The game

In **Shiokaze**, a city of canals by the sea, people live alongside the *karakuri*: handcrafted robots that run on a
**kokoro**, a glass heart with a character of its own. A kokoro has no battery. Someone has to wind it by hand.

Ten years ago, at 11:11, the Great Clock in the lighthouse stopped. That same night its clockmaker, your mother, disappeared.

Today your grandmother hands you your first karakuri. The **High Tide Cup** is about to begin, and whoever wins it gets to
wind the Great Clock. But karakuri are coming back from the harbor without a voice, and a company called Perpetua is
selling hearts that never need winding.

> *Zenmai* (ゼンマイ) is Japanese for mainspring, the coil that keeps a clockwork machine alive.

## Features

### A city to get lost in

![The plaza of Shiokaze, with a holographic duel ring, shops and an elevated train](docs/media/city.webp)

Walk along canals, markets, a shrine and a working harbor under a hand-painted sky. Talk to the neighbors, deliver ramen before it
gets cold, chase 40 loose gears across the city or take the wind-up rickshaw. The back alleys pay
off too: peel old Cup posters off the walls, wind the street clocks that stopped at 11:11 and open crates of scrap for stray parts
that look hopeless until you tune them. If someone on the street looks ready for
a duel, they probably are.

The town keeps its own time, too. Every twelve minutes the tide turns, and with it what bites at the fishing posts, what
the harbour boards ask for and where the pedlar parks his cart (he takes board stamps, never ryo, and sells what no shop
does). Borrow a hand line and learn when to let a fish run; fish up a bottle with a riddle in it and dig where it says,
with nothing on the ground to tell you that you are right; carry a box camera and fill an album with what the town shows
you. The notebook keeps a page for each, and for the green bell under the clock tower that nobody has rung in years.

By the canal steps, near the plaza, somebody writes down what every street was doing when its clock stopped. Ask Luna.

![Slipway Fitters, a repair shop on the quay open to the street, with its fitter behind the counter](docs/media/branch.webp)

Shops are open to the street: the stock is in plain sight and you call across the counter. Besides the four around
the plaza there are seven more to come across, from a spare-parts stall on the west street and fitters on the quay to a
teahouse that mends karakuri while the kettle stays stopped. No two sell the same thing: which one has the arm you want
is worth asking.

### Duels where every part matters

![Choosing which part of the rival to hit, with the odds and the consequence of breaking each one](docs/media/aim.webp)

Don't just attack: choose **where**. Break the legs to slow a rival down, the head to ruin their aim, or an arm to silence a weapon and
expose the torso behind it. Lose your own torso and the duel is over.

- **Winding is your energy.** Every action spends it, and stopping to wind up costs you a turn.
- **Strike beats shot, shot beats slash, slash beats strike.** Spark ignores them all and steals winding.
- **Break it, keep it.** Win a street duel and you can take home a part you broke.

![Rin's robot lands a Double Thrust in a three-on-three duel by the sea](docs/media/duel.webp)

Fight alone in the Cup, or three on three alongside your friends Rin and Tobi: everybody gets an order, then the blows land one by one.

### Your robot, your way

![The workbench, with a robot, its five parts and the details of the selected one](docs/media/workbench.webp)

Mix **50 parts from 10 families**, from the light and sharp Vector to the heavily armored Bastion. Then choose its heart: **9 kokoros**, each
with its own temper and three skills to unlock, and one of **20 gadgets** to carry. Parts, hearts and you all level up, the shops bring
new stock as you do, and damage stays until it is repaired.

### A story with heart

![The High Tide Cup stadium during the first round](docs/media/stadium.webp)

- **39 stories**: 8 chapters of the main plot and 31 neighborhood tales, some of them for after the credits.
- **Over 30 rivals and gangs**, from a baker whose dough is rising to the undefeated Mrs. Ume.
- Playable in **English and Spanish**, with keyboard and mouse or a gamepad.

### Made from scratch

No asset packs. The robots, the people and the whole city are modeled in code, and the music and sound effects are synthesized by a
[Python script](tools/make_audio.py). Every design is original.

## Controls

| Action | Keyboard and mouse | Gamepad |
| --- | --- | --- |
| Move / camera | WASD or arrows / mouse | Left stick / right stick |
| Run / jump | Shift / Space | Left stick click or left trigger / X |
| Talk, challenge, confirm | E, Enter | A |
| Back | Esc | B |
| Workbench / notebook | T / J | Y / Back |
| City map | M | D-pad ↑ |
| Camera (shutter / lens / put away) | C (E / Shift / Esc) | D-pad ↓ (A / run / B) |
| Technical sheet (at the workbench) | T | Y |
| Switch tabs | Q / E | LB / RB |
| Pause and save | Esc | Start |

You can save at any time while exploring, in three slots. After your first duel the game asks whether you want it to save automatically too.

On a large display, if the game does not feel smooth, choose *Smoother* in Pause → Options → Picture.

## Run it

Each version's downloads for Windows and macOS are on the [releases page](https://github.com/nikolmedo/zenmai/releases). Zenmai is in
development, so if that page is still empty, play it from source:

1. Get [Godot 4.8](https://godotengine.org/download) (the standard version, no .NET needed).
2. Clone or download this repository.
3. Open `project.godot` in Godot and press **F5**. The first import takes a moment.

| Platform | Status |
| --- | --- |
| Windows x64 and ARM64 | Main target |
| macOS | Built with each release, but not notarized by Apple: macOS asks you to allow it in Privacy & Security |
| Android | Planned; touch controls are missing |

## Development

The scripts look for Godot in `.tools/godot/`, or wherever the `GODOT` variable points. On Windows, run them from Git Bash.

```bash
tools/godot.sh --path .            # play (HIDE=1 runs it on an invisible desktop)
tools/test.sh                      # every test suite, in parallel
tools/test.sh battle session       # only those suites
tools/shot.sh res://tools/playthrough.gd -- walk   # the game walks itself and saves screenshots
tools/export.sh                    # Windows builds (x64 and ARM64) in build/
```

The code is split into layers that only depend inwards:

```text
src/domain          pure rules: battle, progression, quests
src/application     use cases
src/infrastructure  content and save files
src/presentation    Godot scenes: city, battle, interface, audio
data                parts, kokoros, rivals and quests as JSON
```

English is the source language and the Spanish translation lives in `data/i18n/`. The story, the art direction and the contracts between
modules are in the [design document](docs/DESIGN.md) (spoilers included).

### Contributing and releasing

`main` only changes through pull requests, and the test suites have to pass before merging.

To release a version, [publish a GitHub release](https://github.com/nikolmedo/zenmai/releases/new) with a tag like `v0.1.0`. A workflow tests
the game, builds it for Windows and macOS, starts each build once and attaches the downloads to the release.

## License

[MIT](LICENSE)
