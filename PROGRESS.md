# PROGRESS.md — Requiem to Die For Production Log

## Chapter I default launch

Godot F5 and exports now start Chapter I. The chapter test uses the configured main scene and passed five missions and 70 dialogue beats. Project validation passed. Rebuilt the local PCK, inspected the rendered opening and observed 60 FPS during a short 960×540 RTX 3060 launch. Godot reported one resource still in use after the automated test and three on forced cinematic exit.

## Merged hospital and navigation branches, review fixes, and exit-leak cleanup

Merged `chapter-hospital` (`7f7abbb`) and `chapter-navigation` (`40217fc`) into `main`. Resolved all three P1 and three P2 findings from the independent review:
- Focus-gain mouse capture retry in `player_controller.gd` and focus-guarded settings close in `hud_controller.gd` (`f69f3a5`).
- `refresh_interaction_prompt()` on HUD restore and settings close so prompts do not stay hidden (`f69f3a5`).
- Null guards for hospital props, seat modifiers, skeletons, signal disconnects, and bone indices in `chapter_sets.gd` (`f69f3a5`).
- `AudioManager.stop_all()` scoped to managed channels with `stop_tree_audio()` exposed for teardown (`87c731b`).
- Segment-vs-collider validation with player clearance, blocked-target resolution, no-route map feedback, shared scene layout/cache keys, and closed hospital geometry in `navigation_data.gd` and `navigation_map.gd`, plus segment regression checks in `tests/run_chapter_navigation.gd` (`5a30534`).
- Headless audio mixer drain and detached HUD cleanup in all four test suites (`4c77eea`), plus `stop_tree_audio()` in `tests/run_chapter_navigation.gd`, bringing headless exit leaks to zero across `run_navigation.gd`, `run_chapter_navigation.gd`, `run_tests.gd`, `run_campaign_tests.gd`, and `run_physics_tests.gd`.

### Verification on `main`
- `node tools/validate_project.mjs`: passed (116 dialogue lines checked).
- `tests/run_navigation.gd`: 0 failures, 0 exit leaks.
- `tests/run_chapter_navigation.gd`: 0 failures, 0 exit leaks (includes garage-pier segment check, legacy vs Chapter I layout separation, and closed-hospital no-route check).
- `tests/run_tests.gd`: 63 passed, 0 failed, 0 exit leaks.
- `tests/run_campaign_tests.gd`: 53 passed, 0 failed, 0 exit leaks.
- `tests/run_physics_tests.gd`: 80 passed, 0 failed, 0 exit leaks.
- `tests/run_chapter_one.gd --walk --drive --motion`: all 5 missions, 64 + 6 beach lines, `CH01_COMPLETE: true`; rebuilt `build/chapter01.pck`.

### Parallel Worktree & Conflict-Avoidance Notes
- Merged branches (safe to base new worktrees from `origin/main` or prune when no longer needed):
  - `chapter-taxi` (`92fc2d9`) — merged into `main`.
  - `chapter-hospital` (`f6e6bea`) — merged at `7f7abbb`.
  - `chapter-navigation` (`a9c7ec5`) — merged at `40217fc`.
- Always create new feature worktrees from the latest `main` (`origin/main`) rather than older branch tips, and assign disjoint files per parallel agent.
- Avoid concurrent edits to `PROGRESS.md` in feature branches; record final integration summaries on `main` after merging to prevent merge-conflict markers.
- Keep `AudioManager.stop_all()` scoped to managed channels; call `AudioManager.stop_tree_audio()` only in teardown/exit paths.
- When changing navigation layouts or interior geometry (`chapter_sets.gd`, `puerto_solis.gd`), update the shared layout in `navigation_data.gd` and verify with `tests/run_chapter_navigation.gd`.

## Chapter I navigation and doorway guidance

