# PROGRESS.md — Requiem to Die For Production Log

## Current Milestone
- **Completed**: **Requiem to Die For — v0.3 Release (Realistic 9.81 m/s² Physics, Rebuilt Locomotion, `VehicleBody3D` + 1970s Cockpit View, 8 Road Surfaces, Staged Vehicle Damage, Health/Stamina & Gradual Regen, Minimal Contextual HUD, Hinged Doors & Movable Props, Time/Weather, Chatterbox/Orpheus Voice Pipeline)**
- **Live Playable Link**: `https://dedsecriley.github.io/requiem-to-die-for/`
- **Repository**: `https://github.com/dedsecriley/requiem-to-die-for`
- **Automated Tests**: `77 passed, 0 failed` (`48/48` Mission/Narrative + `29/29` Physics/Sandbox) | 93 assets registered in `ASSET_REGISTRY.json`
- **Engine**: Godot 4.8.stable (Forward+ Desktop / GL Compatibility WebGL2)
- **3D Pipeline**: Blender 5.3.1 headless Python generators

## Completed Deliverables
- [x] **Permanent Design Documents (13/13)**: `AGENTS.md`, `GAME_DESIGN.md`, `CHARACTER_BIBLE.md`, `STORY_BIBLE.md`, `WORLD_BIBLE.md`, `CINEMATIC_DIRECTION.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `ASSET_REGISTRY.json`, `LICENSES.md`, `PERFORMANCE_BUDGET.md`, `TEST_PLAN.md`, `PROGRESS.md`.
- [x] **Canonical Narrative & Campaign Framework**: `narrative/missions/mission_01_prelude_before_storm.md`, 36 machine-readable Mission 01 dialogue lines (`data/dialogue/mission_01/`), weighted ambient dialogue pools (`data/ambient_dialogue/`), and 16-mission `data/campaign/campaign_manifest.json`.
- [x] **Godot 4.x Architecture & UI**: `project.godot`, `default_bus_layout.tres` (peak-limited), 8 autoloads (`GameState`, `AccessibilityManager`, `AudioManager`, `DialogueManager`, `CinematicDirector`, `MissionManager`, `SaveManager`, `Diagnostics`), Content Warning, Main Menu, Accessibility Settings, Subtitles, Objective Tracker, and Mission Complete replay menu.
- [x] **Blender 5.3 Rigged 3D Assets (20 GLBs)**:
  - 10 rigged & animated characters (`char_wilhelm`, `char_mateo`, `char_elena`, `char_taxi_driver`, `char_receptionist`, `char_shopkeeper_market`, `char_shopkeeper_cafe`, `char_civilian_01`, `char_security_01`, `char_memory_01`) with humanoid armatures, facial shape keys, 1976 outfits, Wilhelm's glasses socket, and 10 NLA animations.
  - 2 period 1974 vehicles (`mateo_sedan_1974.glb`, `hector_taxi_1974.glb`).
  - 8 period 1976 Puerto Solís props (`palm_tree`, `rotary_phone`, `transistor_radio`, `therapy_armchair`, `market_crate_mangoes`, `cafe_table_set`, `street_lamp_1976`, `bed_iron_1976`).
- [x] **Original Audio & Music (7 WAVs)**: Peak-limited acoustic guitar & soft piano themes, 1976 AM radio cue, coastal waves, interior room tone, and gentle monsoon rain.
- [x] **Mission 01 Complete Vertical Slice**:
  - 7-beat Cinematic Prologue (`data/cinematics/mission_01/prologue.json`)
  - Uninterrupted Interactive Gameplay (Puerto Solís neighborhood, Mateo companion AI, Doña Rosa & Tomás optional ambient interactions, Mateo's 1974 sedan entry/exit & coastal highway driving, Warsaw Motor Works exterior, Scenic Viewpoint trigger; zero compulsory combat)
  - 6-beat Cinematic Epilogue (`data/cinematics/mission_01/epilogue.json`) with Mission 02 handoff.

## Remaining Issues & Next Milestone
- **Voice Audio (Honest Status)**: No local neural TTS engine was detected in this environment; all 36 Mission 01 lines run with synchronized subtitles, estimated pacing, and facial expression/lip-sync hooks. Integrating Piper or an authorized original voice cast is the top audio upgrade for Milestone 02.
- **Visual Polish**: Upgrade procedural modular stucco facades with high-res CC0 PBR albedo/normal/roughness textures (ambientCG / Poly Haven) and add Blender-rendered character reference sheets & LOD1/LOD2 meshes.
- **Next Milestone**: **Mission 02 — *Rust and Daylight*** (Warsaw Motor Works interior bay, spare parts sourcing, first vehicle repair loop) + live GPU FPS/draw-call profiling on user display.
