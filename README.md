# Requiem to Die For

> **A cinematic third-person open-world narrative game set in 1976 Puerto Solís — built in Godot 4.8 with a Blender 5.3 procedural 3D pipeline.**

[![Play in Browser](https://img.shields.io/badge/Play%20Now-Live%20WebGL2%20Build-2ea44f?style=for-the-badge&logo=godotengine)](https://dedsecriley.github.io/requiem-to-die-for/)
[![Engine](https://img.shields.io/badge/Godot-4.8-478cbf?style=for-the-badge&logo=godotengine)](https://godotengine.org/)
[![3D Pipeline](https://img.shields.io/badge/Blender-5.3-e87d0d?style=for-the-badge&logo=blender)](https://www.blender.org/)
[![Tests](https://img.shields.io/badge/Headless%20Tests-235%2F235%20Passing-success?style=for-the-badge)](cinematics/opening/tests/test_opening_cinematic.gd)
[![Voice Acting](https://img.shields.io/badge/Piper%20Neural%20TTS-114%20OGG%20Lines-blue?style=for-the-badge)](ASSET_REGISTRY.json)

### Gameplay mechanics
All gameplay mechanics are developed cumulatively on the `gameplay-mechanics` branch. See the [mechanics index](docs/mechanics/README.md) for plans, implementation status and tests.

### Mechanic 01 — Community Bonds
Speak to Tomás in the town café during an on-foot Chapter I section. Collect the supply crate in the nearby market lane, choose how to address the resident, then deliver the crate. Peaceful completion earns a physical refreshment; coercion earns Regression instead and is remembered. E interacts, G returns the carried crate, and J shows the journal/provisions. See [the implementation and QA plan](docs/mechanics/01-community-bonds.md).

### Title and pause experience
The game starts at a custom 1976-inspired title hub. Press any key to enter the main menu. Continue selects the latest valid Chapter I record; New Game begins the original opening; Explore Isla Libre opens the independent survey. Settings include audio, display and sensory accessibility, and the optional live 3D workshop backdrop. Esc pauses simulation or cinematics; opening the atlas from pause returns to pause. Manual records and Exit backup copy the last stable Chapter I checkpoint (not an exact mid-action snapshot). Existing legacy save files are not replaced by the new record system.

### Chapter I local build

Open `project.godot` in Godot 4.8, let assets import, and press **F5** to play all five missions of *The War Within*. For a local pack, run `tools/chapter_one.sh build` followed by `tools/chapter_one.sh play`. Set `GODOT` to your Godot executable. See the [Chapter I guide](OPENING_PLAN.md) for controls and limitations. The campaign descriptions below cover the earlier game.

### 🎮 Play Online
👉 **[Play *Requiem to Die For* — Chapter I (WebGL2)](https://dedsecriley.github.io/requiem-to-die-for/)**

---

## 📸 In-Engine Screenshots (Godot 4.8 Vulkan Forward+ · 30 FPS render target / 60 Hz physics)

| Vietnam 1969 Opening Cutscene — Battlefield Chaos & UH-1 Hueys | 60-FPS 2-Bone Analytical IK Locomotion & Two-Handed M16A1 Carry |
| :---: | :---: |
| ![Vietnam 1969 Battlefield](docs/screenshots/opening/seq3_huey_battlefield.png) | ![Armed 60-FPS IK Running](docs/screenshots/opening/seq4_muddy_sprint.png) |

| Interactive Distressed Serif Title Screen (D-Minor Cello Motif) | Prestige Cinematic Home Screen (1976 Puerto Solís) |
| :---: | :---: |
| ![Opening Title Screen](docs/screenshots/opening/seq6_title_screen.png) | ![Requiem to Die For Home Screen](docs/screenshots/00_home_screen.png) |

| Coastal Arrival Terminal (Homecoming) | Wilhelm's 1976 Furnished Bungalow |
| :---: | :---: |
| ![Homecoming at Coastal Terminal](docs/screenshots/01_homecoming_terminal.png) | ![Wilhelm's House](docs/screenshots/02_wilhelm_house.png) |

| Therapy Session with Dr. Elena Ruiz | Calle de las Palmas & Neighborhood Market |
| :---: | :---: |
| ![Dr. Elena Ruiz's Office](docs/screenshots/03_therapy_office.png) | ![Puerto Solís Neighborhood](docs/screenshots/04_puerto_solis_neighborhood.png) |

| Scenic Coastal Highway & Warsaw Motor Works | Golden-Hour Overlook (Mission 01 Epilogue) |
| :---: | :---: |
| ![Coastal Highway & Warsaw Motor Works](docs/screenshots/05_coastal_highway_warsaw.png) | ![Scenic Viewpoint](docs/screenshots/06_scenic_viewpoint.png) |

| Mission 02: *Rust and Daylight* — Furnished Warsaw Motor Works Interior | 1974 Classic Sedan — First-Person Analog Cockpit View |
| :---: | :---: |
| ![Warsaw Motor Works Interior](docs/screenshots/07_warsaw_workshop_m02.png) | ![1974 Sedan Cockpit View](docs/screenshots/08_cockpit_1974_sedan.png) |

---

## 🌴 Story & Setting — 1976 Puerto Solís

It is spring **1976** in **Puerto Solís**, a sunlit tropical coastal town of pastel plaster bungalows, palm-lined avenues, corner markets, and winding cliffside roads.

You play as **Wilhelm**, a disciplined, courteous, athletic Asian American Vietnam War veteran returning to his adopted hometown to rebuild a peaceful civilian life. Guided by quiet therapy sessions with **Dr. Elena Ruiz** and reunited with his childhood friend **Mateo Navarro**, Wilhelm agrees to inspect an old coastal garage—**Warsaw Motor Works**—setting in motion a 16-chapter narrative campaign.

### Mission 01: *Prelude Before Storm* (Playable Vertical Slice)
Every major chapter follows a strict three-part cinematic structure:
1. **Cinematic Prologue (7 Beats)**: Homecoming at the coastal terminal with Héctor's 1974 taxi → arrival at Wilhelm's house → sensitive fictional monsoon nightmare (accessibility-scaled, zero strobing) → awakening in distress → morning civilian adjustment → substantial therapy conversation with Dr. Elena Ruiz → warm reunion with Mateo Navarro.
2. **Uninterrupted Interactive Gameplay (Zero Compulsory Combat)**: Free exploration of Wilhelm's neighborhood, companion walking with Mateo, optional contextual conversations with Doña Rosa (Market) and Tomás (Café), boarding Mateo's 1974 coastal sedan, driving along the scenic coastal highway past **Warsaw Motor Works**, and arriving at the Scenic Viewpoint.
3. **Cinematic Epilogue (6 Beats)**: Golden-hour reflection on past and future, Mateo proposing their 50/50 transportation and repair partnership, Wilhelm agreeing to visit the workshop, *Warsaw Motor Works* foreshadowing, and handoff to **Mission 02: *Rust and Daylight***.

### Mission 02: *Rust and Daylight* (Playable in v0.2)
1. **Cinematic Prologue (4 Beats)**: Morning arrival at **Warsaw Motor Works**—opening the bays to inspect the hydraulic lift, workbench, and their first client's stalled 1972 coastal delivery truck.
2. **Uninterrupted Interactive Gameplay**: Inspect the stalled truck, drive Mateo's 1974 sedan back to Puerto Solís Market to collect the **Spare Parts Crate**, return to Warsaw Motor Works, and install the replacement belt, hose, and spark plugs.
3. **Cinematic Epilogue (4 Beats)**: First engine turnover, honest invoice earned, founding Warsaw Motor Works, and subtle foreshadowing of the Harbor Syndicate leading into **Mission 03: *Harbor Timetable***.

---

## 🕹️ Controls

| Action | Key |
| :--- | :--- |
| Move / Steer & Throttle | `W A S D` or Arrow Keys |
| Walk Toggle / Crouch / Sprint | `Alt` / `C` / `Shift` |
| Jump / Vehicle Handbrake | `Space` |
| Camera Orbit / Shoulder Switch / Cockpit & FP View | Mouse / `Q` / `V` |
| Interact / Talk / Open Door / Enter Car | `E` |
| Exit Vehicle | `F` |
| 1976 AM Radio / Headlights / Rain Wipers | `R` / `L` / `K` |
| Toggle live map (north up, gold objective, P for parked sedan) | `M` |
| Toggle Minimal HUD / Skip Cinematic | `H` / `Space` |
| Pause menu / Back (settings, atlas, checkpoint records) | `Esc` / controller Start |
| Physics & Performance Diagnostics Overlay | `F3` |

---

## ♿ Accessibility-First Features

- **Content & Accessibility Notice** on launch.
- Independent **Dialogue**, **Music**, and **SFX** volume buses with a hard `-1.5 dBFS` peak limiter (`default_bus_layout.tres`).
- **Subtitles** toggle & live text scaling (`0.75x–1.75x`).
- **Nightmare Intensity** slider, **Sudden-Noise Intensity** limiter, **Screen Distortion** toggle, **Camera Shake** scale, and **Reduced Motion** mode.
- **Deterministic Cinematic Skip & Replay** for both Prologue and Epilogue.

---

## 🏗️ Technical Architecture & Pipelines

- **Godot 4.8 Core (`scripts/autoload/`)**: 8 singletons (`GameState`, `AccessibilityManager`, `AudioManager`, `DialogueManager`, `CinematicDirector`, `MissionManager`, `SaveManager`, `Diagnostics`).
- **Data-Driven Cinematics & Dialogue (`data/`)**: 36 Mission 01 lines with stable IDs, weighted ambient dialogue pools with cooldowns, JSON cinematic timelines, and a 16-mission campaign manifest (`data/campaign/campaign_manifest.json`).
- **Blender 5.3 Headless 3D Pipeline (`tools/blender/`)**: Generates 10 rigged & animated `.glb` characters (humanoid armatures, facial shape keys, 10 NLA animations), 2 period 1974 vehicles, and 8 period 1976 props.
- **Open-Source PBR Textures, Audio & Neural Voices (`tools/`)**:
  - **Poly Haven Open API** (`tools/textures/fetch_polyhaven_pbr.mjs`) for 1K **CC0** PBR albedo/normal/roughness maps (coastal sand, asphalt, stucco, concrete, wood planks).
  - **Rhasspy Piper Neural TTS** (`tools/audio/generate_piper_voices.mjs`) generating **44 offline `.ogg` voice lines** across Mission 01 & Mission 02 (`en_US-ryan-medium`, `en_US-amy-medium`, `en_US-joe-medium`), peak-limited to `-1.5 dBFS`, with browser **Web Speech API** fallback.
  - **Wikimedia Commons Open API** (`tools/audio/fetch_cc0_audio.mjs`) for Public Domain & CC BY-SA field recordings, plus restrained original acoustic guitar, soft piano, and 1976 AM radio cues.
  - Full asset provenance (93 registered assets) tracked in [`ASSET_REGISTRY.json`](ASSET_REGISTRY.json) and [`LICENSES.md`](LICENSES.md).

---

## 🚀 Running Locally & Automated Tests

```powershell
# 1. Validate all 13 design docs, dialogue IDs, canonical rules & asset registry
node tools/validate_project.mjs

# 2. Run headless Godot 4.8 automated regression test suite (40/40 passing)
Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/run_tests.gd

# 3. Play locally in Godot 4.8
Godot_v4.8-stable_win64.exe --path .
```

---

## 📄 Design & Production Documentation
- [`AGENTS.md`](AGENTS.md) · [`GAME_DESIGN.md`](GAME_DESIGN.md) · [`CHARACTER_BIBLE.md`](CHARACTER_BIBLE.md) · [`STORY_BIBLE.md`](STORY_BIBLE.md) · [`WORLD_BIBLE.md`](WORLD_BIBLE.md)
- [`CINEMATIC_DIRECTION.md`](CINEMATIC_DIRECTION.md) · [`ROADMAP.md`](ROADMAP.md) · [`ARCHITECTURE.md`](ARCHITECTURE.md) · [`PERFORMANCE_BUDGET.md`](PERFORMANCE_BUDGET.md) · [`TEST_PLAN.md`](TEST_PLAN.md) · [`PROGRESS.md`](PROGRESS.md)
- Mission 01 Screenplay: [`narrative/missions/mission_01_prelude_before_storm.md`](narrative/missions/mission_01_prelude_before_storm.md)
