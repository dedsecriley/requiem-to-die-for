# PROGRESS.md — Requiem to Die For Production Log

## Current Milestone
- **Completed**: **Requiem to Die For — v0.6 Release (Complete 3D Visual & Physical Reconstruction: Multi-Mesh PBR Characters with Scalp-Conformed 3D Hair & 24 Biomechanical Animations, Corrected Forward-Facing Locomotion, Physically Aligned `InteractionAnchor` Seating/Sleeping, Sculpted 1974 Sedans & Analog Cockpit, Pitched-Roof 1976 Puerto Solís Architecture Kit, Prestige Home & Loading Screens)**
- **Live Playable Link**: `https://dedsecriley.github.io/requiem-to-die-for/`
- **Repository**: `https://github.com/dedsecriley/requiem-to-die-for`
- **Automated Tests**: `113 passed, 0 failed` (`58/58` Mission/Narrative/UI + `55/55` Physics/Locomotion/Reconstruction) | 116 assets registered in `ASSET_REGISTRY.json`
- **Measured Native Performance**: `1.32 ms/frame` avg CPU / `1.16 ms/frame` avg GPU @ 1280×720 Vulkan Forward+ (NVIDIA GeForce RTX 5050 Laptop GPU, 475-frame live approval capture)
- **Engine**: Godot 4.8.stable (Forward+ Desktop / GL Compatibility WebGL2)
- **3D Pipeline**: Blender 5.3.1 + MakeHuman CC0 1.0 + Nano Banana 3 4-View Turnaround Baking

## Completed Deliverables
- [x] **Prestige Home Screen & Loading Screen (v0.5)**: Full-bleed Nano Banana 3 1976 Puerto Solís golden-hour & dusk key art (`bg_home_screen.png`, `bg_loading_screen.png`), subtle Ken Burns zoom, acoustic guitar title theme, progress-bar Loading Screen with rotating 1976 tips, Chapter Select (Missions 01–02), Controls & Accessibility modal, and Credits & Licenses modal.
- [x] **Genuine MakeHuman CC0 + Nano Banana 4-View 3D Characters (v0.5)**: Converted all 5 core Mission 01 characters (`char_wilhelm`, `char_mateo`, `char_elena`, `char_taxi_driver`, `char_shopkeeper_market`) using clean 13,378-face MakeHuman CC0 meshes, 2048×2048 Cycles 4-view baked albedo textures, 17-bone smooth inverse-distance skinning, 5 facial shape keys, and 19 whole-body animations; documented in `ASSET_TRACEABILITY.md` with side-by-side QA renders (`docs/qa_comparisons/`).
- [x] **Permanent Design Documents (13/13)** + `ASSET_TRACEABILITY.md`, `ASSETS_3D_PLAN.md`, `VOICES_PLAN.json`.
- [x] **Canonical Narrative & Campaign Framework**: Mission 01 (`mission_01_prelude_before_storm.md`, 36 lines) + Mission 02 (`mission_02_rust_and_daylight.md`, 8 lines) = 44 dialogue lines, weighted ambient dialogue pools, and 16-mission `campaign_manifest.json`.
- [x] **44 Offline Neural Voice Lines + Local Emotional TTS Pipeline**: Rhasspy Piper neural `.ogg` voices peak-limited to `-1.5 dBFS`, Web Speech API fallback, and `tools/generate_voices.py` supporting Chatterbox TTS / Orpheus-3B.
- [x] **Physics, Locomotion, Driving & Sandbox Overhaul**: `9.81 m/s²` fixed 60 Hz physics, `VehicleBody3D` + 4× `VehicleWheel3D` 1974 coastal sedan with working analog first-person cockpit (`SteeringWheel`, `SpeedometerNeedle`, `FuelNeedle`, `Wiper_L/R`, headlights), 8 road surfaces, staged damage, 100 HP gradual delayed health regen, stamina, hinged doors, sleep-optimized movable props, furnished 3-room bungalow, time/weather cycle, and `F3` diagnostics.

## Remaining Issues & Next Milestone
- **Secondary NPCs**: 5 background NPCs (`char_receptionist`, `char_shopkeeper_cafe`, `char_civilian_01`, `char_security_01`, `char_memory_01`) still use the Blender stylized rigs and can be upgraded to the MakeHuman CC0 + 4-view turnaround pipeline in the next pass.
- **Next Milestone**: **Mission 03 — *Harbor Timetable*** + upgrading the remaining 5 secondary NPCs to MakeHuman CC0 4-view meshes.
