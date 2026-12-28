# PROGRESS.md — Requiem to Die For Production Log

## Current Milestone
- **Ready for Pre-Deployment Approval (`feat/opening-cinematic-v08`)**: **Requiem to Die For — v0.8 (Global 60 FPS Lock, 60-FPS 2-Bone Analytical IK Human Locomotion & Two-Handed 1968 M16A1 Rifle Carry, True 1:1 60.0-Second Vietnam War Flashback Opening Cutscene with 7 Active Squad Soldiers & Battlefield Destruction, and Unhurried Cinematic Loading Screen Direction)**
- **Live Playable Link (v0.7 preserved until v0.8 approval)**: `https://dedsecriley.github.io/requiem-to-die-for/`
- **Repository**: `https://github.com/dedsecriley/requiem-to-die-for`
- **Automated Tests**: `180 passed, 0 failed` (`63/63` Mission/Narrative/Cinematic/UI + `77/77` Anatomy/FACS/Viseme/Physics + `40/40` Opening Cinematic 60-FPS & Armed IK QA) | 126 assets registered in `ASSET_REGISTRY.json`
- **Measured Native 60-FPS Performance**: `1.59 ms/frame` avg CPU / `1.56 ms/frame` avg GPU @ 1280×720 Vulkan Forward+ (NVIDIA GeForce RTX 5050 Laptop GPU, 3,601-frame / 60.00-second 1:1 capture; `1,139` avg draw calls, `1,660` peak draw calls, `101.4 MB` static memory)
- **Engine**: Godot 4.8.stable (`run/max_fps=60`, `physics_ticks_per_second=60`, `vsync_mode=1` — Forward+ Desktop / GL Compatibility WebGL2)
- **3D Pipeline**: Blender 5.3.1 + MakeHuman CC0 1.0 + 60-FPS Armature-Space 2-Bone Analytical Inverse Kinematics

## Completed Deliverables
- [x] **v0.8 Opening Cinematic Polish, 60-FPS Analytical IK & Armed Battlefield Reconstruction**:
  - Locked entire game to deterministic `60 FPS` (`run/max_fps=60`, `physics_ticks_per_second=60`).
  - Built 11 period-accurate 3D Vietnam battlefield & weapon GLBs in Blender 5.3 (`m16a1_service_rifle_1968.glb`, `m1_helmet_1968.glb`, `sandbag_bunker_1968.glb`, `crater_mud_berm.glb`, `burning_hut_ruin.glb`, `uh1_huey_wreckage.glb`, `uh1_huey_1970s.glb`, `vietnam_jungle_hut.glb`, `fallen_mossy_log.glb`, `concealed_pit_trap.glb`, `tropical_canopy_tree.glb`, `jungle_fern_clump.glb`).
  - Rebuilt all 7 multi-mesh PBR characters (including `char_wilhelm_memory` and `char_soldier_vietnam`) with exact MakeHuman wrist/finger joint centers, exposed 5-finger hands, body-conformed multi-bone M1956 webbing, and 37 dense 60-FPS 2-Bone Analytical IK animations (`TacticalStaggerRifle`, `TacticalSprintRifle`, `SquadAdvanceRifle`, `CrouchFireCover`, `JumpOverLogRifle`, `Walk`, `Jog`, `Sprint`, etc.).
  - Populated the 1:1 60.0-second Opening Cutscene (`cinematics/opening/cinematic_timeline.gd`) with Wilhelm wielding his 1968 M16A1 in closed-chain two-handed carry, 7 animated US infantry squad soldiers, 3 sandbag bunkers, 5 mud blast craters, 3 burning hut ruins, downed Huey wreckage, 3 airborne UH-1 Hueys, timed mortar blasts, and interactive distressed serif Title Screen (`title_overlay.gd`) backed by a 7-bus dynamic low-pass audio mix and original D-minor solo cello motif.
  - Upgraded `scripts/ui/hud_controller.gd` with unhurried (`3.6s–3.8s`) atmospheric Loading Screen direction featuring smooth fade curtains, Kodachrome parallax drift, 1976 epigraph quote, staged status updates, and Hermite-eased progress bar.
- [x] **v0.7 Branded Launch, Split-Mood Loading Screen, 7-Shot Bedroom Awakening & 16-FACS/Viseme Lip-Sync**.
- [x] **v0.5–v0.6 Prestige Home Screen, MakeHuman CC0 Multi-Mesh PBR Characters, Architecture Kit & Sculpted 1974 Vehicles**.
- [x] **Canonical Narrative, 44 Offline Neural Voice Lines & Physics/Driving/Health Simulation Overhaul**.

## Remaining Issues & Next Milestone
- **Pre-Deployment Gate**: Awaiting user review & approval of `docs/recordings/v08_full_60s_opening_cutscene.mp4` before merging `feat/opening-cinematic-v08` into `main` and publishing to GitHub Pages.
- **Next Milestone**: **Mission 03 — *Harbor Timetable*** + upgrading the remaining 5 secondary background NPCs to the 60-FPS 2-Bone Analytical IK MakeHuman pipeline.