Added `scripts/ui/navigation_data.gd` with exact world-grid floorplans, interior dividers, doorway thresholds, room labels, cardinal compass helpers, and a cached grid-based A* obstacle-avoidance router for the airport terminal, Wilhelm's bungalow (front door, kitchen opening, bedroom opening), Dr. Ruiz's clinic (open south doorway), and Warsaw Motor Works (North/South bays around the center pier). Local routes (`<= 42 m`) use a `0.75 m` XZ grid with wall/fixture clearance padding, paved-surface cost preferences (keeping approaches on sidewalks and walkways), line-of-sight string-pulling, and doorway threshold crossing detection. Longer trips combine local A* ends with the highway corridor. Chapter I extra landmarks (Colmado Navarro shop, beach path, Mateo's spare room, and hospital) appear when active on the expanded `M` map.

Updated `scripts/ui/navigation_map.gd` with strict Cohen-Sutherland clipping for wall segments and doorway ticks, dynamic `ui_scale` sizing for 1280×720 and 1920×1080, active gold doorway chevrons, dashed route polylines with turn/doorway waypoint markers, footer next-turn/doorway hints, and safe off-screen gold markers showing arrow direction, cardinal bearing, and distance without overlapping HUD corners or duplicate doorway labels. Updated `scripts/ui/hud_controller.gd` and `scripts/missions/mission_01_world.gd` to suppress interaction prompts, ambient toasts, and navigation during cinematics and clear stale prompts on skip, objective changes, and reloads.

Follow-up fixes resolved all three previously reported issues:
- Replaced authored local waypoints with the grid-based A* obstacle-avoidance router in `scripts/ui/navigation_data.gd` (verified kitchen divider wall avoidance, walkway following, and garage bay/pier routing).
- Guarded mouse capture in `scripts/character/player_controller.gd` with `DisplayServer.window_is_focused()` to eliminate X11 `ERROR: NO GRAB` during unfocused windowed captures.
- Stopped and cleared audio streams before channel replacement and across the active scene tree during `AudioManager.stop_all()`, plus added teardown in `tests/run_navigation.gd`, eliminating exit leaks in both `tests/run_navigation.gd` and windowed `tests/run_chapter_one.gd --capture`.

Verification on `chapter-navigation` (fresh `XDG_DATA_HOME` per run, RTX 3060 Vulkan Forward+ for graphical captures):
- `node tools/validate_project.mjs`: passed (116 dialogue lines checked).
- `git diff --check`: clean.
- `tests/run_navigation.gd` (headless, fixed 60 FPS): `Navigation failures: 0`, 0 exit leaks.
- `tests/run_chapter_navigation.gd` (headless, fixed 60 FPS): `Chapter navigation failures: 0` (6 ObjectDB / 3 audio resources on headless dummy driver exit; 0 on windowed run).
- `tests/run_chapter_one.gd --walk --drive --capture` (windowed, fixed 24 FPS): exit 0, 1,377 frames, 64 + 6 dialogue lines, mean 29.05 ms/frame (max 544.01 ms), 0 `ERROR: NO GRAB`, 0 exit leaks.
- `tools/chapter_one.sh build`: rebuilt `build/chapter01.pck`.

Known limitations: the `M` map uses simplified furniture footprints and does not edit `chapter_play.gd` stage placement; in headless dummy-audio runs `tests/run_chapter_navigation.gd` can still report 3 audio resources in use if streams are swapped quickly before exit drain.

## Chapter I ground recovery

Wilhelm uses the supplied Quaternius `LayToIdle` motion from Universal Animation Library 2. The opening samples the retargeted animation on the cinematic clock. The left hand braces against the mud as he turns. He reaches for the rifle during the rise, takes hold at 10.55 seconds and brings it into a two-handed carry. The catalog contains 280 assets.

Reviewed the movement and hand contact in `build/Chapter-I-Recovery.mp4`. The 380-frame Vulkan capture on RTX 3060 at 1280×720 and 24 FPS averaged 1.42 ms CPU and 8.36 ms GPU render time per frame. All 56 opening and 80 physics checks passed. The packaged run completed all five missions and 70 dialogue lines, including jump and taxi clearance checks. Godot reported four resources in use at shutdown.

## Chapter I flyover and title revision

The three airborne Hueys now use the new Blender model with independent main and tail rotor animation. The descending aircraft meets the wreck at 27 seconds. Tree placement allows clearance for the huts, ruins, crowns and crash path. The playable coast uses trunk colliders on the individual trees and clustered groves. The title at 52 seconds plays the existing piano score with a surf fade. The studio catalog contains 279 assets.

Reviewed `build/Chapter-I-Opening-Review.mp4` at 1280×720 and 24 FPS. The 1,560-frame RTX 3060 capture averaged 1.20 ms CPU and 8.25 ms GPU rendering per frame. The title peaked at −10.4 dBFS. The 52 opening checks and 53 campaign checks passed. The rebuilt package completed all five missions with 70 dialogue lines, the jump and taxi clearance checks. Godot reported two live objects and one resource at shutdown.

## Chapter I vehicle and performance revision

The new taxi and sedan bodies use the supplied Quaternius car pack. Four rolling wheels are visible in the travel shots, and the test drive uses the same wheel geometry with Godot physics. The taxi stays on the street outside the café. The player walks from the sidewalk to the front door. Added the house frontage, furnished Mateo’s shop and dining area, and cleared vegetation out of the bedroom.

Wilhelm’s field model uses the civilian head in the prologue and both memories. The new poses cover the log jump, landing, sleeping, waking, reunion, meal and garage incident. The hand tracks the wrench until release. The updated review shows the drop and collapse from a lower camera. Eleven new Sonniss cues cover the valley, breathing, flyover, impacts, engine and workshop. The catalog now lists 278 assets.

Ran the full packaged route, including all 70 lines, and resumed from the overnight and post-incident checkpoints. All 235 legacy assertions passed. The motion check measured a 1.05 m jump and an unobstructed taxi route at 303 sampled positions. Godot continues to report audio resources at shutdown.

The updated `build/Chapter-I-Review.mp4` combines the continuous run with a retake from the garage incident. The 9,490-frame run at 1280×720 and 24 FPS on RTX 3060 averaged 1.48 ms CPU and 6.95 ms GPU rendering per frame. The 1,310-frame retake averaged 1.45 ms CPU and 5.04 ms GPU. These measurements are from movie capture.

## Chapter I playable draft

The Chapter I launcher runs the existing prologue and five missions through the hospital and closing montage. The [play guide](OPENING_PLAN.md) describes the controls, save slot and differences from the earlier campaign. Added a gold objective marker for each interaction, a hallway route, clinic responses, the beach conversation, the garage test drive, a single $45 payment and persistent story flags. Space skips a cinematic and R replays the last cut on foot.

The studio drive was available for asset work. Saved the Blender 5.3 recipe in `game-studio/projects/requiem/work/chapter_one_props.py` and refreshed the catalog. The registry now has 258 assets, including five additional Quaternius models and 66 new temporary Piper lines. All 70 script lines play in the chapter. The garage incident is scripted and awards no payment.

The full walk and drive passed at fixed 60 and 24 FPS. The normal-timing 60 FPS run took 19,649 frames from title confirmation. Tested all four clinic responses, five cut replays, the return drive checkpoint and reloads before and after the incident. The prologue ran separately without skipping. All 235 existing assertions passed, along with navigation, airport, audio and resume checks. The validator checked 116 dialogue lines. Godot still reports audio resources in use on shutdown.

The local review video is `build/Chapter-I-Review.mp4`. It combines the full opening and corrected clinic footage with the earlier continuous run at the clinic exit. At 1280×720 and fixed 24 FPS on RTX 3060, the 8,028-frame run averaged 1.50 ms CPU and 7.86 ms GPU rendering per frame. The 3,380-frame opening retake averaged 1.69 ms CPU and 4.90 ms GPU. These figures measure Godot movie capture with scripted input. The final pack is `build/chapter01.pck`.

The clinic and hospital shots use revised chair placement and a procedural seated pose. The current draft uses short district transitions and simplified repairs. The cast still needs detailed acting, vehicle occupants and full facial animation. Further production work includes business management, vehicle customization, NPC schedules and richer outdoor environments.

## Sonniss sound integration

Cataloged 605 distinct WAVs and matched every filename to the supplied spreadsheet. Verified 490 duplicate recordings by SHA-256. The original files and duplicate batches are under art/inbox/sonniss_gdc and art/inbox/sonniss_gdc_batches. The game registry now contains 187 assets.

The airport preview uses a 30-second loop of voices and insects, a distant aircraft pass and an 8 dB reduction in ambience during the taxi conversation. The market uses a positional town square loop. New sounds cover sedan and wooden door interactions. The airport preview starts with environmental sound in place of the menu theme.

Verified loop playback across the boundary, skip behavior, the 16-second airport capture and the rebuilt pack. All 235 existing assertions and the airport, navigation, audio and resume tests passed. Godot still reports resources in use at shutdown. The 1280×720 recording at fixed 30 FPS on RTX 3060 averaged 1.17 ms CPU and 3.95 ms GPU render time per frame.

## Puerto Solís pack intake

Indexed 14 packs with 2,591 files and verified their studio copies. The source catalogs in docs/asset-review cover the model packs, animation names and Sonniss audio credits. Licensed runtime models are grouped by location under assets/kits. The FPS pack lacks a license file and is held in the source archive.

Ten new GLBs bring the game registry to 181 files. Added palms at the terminal, furniture at Wilhelm’s house, produce at the market and a first aid kit at the clinic. Reviewed the four locations at 1280×720 on RTX 3060. The 235 existing checks and airport, navigation and checkpoint tests passed. Godot still reports resources in use at shutdown. Rebuilt and launched the preview from a clean staging copy containing only registered assets while the audio collection was being copied.

## Quaternius cast and landscape

The Chapter I airport preview uses the supplied modular men and women for Wilhelm, Héctor, the attendant and the arriving family. The neighborhood and market use the new background cast. The airport and market have trees, ferns, shrubs and grass from the nature kit. The military sequence and legacy campaign leads retain their original rigs for the authored animations. The modular models have nine civilian clips and a simple scripted mouth for the taxi speakers. They lack full facial morphs and the original seated and armed animation sets.

Verified the packaged airport launch, all 235 existing checks, navigation, airport and resume tests. Godot still reports resources at shutdown. Reviewed the arrival, walk and dialogue in Godot. The 481-frame recording at 1280×720 and fixed 30 FPS on RTX 3060 averaged 1.26 ms CPU and 4.49 ms GPU render time per frame. The review file is `build/kit-airport.mp4`.

## Wilhelm clothing and shoulder carry

Matched civilian garment weights to the body and removed covered skin faces. Reduced hair gloss and attached the smaller canvas bag and strap to the chest pose. The studio stores the original model, fitted Blender file, recipe and matched Godot captures in work/wilhelm_fit_v1.

The taxi and walking views showed clear improvement across the chest and back. Cuff edges and glasses alignment need further work. The 235 existing checks and the airport, navigation and resume tests passed. Godot still reports live resources at shutdown. Rebuilt the local pack. Review captures used 1280×720 on RTX 3060 at fixed 60 simulation steps per second. Frame timing was not measured.

## Poly Haven asset integration

The supplied 4K Blender projects are archived in art/inbox/polyhaven and the external studio's work/polyhaven_4k folder. The airport uses the green suitcase and the market pickup uses the wooden crate. The roads use Aerial Asphalt 01. Concrete Wall 004 covers walls, the guardrail and sidewalks. The game uses 2K color and 1K material maps.

Godot loaded both props with embedded textures. Reviewed the airport and market captures at 1280×720 on RTX 3060. The 115 general and campaign checks passed along with navigation and airport tests. Headless shutdown warnings remain. Rebuilt the local preview pack with 151 registered assets.

## Navigation and airport art • 2026-12-28

- M expands the live map. H hides the map and objective. Gold diamonds follow the taxi, sedan, viewpoint and repair stations. Distances are straight-line metres. Dashed highway guidance uses a simplified street layout and does not calculate obstacle avoidance. Gameplay continues while the map is open.
- Integrated an original Blender luggage cart from the external studio and CC0 Concrete Wall 004 from Poly Haven. The local catalog now tracks 149 files including 52 GLBs. The game runs independently of the external drive.
- Verified the map, driving, offscreen arrow, workshop targets and skip paths in Godot. All 235 existing assertions passed along with navigation, airport and resume scripts. Headless shutdown warnings remain. The 1280×720 airport recording averaged 1.54 ms CPU and 5.41 ms GPU render time per frame at fixed 30 FPS. No sustained frame rate claim.
- Run `tools/chapter_one.sh play` for the rebuilt preview. The local review video is `build/Chapter-I-navigation.mp4`. See `build/nav-route.png` for the expanded map on the legacy highway drive. The airport cut still ends after the taxi conversation. Character clipping, vehicle materials and the broader environment remain unfinished.

## Chapter I review checkpoint • 2026-12-28

[The War Within preview, asset inventory and outstanding work](OPENING_PLAN.md) follows the supplied Chapter I script. The playable cut ends after the airport taxi exchange. No Chapter I mission has been signed off. The legacy campaign remains separately accessible.

- Verified 145 registry paths on disk. Project validator passed with 50 dialogue entries. The separate Chapter I script compiler extracted 70 lines across five missions.
- Godot 4.8 headless checks passed (63 general, 52 campaign, 80 physics, 40 opening). Additional tests exercised title confirmation, skipping, walking, proximity dialogue, and reload at walk and taxi. Some headless runs reported resources still live at shutdown.
- Reviewed sampled frames and corrected reversed airport staging, camera intersection and trap cover occlusion. Close-up mesh clipping and placeholder scenery remain.
- Local capture at 1280×720, 30 FPS, 2,118 frames on RTX 3060 reported CPU render 1.59 ms/frame and GPU render 4.82 ms/frame. The packaged taxi resume reported 60 FPS across four one-second samples. These limited observations do not establish whole-chapter performance.
- Local build and recording are ignored build outputs at `build/chapter01.pck` and `build/Chapter-I-preview.mp4`. No publication or deployment.

## Historical v0.8 milestone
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
- **Secondary NPCs**: 5 background NPCs (`char_receptionist`, `char_shopkeeper_cafe`, `char_civilian_01`, `char_security_01`, `char_memory_01`) still use the Blender stylized rigs and can be upgraded to the 60-FPS 2-Bone Analytical IK MakeHuman CC0 pipeline in the next pass.
- **Next Milestone**: **Mission 03 — *Harbor Timetable*** + upgrading the remaining 5 secondary background NPCs to MakeHuman CC0 4-view meshes.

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

## Mission 05 hospital room

Fitted a high enamel-frame bed, linen, bedside drawers, first aid kit, gathered curtain, two-tone walls, visitor chair and louvred daylight window to the existing blocking. Reused the licensed home and clinic props with runtime geometry. No dialogue, timing or camera changes.

The full headless motion route completed 64 dialogue beats plus six beach lines in 20,330 frames (1.30 ms mean loop time). Skip reached CH01_COMPLETE. A Vulkan hospital checkpoint run played ten lines and all three ending shots in 796 frames (12.67 ms mean loop time). Reviewed the speaker reverses, seat contact from both sides and the window composition. Local review files include build/Hospital.mp4 and build/chapter-ending-window.png. Wilhelm's feet hang from the high mattress, Mateo's hair grazes the upper crop and the frosted window has no exterior view. Headless shutdown reported two leaked instances and one resource.

### Mission 05 hospital follow-up

Added a paper chart on the footboard and an enamel cup on the locker using runtime geometry. Reviewed the ten hospital lines, shutter, Graviera and window shots in Godot 4.8 Vulkan. The silent build/M05-Ward-Review.mp4 contains 861 frames at 24 fps, including the transition to completion. The temporary recording script bypassed its line counter while saving frames and exited 1. Both unmodified route tests passed with all 70 lines and CH01_COMPLETE. Headless motion averaged 2.33 ms over 20,330 loop iterations with four resources still in use at shutdown. The graphical walk and drive averaged 40.50 ms over 1,377 iterations including capture waits and logged mouse grab errors. Validation, diff check and pack export passed. Wide inspection reveals distorted seated lower legs outside the conversation crop. Mateo's hair remains tight against the top edge. No rig, camera or timing edits.

### Mission 05 hospital seating and sightlines

The first line now opens on both men. Mateo's reverse gives him headroom. A rubber-topped step supports Wilhelm's shoes, and a hospital-only pose adjustment aligns the independent foot bones with the knee positions until the sequence finishes. Replaced the luminous panel with tinted glass, a courtyard parapet and licensed coastal palms. Inspected both seats from opposite sides and floor level. A Vulkan checkpoint run completed ten lines and all ending shots in 796 iterations at 12.95 ms mean including capture waits. The verbose shutdown trace identified market_square.wav outside the ward. Review footage is in build/Hospital-Final.mp4.

### Shared seated leg correction

The modular cast's foot controls are rooted independently. The seated modifier now carries them with each knee before any ward-specific floor adjustment. A Godot pose check preserved both knee-to-foot offsets for Wilhelm, Mateo and Elena. Reviewed the clinic, hospital two-shot, Mateo's headroom and closing window. The 960×540 silent Vulkan recording build/M05-Seated-Conversation.mp4 covers ten lines and the ending in 860 frames at 24 fps. It includes concurrent ward dressing changes. Both full routes passed with 70 lines. Headless motion averaged 1.75 ms per loop and the graphical capture averaged 36.24 ms including capture waits. Mouse grab and resource shutdown warnings remain. Validation and pack export passed.

### Mission 05 hospital lighting and fixtures

Added a mechanical wall clock, fitted the door hardware and chart flush to their supports, and paired cooler daylight with warm room light. All changes use runtime geometry and materials. The conversation and ending retain their dialogue and timing.

Validation, diff check and pack export passed. Both full routes reached CH01_COMPLETE with 70 lines. Mean loop times were 2.34 ms headless (20,330 iterations) and 52.10 ms with capture waits (1,377 iterations). X11 reported six mouse grab errors. The Vulkan recording in build/M05-Hospital-Final.mp4 covers the ten lines, shutter, Graviera and window at 1280×720, 24 fps with audio. A concurrent modular_seat.gd edit was present during recording. Repeated the scene with the committed seat script in isolation and inspected build/M05-Hospital-Stills/ for seat contact, headroom and unobstructed faces. That run reached completion in 796 iterations averaging 12.76 ms. Godot reported two leaked instances and one resource on shutdown.

### Headless test shutdown

The four test runners now allow 200 ms of wall-clock time for Godot's Dummy audio mixer to release stopped streams while the scene tree continues processing. A minimal project reproduced the audio leak with a fixed-FPS scene timer. The general suite also frees the detached HUD navigation map after its off-tree instantiation check.

On Godot 4.8.stable with fresh user data and fixed 60 FPS, all four suites passed with zero exit leaks. Baseline ObjectDB/resource counts were up to 36/15 for navigation, 12/5 for chapter navigation, 2/0 plus one CanvasItem RID for the general suite, and 2/1 for physics. Project validation and the diff check passed.

## 2026-12-29 — The War Within: Humanity and Regression

- Implemented `MoralityManager` (`scripts/autoload/morality_manager.gd`) backed by `data/morality/war_within_config.json` and persistent `GameState` / `SaveManager` (`1.2.0`) serialization with safe fallback defaults for legacy saves.
- Generated 5 period-accurate 1976 physical reward/favor props in Blender 5.3 (`prop_fruit_basket_1976.glb`, `prop_produce_crate_1976.glb`, `prop_hibiscus_tea_1976.glb`, `prop_homemade_meal_1976.glb`, `prop_thank_you_letter_1976.glb`) and registered them in `ASSET_REGISTRY.json` & `LICENSES.md`.
- Implemented the first playable Puerto Solís vertical slice (`CommunityFavorInteractable` + `AmbientNPC` + `mission_01_world.gd` + `chapter_play.gd`): helping Doña Rosa unload her produce crate awards Humanity, spawns her physical wicker fruit basket on the counter, prevents save/load or repeat farming, and allows consumption through `HealthSystem.apply_nourishment()`.
- Added restrained top-center notifications, optional `[J]` Journal page with reward consumption, and `F3` developer morality diagnostics.
- Verified `72/72` morality tests (`tests/run_morality_tests.gd`), `63/63` core tests, `80/80` physics tests, `53/53` campaign tests, `56/56` opening cinematic tests, full Chapter I playthrough (`tests/run_chapter_one.gd`), `node tools/validate_project.mjs` (`116` dialogue lines), and in-engine Vulkan Forward+ visual inspection.

## 2026-12-29 — HUD and map expansion
Adapted the supplied Isla Libre map/HUD concepts to the current Puerto Solís geometry instead of replacing the campaign with the placeholder island prototype. Added a data-driven atlas catalog, region and category selection, zoom/pan/recenter, optional ordered POI routing (five-stop cap), proximity discovery in existing campaign saves, and labelled live health/stamina and location. Preserved mission goal routing, cinematic gating, minimap, journal and vehicle telemetry. The map owns a temporary world pause and restores gameplay on close. No new external assets or geographic accuracy claims.

Godot 4.8 headless: new HUD atlas checks 33/33, core 63/63, physics 80/80, campaign 53/53, morality 72/72, opening 56/56; both navigation suites reported zero failures, and Chapter I skip-through reached CH01_COMPLETE. The skip-through logged 53 measured frames at 5.91 ms mean (not a graphical FPS benchmark). Project validation passed (116 dialogue lines). Morality/opening suites returned success but logged shutdown resource warnings. A graphical launch was attempted using Xorg dummy display, which could not establish sockets in this environment; visual screenshot review and actual rendered FPS remain unverified. See HUD_MAP_PLAN.md for deferred scope.

## 2026-12-29 — Isla Libre survey and persistent atlas
Completed the deferred map systems as an optional fictional island survey without replacing or stretching Chapter I. Added a 3.072 × 2.048 km terrain envelope with deterministic 256 m streaming chunks, ground collision, physical road strips, shared weighted graph, batched vegetation, 16 landmarks and a cached relief atlas. The existing Wilhelm and 1974 sedan are playable; the title screen and Chapter I completion screen expose the survey, and `--island` launches it directly. Added persistent per-geography notebook files, 20 m town/128 m island fog tiles, right-click custom pins, ordered routes, vehicle road access estimates vs walking, and coach fast travel between discovered transport stops with time cost and parked-car preservation. Canonical story state is restored on survey exit. No external assets or real geographic accuracy claims.

Godot 4.8 headless: new island integration checks 41/41 (including actual vehicle entry/exit, travel button, streamed arrival, fog, persistent route reload, and title shortcut), HUD atlas 33/33, core 63/63, physics 80/80, campaign 53/53, morality 72/72 and opening cinematic 56/56; both navigation suites zero failures and Chapter I skip route reached CH01_COMPLETE. Node validation passed (116 dialogue lines); diff check passed. Tests used disposable user data. The native graphical server remains unavailable due to socket restrictions, so live rendering, art polish and FPS remain unverified. See HUD_MAP_PLAN.md for deliberate scope limitations.

## 2026-12-29 — Title identity and complete pause flow
The default launch is now a dedicated interactive title hub, with an original illustrated workshop plate, independent hand-cut vector wordmark, licensed Barlow Condensed typography, separate native controls and optional isolated live 3D workshop scenery that reuses the project cast and 1974 sedan. The existing prologue ends with the matching wordmark and continues into Chapter I. The title supports keyboard, mouse, touch and controller entry, Continue, New Game confirmation/content notice, record loading, independent island exploration, settings, credits and quit. Chapter I completion can return to the title.

Esc/controller Start pauses both the opening and in-game cinematics/physics, and returns from a nested atlas to the pause hub. Journal, inventory, progress, checkpoint copies, restart/load, settings, controls and confirmable exits are linked to existing systems. Settings persist master volume, display/render options and existing sensory accessibility. Save records preserve old slots: three manual records plus an exit backup copy the last stable Chapter I autosave; there is no mid-action snapshot serialization. Invalid checkpoint records cannot be selected. Cinematic cancellation during exit never applies a cinematic end-state. The survey does not write campaign checkpoints.

Headless integration: menu flow 27/27, atlas 33/33, island 41/41, morality 72/72, core 63/63, physics 80/80, campaign 53/53, both navigation suites zero failures, walk/taxi resume validated, and full Chapter I skip/replay journey reached CH01_COMPLETE. Node project validation checked 116 dialogue lines. Native graphical display remains unavailable in this workspace: no rendered screenshot or graphical FPS claim. The 109 KiB default scenery plate does not require a live 3D render; the optional diorama has not been individually tuned on target hardware. Future story-state environment variants, photo mode, complete key remapping and arbitrary mid-action saves are not included.

## 2026-12-29 — Mechanic 01: The War Within / Community Bonds
Implemented the first new complete morality-linked optional encounter at Café Solís, using the existing Chapter I world and original props. Tomás requests a delivery, a resident questions Wilhelm, and a pause-owning choice gives peaceful, coercive and walk-away branches. Physical pickup/carry (procedural two-arm pose, slower locomotion, G to return), delivery, reward handover, journal tracking and checkpoint restoration are working. Peaceful delivery grants +10 Humanity and refreshments; intimidation grants +10 Regression with lasting resident/Tomás memories and no refreshments. Local witnesses use visibility, distance and raycast occlusion; sourced reports cannot originate from uninvolved NPCs. Doña Rosa's existing favor also resynchronizes physical rewards and uses actual nearby witnesses. Added an explicitly authorization-gated future combat stat adapter without changing damage or activating combat. No new assets.

Latest headless integration: Community Bonds 40/40 (10,690 ms elapsed with fixed simulation step, not graphical FPS), existing morality 72/72, core 63/63, physics 80/80, campaign 53/53, menu 27/27, HUD atlas 33/33, island atlas 41/41, both navigation suites zero failures, full Chapter I skip/replay completion. Node validation checked 116 dialogue lines. The workspace has no graphical display or GPU device; the carry pose and UI require native graphical review. See docs/mechanics/01-community-bonds.md for state machine and limitations.

### Gameplay mechanics organization
The mechanics work now lives on one cumulative development branch, `gameplay-mechanics`. The [mechanics index](docs/mechanics/README.md) links the numbered design/QA documents and implementation tests. Mechanic 01 is retained in full; its design document was relocated into the index. Runtime scene/script paths are unchanged.

### Overnight — landing input
Player controller retains a jump for 120 ms across ordinary landings. Blocked actions, pause, mode changes and restore clear it. Node validation and 85 headless physics checks passed.

### Overnight — optional timing drill
Neighbor B practice, B/T/B response, best streak checkpoint flag. No combat authorization. Five headless drill and 85 physics checks passed. Animation and live visual review pending.

### Overnight — landing feedback
Successful hard landing damage triggers a brief accessibility-scaled camera dip and limited footstep cue. Eight overnight checks and 85 physics checks passed headless.

### Overnight — Familiar hour
Existing ambient pools supply a tagged, once-per-neighbor aside on the third consecutive greeting. Headless overnight and core suites passed.

### Overnight — long waits
Count two separate stationary visits beside the same neighbor, then acknowledge them once. Existing checkpoint flags retain the count and response. 20 overnight and 85 physics checks passed.

### Overnight — missing tide
One quiet chance per 24-second on-foot stop using AudioManager. Restores ambience after four seconds or on context switch. Fixed the first observer resetting the roll timer. 25 overnight and 85 physics checks passed.

### Living world — local routines
Extended AmbientNPC with short work routes, proximity attention, morning jogging, weather returns and bounded danger reactions. Living world checks, overnight 25 and community 40 passed headless.

### Living world — authorized blast effects
Blast response uses existing injury, vehicle, masonry, awareness and audio systems. Transient particles, optional blood and reduced motion. Six impact and 27 menu checks passed.

### Island practice
Optional U toggle in Isla Libre. Two projectile behaviors, ammo, reticle, physical masonry target and holster. Seven practice and 41 island atlas checks passed headless. Temporary equipment geometry needs art review.

### Station life
Four named residents use the existing ambient and rig systems with sitting, walking, exercise and a procedural bicycle. Fixed teardown during campaign restore. Practice, island, impacts, living-world and overnight checks passed.

### Station conversations
Inés and Luz exchange short subtitled lines with facial cues and interruptions for danger or direct interaction. 11 practice checks and 41 island checks passed.

### Practice contact
Unarmed click spends stamina and resolves a single forward contact against the practice crate. Uses existing strike gesture, movable props and audio. 13 practice and six impact checks passed.

### Living world verification
Godot 4.8 headless, 14 successful runners across the final pass with individual cleanup reruns. 439 prior checks plus 24 new checks. Chapter I skip/replay reached CH01_COMPLETE and resume verified walk and taxi. Four existing QA scripts and the impact runner were corrected for detached UI and asynchronous audio teardown. No shutdown errors in their final reruns. No native display or GPU, rendered performance and visuals pending.

### Valley memory
Adapted selected repository animation, VFX, boot and combat foley work from 7e9e8b5, retaining local cycling and delivery IK. Added a return to Wilhelm’s face, takeoff breath, landing and fall sounds, noise-scaled scream and gravity-driven fall. Godot opening checks 86/86. No real incident recreated.

### Chapter I continuity
Four choices lead to four seated responses with individual camera holds. Dialogue metadata and subtitles included, native recorded lines pending. The fisherman is now on the coastal side and excluded from the closed workshop. Adapted the joint-driven collapses and hand release from 7e9e8b5. All four headless routes completed with 71 dialogue beats each.

### Airport handoff
3.6 second distance-sampled walk and taxi glance. Restored practice strike extension. Airport audio, walk, menu 27/27 and practice passed headless.

### Drive island lighting and forecasts from the shared clock with 24x time advance
Godot headless daily simulation and project validation passed. Native visual check pending.

### Add wet station scenery, wind and weather-responsive strays and crows
Godot headless daily simulation and project validation passed. Native visual check pending.

### Link hunger, exposure and gradual recovery to standing and seated servings
Godot headless daily simulation and project validation passed. Native visual check pending.

### Schedule station meals, sweeping, rain shelter, shopping and evening routines
Godot headless daily simulation and project validation passed. Native visual check pending.

### Add opt-in station disputes and stamina-based close combat with stagger and recovery
Godot headless daily simulation and project validation passed. Native visual check pending.

### Weight street events by light and crowds and resolve demands, pickpockets and stall chases
Godot headless daily simulation and project validation passed. Native visual check pending.

### Verify real time and encounter inputs through a full bystander dispute
Godot headless daily simulation and project validation passed. Native visual check pending.

### Prevent stacked stamina recovery and clear guard and dodge on interruption
Godot headless daily simulation and project validation passed. Native visual check pending.

### Animate sagging wires, leaves and wind postures and respect reduced motion during fever
Godot headless daily simulation and project validation passed. Native visual check pending.

### Nature review checkpoint
All twelve runners listed in OVERNIGHT_LOG.md passed with isolated profiles, including the island daily input sequence. No rendered performance measurements available. No remote changes.

### Connect island weapons to wrist poses, civilian hits, injury and flight
Godot 4.8 headless impact, practice and daily tests passed. Includes civilian blast check. Injuries are temporary, essential characters protected. Hand and particle visuals need graphical QA.

### Animate interactive sedan entry and exit, pace sprint drain and alternate isolated footfalls
Island atlas 44/44 including lock and release, physics 85/85, overnight 25/25 and navigation passed. Story transitions retain scripted entry. Door panel itself is static.

### Separate speaker turns and expressions, write resident dialogue and move controls clear of the map
Daily speaker order, menu 27/27 and community 40/40 passed. Reuses existing cast and facial rig.

### Build roadside settlements, move cycling off the carriageway and animate coastal water
Atlas 44/44, practice and daily suites passed. Reused project cafe, garage, market, clinic and palm assets. Terrain and waves require graphical review.

### Activate destination residents, coastal swimming and local weather ambience
48/48 island tests including coast and destination checks, practice and blast suites passed. Distant residents reuse cast models.

### Synchronize grenade windup with release and account for civilian aim depth
Practice and impact suites passed, including held and released projectile states.

### Import selected CC0 village, farm, animal, food and restaurant assets
Godot 4.8 import, scene instantiation and mesh extent audit completed for 60 models. Node registry validation passed.

### Populate Highland Farm and neighborhoods and connect furnished rooms, kitchens and harbor secret
Godot headless village 39/39, atlas 48/48, daily, practice, physics, living world and menu checks passed. Bedroom, bath and kitchen prompts tested. Removed an unparented barn label following the first teardown check.

### Link steam to pot temperature and drain rate to water depth
Village 41/41 and daily passed with no engine errors. Distant livestock animations now pause and nearby moving cars startle wildlife.

### Simulate household water demand and kitchen hazards, hinge appliance fronts and add Windows launcher
Village 49/49 across thermal, drain, pressure, fire, hinge, exit and interaction checks. Launcher is untested on Windows. See ANTIGRAVITY.md.
