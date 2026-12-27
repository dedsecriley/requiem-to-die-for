# Requiem to Die For

> **A cinematic third-person open-world narrative game set in 1976 Puerto Solís — built in Godot 4.8 with a Blender 5.3 procedural 3D pipeline.**

[![Play in Browser](https://img.shields.io/badge/Play%20Now-Live%20WebGL2%20Build-2ea44f?style=for-the-badge&logo=godotengine)](https://pathakanurag437-droid.github.io/requiem-to-die-for/)
[![Engine](https://img.shields.io/badge/Godot-4.8-478cbf?style=for-the-badge&logo=godotengine)](https://godotengine.org/)
[![3D Pipeline](https://img.shields.io/badge/Blender-5.3-e87d0d?style=for-the-badge&logo=blender)](https://www.blender.org/)
[![Tests](https://img.shields.io/badge/Headless%20Tests-40%2F40%20Passing-success?style=for-the-badge)](tests/run_tests.gd)

### 🎮 Play Online
👉 **[Play *Requiem to Die For* — Mission 01: Prelude Before Storm (WebGL2)](https://pathakanurag437-droid.github.io/requiem-to-die-for/)**

---

## 📸 In-Engine Screenshots (Godot 4.8 Vulkan Forward+)

| Coastal Arrival Terminal (Homecoming) | Wilhelm's 1976 Bungalow Interior |
| :---: | :---: |
| ![Homecoming at Coastal Terminal](docs/screenshots/01_homecoming_terminal.png) | ![Wilhelm's House](docs/screenshots/02_wilhelm_house.png) |

| Therapy Session with Dr. Elena Ruiz | Calle de las Palmas & Neighborhood Market |
| :---: | :---: |
| ![Dr. Elena Ruiz's Office](docs/screenshots/03_therapy_office.png) | ![Puerto Solís Neighborhood](docs/screenshots/04_puerto_solis_neighborhood.png) |

| Scenic Coastal Highway & Warsaw Motor Works | Golden-Hour Overlook (Mission 01 Epilogue) |
| :---: | :---: |
| ![Coastal Highway & Warsaw Motor Works](docs/screenshots/05_coastal_highway_warsaw.png) | ![Scenic Viewpoint](docs/screenshots/06_scenic_viewpoint.png) |

---

## 🌴 Story & Setting — 1976 Puerto Solís

It is spring **1976** in **Puerto Solís**, a sunlit tropical coastal town of pastel plaster bungalows, palm-lined avenues, corner markets, and winding cliffside roads.

You play as **Wilhelm**, a disciplined, courteous, athletic Asian American Vietnam War veteran returning to his adopted hometown to rebuild a peaceful civilian life. Guided by quiet therapy sessions with **Dr. Elena Ruiz** and reunited with his childhood friend **Mateo Navarro**, Wilhelm agrees to inspect an old coastal garage—**Warsaw Motor Works**—setting in motion a 16-chapter narrative campaign.

### Mission 01: *Prelude Before Storm* (Playable Vertical Slice)
Every major chapter follows a strict three-part cinematic structure:
1. **Cinematic Prologue (7 Beats)**: Homecoming at the coastal terminal with Héctor's 1974 taxi → arrival at Wilhelm's house → sensitive fictional monsoon nightmare (accessibility-scaled, zero strobing) → awakening in distress → morning civilian adjustment → substantial therapy conversation with Dr. Elena Ruiz → warm reunion with Mateo Navarro.
2. **Uninterrupted Interactive Gameplay (Zero Compulsory Combat)**: Free exploration of Wilhelm's neighborhood, companion walking with Mateo, optional contextual conversations with Doña Rosa (Market) and Tomás (Café), boarding Mateo's 1974 coastal sedan, driving along the scenic coastal highway past **Warsaw Motor Works**, and arriving at the Scenic Viewpoint.
3. **Cinematic Epilogue (6 Beats)**: Golden-hour reflection on past and future, Mateo proposing their 50/50 transportation and repair partnership, Wilhelm agreeing to visit the workshop, *Warsaw Motor Works* foreshadowing, and handoff to **Mission 02: *Rust and Daylight***.

---

## 🕹️ Controls

| Action | Key |
| :--- | :--- |
| Move / Steer & Throttle | `W A S D` or Arrow Keys |
| Sprint (On Foot) | `Shift` |
| Camera Orbit (On Foot) | Mouse |
| Interact / Talk / Enter Car | `E` |
| Exit Vehicle | `F` |
| Toggle 1976 AM Car Radio | `R` |
| Skip Cinematic (Restores Exact State) | `Space` |
| Accessibility & Audio Settings | `Esc` |
| Developer Diagnostics Overlay (FPS / State) | `F3` |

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
- **Open-Source Audio & Web APIs (`tools/audio/`)**:
  - **Wikimedia Commons Open API** (`tools/audio/fetch_cc0_audio.mjs`) for Public Domain & CC BY-SA field recordings, peak-limited via `ffmpeg`.
  - **Browser Web Speech API** (`window.speechSynthesis` via Godot `JavaScriptBridge`) providing live per-character spoken dialogue in the WebGL2 build.
  - Restrained original procedural acoustic guitar, soft piano, and 1976 AM radio cues (`tools/audio/generate_audio.mjs`).
  - Full asset provenance tracked in [`ASSET_REGISTRY.json`](ASSET_REGISTRY.json) and [`LICENSES.md`](LICENSES.md).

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
