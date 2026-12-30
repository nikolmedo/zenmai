<div align="center">

<img src="assets/ui/icon.png" alt="Zenmai: Wind-Up Heart icon" width="112" height="112" />

# Zenmai: Wind-Up Heart

**Build a robot. Wind its heart by hand. Wake up a city where time stopped at 11:11.**

An original open-world robot RPG with tactical, part-by-part duels, made with Godot 4.8.

<p>
  <a href="https://github.com/nikolmedo/zenmai/releases"><img src="https://img.shields.io/badge/Platform-Windows%20%7C%20macOS-1fb6c4?style=flat-square" alt="Platforms: Windows and macOS" /></a>
  <img src="https://img.shields.io/badge/Languages-English%20%7C%20Espa%C3%B1ol-34508c?style=flat-square" alt="Languages: English and Spanish" />
  <img src="https://img.shields.io/badge/Input-Keyboard%20%26%20Gamepad-e2543b?style=flat-square" alt="Input: Keyboard, mouse and gamepad" />
  <img src="https://img.shields.io/badge/Engine-Godot%204.8-478cbf?style=flat-square" alt="Engine: Godot 4.8" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-6fae58?style=flat-square" alt="MIT License" /></a>
</p>

![Title screen of Zenmai: a customizable karakuri robot in front of Shiokaze's harbor and Great Clock](docs/media/title.webp)

[Play it](#play-it) · [Story](#the-story) · [Explore Shiokaze](#explore-shiokaze) · [Tactical Duels](#tactical-part-by-part-duels) · [Customize](#your-robot-your-way) · [Controls](#controls) · [Development](#development)

</div>

<table>
  <tr>
    <td align="center" width="25%"><strong>50 Parts · 10 Families</strong><br />Mix heads, torsos, arms &amp; legs freely</td>
    <td align="center" width="25%"><strong>9 Kokoros · 20 Gadgets</strong><br />Glass hearts with unique tempers &amp; skills</td>
    <td align="center" width="25%"><strong>39 Stories · 30+ Rivals</strong><br />8 main chapters &amp; 31 neighborhood tales</td>
    <td align="center" width="25%"><strong>Made from scratch</strong><br />City, cast and sound, all from code</td>
  </tr>
</table>

## The Story

In **Shiokaze**, a city of canals by the sea, people live alongside the *karakuri*: handcrafted robots that run on a **kokoro**, a glass heart with a character of its own. A kokoro has no battery. Someone has to wind it by hand.

Ten years ago, at 11:11, the Great Clock in the lighthouse stopped. That same night its clockmaker, your mother, disappeared.

Today your grandmother hands you your first karakuri. The **High Tide Cup** is about to begin, and whoever wins it gets to wind the Great Clock. But karakuri are coming back from the harbor without a voice, and a company called Perpetua is selling hearts that never need winding.

> *Zenmai* (ゼンマイ) is Japanese for mainspring, the coil that keeps a clockwork machine alive.

## Explore Shiokaze

![The sunlit plaza of Shiokaze with its holographic duel ring, open storefronts, street-sweeping robot and elevated monorail](docs/media/city.webp)

Walk along the canals and the markets, up to a shrine on the hill or down to a working harbor. Deliver ramen before it gets cold, chase **40 loose gears** across the city, peel old Cup posters off the walls and wind the street clocks that stopped at 11:11. The crates of scrap in the back alleys hold stray parts that look hopeless until you tune them.

The town keeps its own time, too. Every twelve minutes the tide turns, and with it what bites at the fishing posts, what the harbor boards ask for and where the peddler parks his cart. Borrow a hand line and fish; if a bottle comes up with a riddle in it, dig where it says. Or carry a box camera and fill an album with what the town shows you.

Shops are open to the street: the stock is in plain sight and you call across the counter. There are eleven, counting a teahouse that mends karakuri, and no two sell the same thing.

<table>
  <tr>
    <td width="33%"><img src="docs/media/branch.webp" alt="Gearwork Bazaar open to the street with robot displays and shelves" /><br /><sub>The Gearwork Bazaar, seen from the street</sub></td>
    <td width="33%"><img src="docs/media/shrine.webp" alt="Hillside shrine surrounded by cherry blossoms and stone lanterns" /><br /><sub>The shrine on the hill</sub></td>
    <td width="33%"><img src="docs/media/lighthouse.webp" alt="The Great Clock Lighthouse by the sea with the elevated monorail behind" /><br /><sub>The Great Clock, stopped at 11:11</sub></td>
  </tr>
</table>

## Tactical Part-by-Part Duels

![Choosing which enemy robot part to target in a three-on-three harbor duel, showing hit odds and break effects](docs/media/aim.webp)

In a duel you choose which part to hit. Each one has its own armor, and breaking it costs the rival something different:

| Target | What happens if it breaks |
| --- | --- |
| **Head** | Ruins accuracy and disables its support technique |
| **Right / Left Arm** | Silences that weapon and exposes the torso behind it |
| **Legs** | Halves speed and prevents dodging |
| **Torso** | Ends the duel immediately |

- Every action spends winding, and stopping to wind up costs you a turn.
- Strike beats shot, shot beats slash and slash beats strike. Spark ignores them all and steals winding.
- Win a street duel and you can take home a part you broke.
- You fight alone in the Cup, or three on three alongside your friends Rin and Tobi.

![Rin's karakuri lands a Double Thrust in a three-on-three battle by the harbor](docs/media/duel.webp)

## Your Robot, Your Way

![The 3D Workbench showing a custom mixed-family karakuri, its five swappable parts, stats and weapon triangle](docs/media/workbench.webp)

Mix **50 parts from 10 families**, from the light and sharp *Vector* to the heavily armored *Bastion*. What you change shows at once, on the workbench, in town and in duels.

Then choose its heart: **9 kokoros**, each with its own temper and three skills to unlock, and one of **20 gadgets** to carry. Parts, hearts and you all level up, the shops bring new stock as you do, and damage stays until it is repaired.

## A Story With Heart

![The High Tide Cup stadium filled with cheering spectators during Round 1](docs/media/stadium.webp)

- **39 stories**: 8 chapters of the main plot and 31 neighborhood tales, some of them for after the credits.
- **Over 30 rivals and crews**, from a baker whose dough is rising to the undefeated Mrs. Ume.
- Playable in **English and Spanish**, with keyboard and mouse or a gamepad.
- No asset packs. The robots, the people and the whole city are modeled in code, and the music and sound effects are synthesized by a [Python script](tools/make_audio.py).

## Play It

Download the latest build for **Windows** or **macOS** on the **[Releases page](https://github.com/nikolmedo/zenmai/releases)**.

From then on the game keeps itself up to date: when it opens it looks for a newer release, downloads the one for your system in the background and asks whether to restart into it or play the version you have. On macOS, move the app to *Applications* first.

If you want to run directly from source:

1. Download **[Godot 4.8](https://godotengine.org/download)** (standard edition, no .NET needed).
2. Clone or download this repository.
3. Open `project.godot` in Godot and press **F5** (the first import takes a few seconds).

| Platform | Status |
| --- | --- |
| **Windows (x64 & ARM64)** | Primary target |
| **macOS** | Built with each release *(not notarized by Apple: allow it in Privacy & Security the first time)* |
| **Android** | Planned *(touch controls pending)* |

> **Performance tip:** On high-resolution displays, switch to **Smoother** under *Pause → Options → Picture* for higher framerates.

## Controls

| Action | Keyboard & Mouse | Gamepad |
| --- | --- | --- |
| Move / Camera | `WASD` or Arrows / Mouse | Left Stick / Right Stick |
| Run / Jump | `Shift` / `Space` | L3 or `LT` / `X` |
| Talk, challenge, confirm | `E`, `Enter` | `A` |
| Back | `Esc` | `B` |
| Workbench / Notebook | `T` / `J` | `Y` / `Back` |
| City map | `M` | D-pad `↑` |
| Camera (shutter / lens / stow) | `C` (`E` / `Shift` / `Esc`) | D-pad `↓` (`A` / Run / `B`) |
| Technical sheet *(in Workbench)* | `T` | `Y` |
| Switch tabs | `Q` / `E` | `LB` / `RB` |
| Pause & save | `Esc` | `Start` |

Save anywhere while exploring across three save slots, with optional auto-save after your first duel.

## Development

<details>
<summary><strong>Project architecture, scripts &amp; build commands</strong></summary>

The helper scripts look for Godot in `.tools/godot/` or via the `GODOT` environment variable (on Windows, run them from Git Bash):

```bash
tools/godot.sh --path .                           # Launch the game (HIDE=1 runs on a hidden desktop)
tools/test.sh                                     # Run all test suites in parallel
tools/test.sh battle session                      # Run specific test suites
tools/shot.sh res://tools/playthrough.gd -- walk  # Automated town walk & screenshots
tools/export.sh                                   # Export Windows x64 and ARM64 builds to build/
```

The codebase follows inward-only layered dependencies:

```text
src/domain          Pure rules: battle math, progression, quests
src/application     Use cases & session orchestration
src/infrastructure  JSON loaders, content tables & save files
src/presentation    Godot 3D scenes: city, actors, battle, UI, shaders & audio
data                Parts, kokoros, rivals, quests & translations (data/i18n/)
```

English is the source language and Spanish translations live in `data/i18n/`. Full lore, art direction, and module contracts are documented in [docs/DESIGN.md](docs/DESIGN.md) *(contains story spoilers)*.

### Contributing & Releasing

- `main` only accepts pull requests with passing test suites.
- Publishing a [GitHub Release](https://github.com/nikolmedo/zenmai/releases/new) tag (e.g. `v0.1.0`) triggers CI to test, build Windows & macOS binaries, smoke-test each build, and attach the artifacts automatically. Installed games offer it as an update as soon as their file is attached; drafts and pre-releases are never offered.

</details>

## License

[MIT](LICENSE)
