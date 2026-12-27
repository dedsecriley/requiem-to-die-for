# PROGRESS.md — Requiem to Die For Production Log

## Current Milestone
- **Completed**: **Requiem to Die For — v0.7 Release (Branded Launch Emblem, Split-Mood Loading Screen, Live 3D Atmospheric Menu Camera, 7-Shot Opening Wartime Memory & Bedroom Awakening Cinematic with 1970s Tracked APC & 12-Chunk Pre-Fractured `DestructibleWall` Physics, 27-Bone Anatomical Rig with 16 FACS/Viseme Blend Shapes & Phoneme-Timed Lip-Sync)**
- **Live Playable Link**: `https://dedsecriley.github.io/requiem-to-die-for/`
- **Repository**: `https://github.com/dedsecriley/requiem-to-die-for`
- **Automated Tests**: `140 passed, 0 failed` (`63/63` Mission/Narrative/Cinematic/UI + `77/77` Anatomy/FACS/Viseme/Physics) | 124 assets registered in `ASSET_REGISTRY.json`
- **Measured Native Performance**: `1.87 ms/frame` avg CPU / `1.41 ms/frame` avg GPU @ 1280×720 Vulkan Forward+ (NVIDIA GeForce RTX 5050 Laptop GPU, 502-frame live approval capture)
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

## Campaign checkpoint and replay fixes after v0.7

- Moved chapter setup, objectives and rewards into the manifest. Separated
  shared scenery construction and completion UI. Added workshop autosaves,
  legacy checkpoint fallback, replay isolation and audio teardown.
- Godot 4.8 headless runs passed 63 general, 77 physics and 32 campaign checks.
  Static validation covered 46 dialogue lines. Added campaign checks to CI.
- Reviewed local Vulkan captures of the menu, Mission 02 prologue, resumed
  gameplay, completion and replay. Adjusted spawn facing and objective wrapping.
  The RTX 3060 rendered 120 frames in 1.168 seconds at 1920×1080 during a
  stationary workshop sample. This sample excludes loading and driving.
- The world is still loaded together. District streaming and a full driving
  performance run remain future work.

## 2026-12-28 — Puerto Solís garage and street assets

- Integrated four CC0 garage GLBs and six Downtown City MegaKit models.
  Retained seven animation clips and tied the chest lid to the repair stage.
  Aligned garage boundaries, bench and forecourt, and reused market crates.
- Verified 63 general, 77 physics and 46 campaign checks in Godot 4.8.
  Reviewed 1080p Vulkan captures and cinematic replay. A stationary workshop
  sample took 1.463 seconds for 120 frames on the RTX 3060. This does not
  measure the full drive or web build.
- [Asset review, screenshots and missing recordings](docs/asset-review/README.md).

## 2026-12-28 — Coastal route and inland skyline

- Integrated two CC0 Downtown City road decals and their shared atlas. Added a
  market crossing and 180 m of double yellow line ending before the overlook.
  Reused the foliage cluster in batches, with procedural grasses and distant
  hills. The added scenery does not affect driving collision.
- Passed 63 general, 77 physics and 52 campaign checks. Inspected the
  [route captures](docs/asset-review/coastal-route.jpg). A stationary workshop
  run on the RTX 3060 took 1.166 seconds for 120 frames at 1920×1080.
  X11 reported NO GRAB once at the gameplay transition. A focused 960×540
  repeat confirmed mouse capture and logged no errors.

## 2026-12-28 — Sedan drive direction fix

- Godot's `VehicleBody3D` pushes along local +Z, but the sedan model, steered
  wheels, headlights and cameras face local -Z. W drove the car backwards
  toward the chase camera, the gear readout showed R, and S applied more
  drive instead of braking. `classic_vehicle.gd` now applies `DRIVE_SIGN`.
- A headless flat-ground probe now shows W reaching 45 km/h toward the
  modelled front in 3.6 s, gears 1→2, A turning left, and S braking from
  43 km/h to a stop in about 1.5 s before reversing.
- Added a physics regression test that fails on the old code. Passed 63
  general, 80 physics and 52 campaign checks. Not yet driven on the real
  coastal route with a display.
- Asset audit: 139 registry entries match 139 files. The only missing
  references are `m01_open_001.ogg` and `m01_open_002.ogg`. Piper is not
  installed locally, so they were not generated.
