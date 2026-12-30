# Eggheads vs. Meatheads

**Eggheads vs. Meatheads** is a chaotic, two-sided learning game. The Eggheads work together to finish a
task by moving around the level and typing words they learn along the way. The Meathead tries to disrupt
them. You can play as an Egghead while the computer controls the Meathead, or let a second player take
over the Meathead.

This is a playable prototype with three levels: a music studio, a metal forge, and a printing press.
Each one turns its subject into part of the action: for example, players physically work with oversized
letter blocks to learn printing ideas. Pick a level from the opening menu and try to finish its task
before time runs out. First time? The menu starts on **Training**: a guided one-minute round that teaches the
basics step by step.

[Play the game in your browser](https://allseeingowl.github.io/Eggs-Meat/) on a computer: it needs a keyboard. On a
phone or tablet, the link shows the gameplay video and a button to send the link to your computer instead.

**[The idea in one page](https://allseeingowl.github.io/Eggs-Meat/about.html)**: what the game is for, how the words
work as powers, and where the design is going. The page source is `site/about.html`.

[![Gameplay: an Egghead types a music term at a turntable and learns what it means; then the Meathead grabs and yeets one egg, charges another until it cracks into letters, and belly-flops a crowd](docs/trailer.gif)](docs/trailer.mp4)

*Gameplay, recorded from the real game. Click for the full 30-second video, which includes the printing level and ends on the words learned that round.*

The details below describe each level and its controls.

| Level | Tier | Subject | What it shows |
|---|---|---|---|
| **Riff-Raff Records** | Basic | Music | The core idea in 30 seconds: stand somewhere, type the term, something happens. |
| **The Foundry of Force** | Standard | Engineering & Law | The full PoC loop: objective, Meathead disruption, and the law writs as counter-play. |
| **The Steam-Powered Press** | Advanced | Printing & History | "Invisible Education" at its strongest: you physically *do* what the word means. |

![Title screen: Training for first-timers, then pick a level (Up/Down), how-to-play for that level, and the Meathead's Firewall](docs/title-screen.png)

Every round ends on what it taught: the end screen lists each word you typed, with its meaning and how to say it.

![End of a won round in Riff-Raff Records: "Eggheads win! Records played: 6/6", then a card of the words learned this round, from TEMPO (the speed of the music, TEM-poh) to CODA](docs/end-screen.png)

### How it looks, and why

![Close-up: the gold-veined player egg in a mortarboard and bot Eggheads in academic hair, a cracked egg bursting into letters and confetti, and the masked Meathead holding an egg overhead inside its red aura](docs/characters.png)

The visual style follows *The Architectural Blueprint for Eggheads vs. Meatheads*: the rules are shown in the
world, not in menus. Everything is built from primitives and shaders in code (no model or texture files).

- **Two sides you can tell apart at a glance.** Eggheads are ivory eggs in academic "Hair": a judge's wig,
  a beret, Einstein tufts, spectacles, a laurel wreath. Your egg wears the mortarboard and has **gold-leaf
  veins**, the doc's marker for a high-tier Egghead. The Meathead is a masked wrestling **Heel** whose pose
  shows what it's doing: leaning into a charge, an egg held overhead, squashed flat after a belly-flop.
  The two sides have their own fonts too: classical serif for Eggheads, wrestling poster for the Meathead.
- **No health bars.** Stunned eggs grow hairline cracks and see stars. A cracked egg bursts into confetti and
  floating-letter **"Knowledge Particles"**, then respawns in **THE LIBRARY**. The Meathead starts in **THE GYM**.
- **Intimidation Aura.** A red ring pulses round the Meathead at exactly its belly-flop reach. As it closes in
  on you, the screen loses its colour and the edges turn red.
- **Rosetta Stone.** Every term you score with flashes on a parchment card with its meaning and how to say it
  (`ADAGIO | slow and stately - uh-DAH-jee-oh`). Tiles carry the icons from the doc: a fast-forward on
  **Allegro**, an anvil on **Adagio**, obsidian crystals, and piano keys.
- **Control Overlay.** For the first seconds of a match, keycap cards show each side its inputs, including
  the Meathead's deliberately laggy, clumsy controls.
- **A place per subject.** The record shop has a checkerboard floor, neon and gig posters (band names are music
  terms). The foundry has riveted steel, sooty brick, pipes, furnace glow and `Fe`-stamped iron. The print shop
  has planks, bookshelves and freshly printed sheets on a drying line.

### Riff-Raff Records (basic)

![Riff-Raff Records: the DJ is scratching a turntable, so the player sees CADENZA backwards](docs/music.png)

Play **6 records** on the Victory Jukebox before **2:30**. Eggheads standing on a **turntable** spin it up
(the more of them, the faster). Once it's at full speed, step on and type the music term
(CRESCENDO, STACCATO, CADENZA…) to play a record. Each term's meaning flashes as you play it.

The Meathead is **the DJ**: standing on a turntable **scratches** it. It spins down, and for a few seconds
whoever is typing there sees the word **backwards** (`AZNEDAC`). The words still have to be typed the right way round.

| Term | Effect |
|---|---|
| **FORTISSIMO** (speaker, type it) | Sound blast: the DJ drops whoever it holds, is blown back and stunned |
| **PIANO** (pale tile) | Hushed: the Meathead can't find you (AI won't target you, nobody can grab you) |
| **ALLEGRO** / **ADAGIO** (tiles) | Fast / slow but grab- and charge-proof |

### The Steam-Powered Press (advanced)

![The Steam-Powered Press: the player types LIGATURE on the anvil to fuse F and I; the kerned T is at the saw](docs/press.png)

Print **2 pamphlets** before **5:00**. Each pamphlet is a word (FIAT, WAFT, FLAW) cast as giant letter blocks
in the **type case**. Push them into the **chase** (the press bed) and each one snaps into its slot. Two
blocks in every word teach a printing concept by being physically awkward:

- **Kerning:** a letter with a red spur (the T in FI**A·T**) has an overhang that collides with its
  neighbour, so the chase throws it back out. Push it through the **mortising saw** to notch it, and then it fits.
- **Ligature:** two purple halves (F + I) are too fragile alone; the chase rejects them. Push **both** onto the
  **anvil** and type `LIGATURE` to cast them as one heavier, unbreakable block that fills two slots.

With the chase full, type the printing term at the **press lever** (PLATEN, QUOIN, FRISKET…) and the platen
slams down. The Meathead is **the Luddite**: leaning on the **gearbox** jams the press for a while and
sprays **ink** that slows Eggheads. **HABEAS CORPUS** and **OBSIDIAN** carry over from the Foundry.

### The Foundry of Force (standard)

![A round in progress: the second block tempered and its meaning on the Rosetta Stone card, the player typing at the Forge with the No Vowels firewall on, the Meathead standing in its grease slick](docs/screenshot.png)

The original proof of concept. It covers the scope set out in *Proof of Concept Readiness Assessment.txt*:

| PoC requirement | What's in the build |
|---|---|
| Flat arena, 10 Eggheads vs 1 Meathead (scaled-down 10:1) | 40×40 arena; you + 9 bot Eggheads vs 1 Meathead |
| One Egghead objective | Push iron blocks onto **The Forge**, stand on it and **type the engineering term** (TRUSS, CANTILEVER, TENSILE…) to temper one. Temper **5** before the **3:00** clock runs out. |
| One Meathead disruption | **Charge** (cracks Eggheads), **belly-flop** (area stun), **grab & yeet** (wall splat = stun), **grease spill** |
| Stealth-learning mechanics | **HABEAS CORPUS** terminal: type the writ to free a captured Egghead, stun the Meathead and raise a barrier. **SUBPOENA** podium: type it to drag the Meathead across the arena to the Witness Stand and pin it there. Tiles: **ALLEGRO** (fast), **ADAGIO** (slow but grab- and charge-proof), **OBSIDIAN** (immune to belly-flop). |
| Pre-match Firewall | On the title screen the Meathead side picks **OPEN BOOK** (no sabotage) or **NO VOWELS**: every word Eggheads must type is shown with A/E/I/O/U blanked out (`F_LCR_M`), so they have to know it. |
| Title / how-to-play | The game opens paused on a title screen with the level menu, explaining both sides, the learning mechanics, and the Firewall choice for the selected level. |
| Training | The first row of the menu, picked by default until you've finished or skipped it once (remembered in the browser). A guided round in Riff-Raff Records with the clock frozen: a coach card and an arrow take you through walking to a turntable, typing its term (and reading what it means), wriggling free of a grab and dodging a charge, each step waiting until you've done it. Then `Enter` starts the real round; `Tab` skips at any time. |
| Words learned | The end screen, win or lose, lists every glossary term you typed that round, once each and in order, with its meaning and pronunciation. A round with none says how to learn one. |
| Fragile vs clumsy physics | Eggheads crack and respawn in the Library after 4s. The Meathead has deliberately delayed input, sluggish turning while charging, and is winded after a belly-flop. |
| Scoring | Eggheads: blocks tempered (IQ). Meathead: **Heat** from cracks, yeets, splats and flops. |
| Feedback | Synthesized sound effects for every action and a trauma-based screen shake that scales with impact (cracks, splats and belly-flops hit hardest). |

## Controls

**Egghead (you, the gold-veined egg in the mortarboard):** `WASD` move · walk onto a station and type the
word shown (movement is frozen while typing) · `Esc` step away · mash `WASD` to wriggle out of a grab.

**Meathead:** an AI plays it by default so you can test solo. A second player takes over automatically
when they touch its controls:
- Keyboard: arrow keys move · `Enter` charge · `Right Shift` grab/yeet · `Right Ctrl` grease · `/` belly-flop
- Gamepad: left stick · `A` charge · `X` grab/yeet · `B` grease · `Y` belly-flop
- `F2` toggles the Meathead between AI and human.

`F3` toggles screen shake · `F4` mutes sound.

**Title screen:** Up/Down picks the level (or Training), Left/Right picks the Meathead's Firewall, `Enter` / `Space` / gamepad `A` starts.
**Training:** `Tab` skips to the real round.
After a round: `R` for a rematch (same level and Firewall, skips the title), `T` back to the title screen.

Every level uses the same controls. The Firewall (OPEN BOOK / NO VOWELS) works in all of them.

## Running it

Requires **Godot 4.2.x** (standard build, not .NET). Open `EggheadsVsMeatheads/project.godot` in the
editor and press **F5**, or run it from the command line:

```bash
cd EggheadsVsMeatheads && godot
```

The project uses the **Compatibility** renderer so the same build runs on desktop and in the browser.

## Tests

The headless test suite loads the real level scenes and steps physics. It covers:

- **Foundry:** grab/yeet/wall-splat, charge-crack/respawn, belly-flop vs Obsidian, Allegro, grease, Habeas Corpus,
  Esc-to-cancel, the forge win condition, the timer loss, struggle-free, Subpoena, Adagio, the No Vowels firewall.
- **Everywhere:** the title screen and level select, the Training walkthrough (every step, and skipping), the words-learned card on the end screen, the glossary covering every term (meaning and pronunciation),
  sound synthesis, screen shake.
- **Music:** turntable spin-up and playing, the DJ's backwards scratch, Fortissimo, Piano, and the win.
- **Press:** kerning at the saw, fusing a ligature on the anvil, printing both pamphlets to win, the gearbox jam
  and ink, stray type returning to the case.
- **Soaks:** a 40-second AI-vs-bots soak per level.

```bash
cd EggheadsVsMeatheads && godot --headless --fixed-fps 60 -s res://tests/test_suite.gd
```

Run a subset with `TESTS=test_grease,test_timer_expiry` in front of that command.

`tests/balance_sim.gd` is a tuning tool (the nightly job runs it on many seeds, below): it plays a whole round with the AI Meathead, the bots and a
"perfect typist" player, and prints when each point is scored:

```bash
cd EggheadsVsMeatheads && LEVEL=res://press.tscn SEED=3 godot --headless --fixed-fps 60 -s res://tests/balance_sim.gd
```

## Web build / CI

`.github/workflows/deploy.yml` runs on every PR and push:

| Job | What it checks |
|---|---|
| `test` | The headless gameplay test suite (above) |
| `web-build` | The browser version still exports (on PRs too, not only after merge) |
| `web-smoke` | Boots that build in headless Chromium: it must reach the title screen, start a round on `Enter`, draw a non-blank frame and log no script or shader errors. Then, as an emulated phone, it must show the "play on a computer" screen with the video, not download the game behind it, and start the game on "Try it here anyway". Last, the pitch page (`about.html`) must load with all its images, video and fonts. Its screenshots and console log are attached to the run as `web-smoke` |
| `screenshots` | Renders the title screen, each level and a character close-up with the real renderer, attached to the run as `screenshots` for review |

A second workflow, `.github/workflows/nightly.yml`, runs every night (and on demand from the Actions tab) with
checks too slow for every PR, via `ci/nightly.sh`:

- **Soak:** the three AI soak tests on 20 random seeds, to catch rare crashes, stuck states and script errors
  that one fixed seed misses.
- **Balance:** `tests/balance_sim.gd` (a fast, accurate typist against the AI Meathead) on 20 seeds per level.
  It fails if a level gets too hard (the typist wins too rarely) or too easy (wins come in the first fifth of
  the clock). The bands are in `ci/balance_report.py`; the results table appears on the run's summary page.

```bash
SEEDS=8 SOAK_SEEDS=4 ci/nightly.sh   # from the repo root; logs go to nightly-out/
```

The headless tests use a renderer that draws nothing, so shader mistakes only show up in `web-smoke` and
`screenshots`. On `main`, once `test` and `web-smoke` pass, the Web build is published to GitHub Pages. In the
repo settings, set Pages' source to **GitHub Actions** for the deploy step to work.

To run the same checks locally (the README screenshots in `docs/` come from the second one):

```bash
cd EggheadsVsMeatheads && godot --export-release --headless "Web" ../build/web/index.html && cd .. && ci/site_extras.sh build/web && node ci/web_smoke.js build/web
```

```bash
cd EggheadsVsMeatheads && OUT=../docs xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 -s res://tests/screenshots.gd
```

The gameplay video at the top is a directed match played by the real game (real movement, typing, AI and
effects). To re-record it after a visual change (about five minutes; needs `ffmpeg` too):

```bash
ci/make_trailer.sh
```

The smoke test needs Node and Playwright (`npm install playwright && npx playwright install chromium`).

## Project layout (`EggheadsVsMeatheads/`)

| File | Role |
|---|---|
| `music.tscn`, `main.tscn`, `press.tscn` | The three levels (`main.tscn` is the Foundry). Each sets `game.gd`'s exports: goal, clock, wording |
| `game.gd` | Match controller shared by every level: spawning, timer, score/Heat, HUD, win/lose, level switching, restart |
| `levels.gd` | Level menu entries (name, tier, how-to-play text) and the glossary of every term's meaning and pronunciation |
| `egghead.gd` | Player + bot Egghead: movement, crack/respawn, stun, grease, being held, bot AI |
| `meathead.gd` | Meathead: clumsy movement, charge, grab/yeet, grease, belly-flop, AI |
| `typing_station.gd` | Shared "stand here and type" logic |
| `title_screen.gd` | Title screen: level menu, how-to-play for the selected level, Firewall picker |
| `training.gd` | The guided first round: coach card, arrow, and a Meathead scripted for each lesson |
| `terminal.gd` | HABEAS CORPUS terminal |
| `subpoena_station.gd`, `witness_stand.tscn` | SUBPOENA podium and where it sends the Meathead |
| `forge.gd`, `foundry_block.gd` | Foundry objective |
| `turntable.gd`, `jukebox.gd` | Riff-Raff Records objective and the DJ's scratch |
| `fortissimo_station.gd` | FORTISSIMO speaker |
| `press_machine.gd`, `press_lever.gd` | The press: pamphlets, the chase, printing, the gearbox jam |
| `type_block.gd` | Letter blocks (plain, kern, ligature half, fused ligature) |
| `mortise_saw.gd`, `ligature_anvil.gd` | Kerning and Ligature stations |
| `effect_tile.gd` | ALLEGRO / ADAGIO / OBSIDIAN / PIANO floor tiles |
| `grease_spill.gd` | Meathead grease, and the press's ink |
| `controls.gd` | Autoload that defines every input binding |
| `sfx.gd` | Autoload that synthesizes all sound effects at startup (no audio files) |
| `camera.gd` | Arena camera with screen shake (`add_trauma`) |
| `look.gd` | Art direction: palette, fonts (`fonts/`, all SIL OFL) and helpers for building props from primitives |
| `egg_look.gd`, `egg_shell.gdshader` | The Egghead model: egg shell, eyes, academic hair, waddle, cracks, gold veins |
| `meat_look.gd` | The Meathead model: masked wrestler, state poses, Intimidation Aura ring |
| `arena_dressing.gd`, `arena_surface.gdshader` | Per-level floors, walls, lighting and props; the Library and the Gym |
| `station_look.gd`, `pad.gdshader` | Glowing station pads and props (forge anvil, lectern, witness rail) |
| `fx.gd` | One-shot effects: crack burst and letters, shockwaves, comic popups |
| `control_overlay.gd`, `intimidation.gdshader` | Match-start control overlay; the aura's screen desaturation |
| `tests/test_suite.gd` | Headless gameplay tests |
| `tests/screenshots.gd` | Renders the README / CI screenshots (needs a display, e.g. xvfb) |
| `tests/trailer.gd`, `../ci/make_trailer.sh` | Records the README gameplay video (`docs/trailer.mp4`, `docs/trailer.gif`) |
| `../site/about.html` | The pitch page, served beside the game as `about.html` |
| `../ci/site_extras.sh` | Adds the pitch page, its fonts and the `docs/` media to a web build |
| `web/shell.html` | The web page around the game: Godot's default page plus the phone and tablet screen (open `index.html?phone=1` to see it on a computer) |
| `../ci/web_smoke.js` | Browser smoke test for the web export (Playwright) |
| `../ci/nightly.sh`, `../ci/balance_report.py` | Nightly soak and balance checks, and the balance bands |

## Not in the PoC (deliberately)

Online multiplayer (44 players), hardware detection, the rest of the "Pick Your Poison" firewall options,
progression/unboxing, the 5-level gauntlet (levels are picked from a menu for now), and the other learning
modules. Adding a level means a scene that uses `game.gd` plus an entry in `levels.gd`. Bots push anything in
the `block` group toward its `push_goal()`, or stand on `crowd_spot` nodes. The Meathead AI harasses near
`objective` nodes and sabotages `meathead_lure` nodes.
