# PROGRESS.md — Requiem to Die For Production Log

## 2026-12-31 — Living City integration repair (local review branch)

- Started from the full authorized main checkout at `66b92ede7eaf537ed88165ae9deb527ae23948b9`; verified and applied the supplied four-file correction. No asset, license, credits, or graphics-setting changes.
- Hardened connected-world checkpoint routing and location labels, stable paid-ride receipts and on-foot recovery, manual/exit saves, legacy compatibility, camera restoration and region transitions. Restored the post-story sedan interaction and removed the unlocked causeway gate's physical collision.
- Kept Palmas visible independently of interaction/simulation state; improved booking cancellation, payment rollback, passenger cleanup, taxi seated clearance and motorcycle camera framing. Batched 282 static rail pieces into 25 material/chunk groups and animated existing wheel hubs.
- Kept impact audio enabled; use pre-solver impact speed and explicit pause/voice teardown; added a real-time mixer drain to the test harness.
- Supplied full QA runner: 17/17 jobs passed on integration candidate (five existing shutdown-warning suites); focused final regression: Palmas 58/58, rail/transit suite passed, both-way driven causeway crossing and restore passed. Fresh-process save probes exercised all six station markers, interrupted trip, manual, commute, legacy; audio impact soak recorded eight audible-trigger checks per timing mode with stable resource counts.
- Rendered 1280×720 Compatibility software-OpenGL evidence is not a Forward+ hardware performance certification. Actual RTX-class 30 FPS/60 Hz physics, full visual polish and broader city/vehicle/crew feature work remain review gates. No push, PR or merge performed.

## 2026-12-30 — Puerto Solís Full Parity, AAA Two-Column Pause Hub & CC0 Audio

Brought full Isla Libre atmospheric and mechanical parity into **1976 Puerto Solís**, redesigned the Pause Menu into an AAA two-column FPS/open-world hub, cleared all HUD clutter, and integrated legally verified **CC0 1.0 Public Domain** soothing pause music and 1976 car radio stations.

### Zero-Clutter HUD & AAA Two-Column Pause Hub
- **`scripts/ui/pause_menu.gd`**: Rebuilt as a dark-slate & antique-copper two-column hub (left navigation rail + right editorial canvas) housing **Resume**, **Overview**, **World & Weather** (6 presets, Time-of-Day slider, Dawn/Midday/Sunset/Night jumps, 24× Fast-Forward toggle), **Field Kit & Supplies** (post-Chapter-I Free Roam & Isla Libre only), **Activities** (opt-in Practice Range, opt-in Street Events, Atlas, Journal, Progress), **1976 Radio** (4 CC0 stations + Off), **Save / Load**, **Settings**, **Controls**, and **Leave Session**.
- **`scripts/world/island_practice.gd` & `scripts/main/island_exploration.gd`**: Removed all idle floating HUD keybind/survival clutter (`U Weapons`, `I Street events`, `5 Eat 6 Tea 7 Medicine`, bottom-left `Food % / Water %`, `N Wait · Y Weather`).
- **`scripts/autoload/audio_manager.gd` & `scripts/vehicle/classic_vehicle.gd`**: Added Far Cry 5–inspired soothing acoustic pause music (`assets/audio/music/pause_sanctuary_cc0.mp3`) that fades in smoothly while paused and ducks game audio, plus 4 CC0 1976 radio stations (`radio_bossa_1976_cc0.mp3`, `radio_folk_1976_cc0.mp3`, `radio_lounge_1976_cc0.mp3`, `puerto_solis_radio_1976.wav`) synced between vehicle `[R]` and Pause Menu -> 1976 Radio. Logged all 4 new tracks in `ASSET_REGISTRY.json` (**443** total assets) and `LICENSES.md`.

### Puerto Solís Parity Systems
- **`scripts/world/solis_atmosphere.gd`**: Continuous dynamic sky, sun angle, automatic nighttime streetlamps & moths, 850-drop rain cloud following player/car, dynamic puddles, wind-blown leaves, wet-asphalt reflections, underwater camera fog, and ambient audio — always yielding to `CinematicDirector` and `MENU`.
- **`scripts/world/solis_daily_life.gd`**: Post-Chapter-I-only survival needs & provisions (never active during Chapter I story missions/cinematics), managed through Pause Menu -> Field Kit & Supplies with Café Solís auto-resupply.
- **`scripts/world/solis_neighborhood_doors.gd`**: Walkable `home_interior.gd` doors (fridge, stove/soup, AC, plumbing, shower, toilet, 4-stage kitchen fire + `F` extinguisher, 2h rest) on 3 adjacent Puerto Solís residences, leaving Wilhelm's canonical bungalow, Dr. Ruiz's clinic, and Warsaw Motor Works untouched.
- **`scripts/world/solis_ocean.gdshader`, `scripts/world/puerto_solis.gd`, `scripts/missions/mission_01_world.gd`**: Upgraded Puerto Solís western ocean to an animated subdivided swell + shore-foam shader (zero Vulkan Forward+ NaN bloom), added a coastal `ClimbTrainingTower` (ladder, rope, zipline) at `(-30, 0, 118)`, and added 2 pettable neighborhood dogs (`ShibaInu`, `Husky`) + 4 coastal crows.

### Verification & Release
- `node tools/validate_project.mjs`: **120 dialogue lines checked — ALL VALIDATION CHECKS PASSED (0 errors, 0 warnings)**.
- `tests/run_puerto_solis_parity.gd`: **9/9 parity checks PASSED** (plus `run_menu_flow.gd`, `run_daily.gd`, `run_weather_clock.gd`, `run_village.gd`, `run_zipline.gd`, `run_water_traversal.gd`, `run_chapter_resume.gd`, `run_tests.gd`, `run_physics_tests.gd`, `run_campaign_tests.gd`, `run_morality_tests.gd` all green).
- **Visual inspection (Vulkan 1.4.357 Forward+, RTX 5050 Laptop GPU, 1280×720)**: Verified all 8 frames (`01_hud_clean_day` through `08_solis_dog`): uncluttered HUD, AAA Pause Hub (`Overview`, `World & Weather`, `Field Kit`, `1976 Radio`), Puerto Solís Heavy Rain + Night streetlamps & leaves, coastal zipline & animated ocean, and pettable ShibaInu dog.
- Re-exported standalone `build/windows/Requiem.exe` + `Requiem.pck`, verified Island + Story headless smoke tests, packaged `build/Requiem-to-Die-For-Windows-x64.zip`, and updated GitHub Release `v0.9-windows-pc`.

## 2026-12-30 — Merged `origin/models` (`05a4203`) into `main`

Fast-forwarded local `models` to `origin/models` (`05a4203`) and merged into `main` (`dfeb116`), preserving all local physics/collision bitmask fixes, missing-voice cleanup, 12-GLB village deduplication, weather/clock repairs, and standalone Windows build configuration.
- Resolved `PROGRESS.md` conflict keeping both histories intact; updated `ASSET_REGISTRY.json` `total_assets` to `437` (8 new coachwork/cabin `.glb` assets, 0 duplicates).
- New from `origin/models`: animated hinged front doors & boarding across 7 playable cars (`assets/vehicles/coachwork/*.glb`), `assets/vehicles/solis_cabin.glb`, Chapter I coastal highway link to streamed Isla Libre (`chapter_coast.gd`, `island_settlement.gd`), café/market frontage (`market_frontage.gd`), district visibility culling & Solís forecourt/pump (`solis_forecourt.gd`, `solis_pump.gd`), Studio foot/hand alignment & grip fixes, and `tests/run_coast_link.gd` + `tests/run_coast_resume.gd`.

## 2026-12-30 — Standalone Windows x64 Build & Weather/Clock Repair

Audited repository history (`main` at `14f7c57`; commit `9d845fe` is **not present** locally or on `origin`, so weather/clock fixes were diagnosed and implemented directly). Confirmed official Godot `4.8.stable` standard Windows x64 binary and matching `4.8.stable` Windows x86_64 release export templates were already installed.

### Weather & Clock Repairs
- **`scripts/autoload/time_weather_manager.gd`**: Added `fast_clock_active` and allowed holding `N` (`24x` in-game time) while both `ON_FOOT` and `IN_VEHICLE` (and cleared immediately when paused/menu/cinematic). `Engine.time_scale` remains `1.0` so physics and character animations are never sped up.
- **`scripts/main/island_exploration.gd`**: Enabled `Y` weather cycling across all 6 presets (`Clear`, `Overcast`, `Light Rain`, `Coastal Fog`, `Heavy Rain`, `Windy`) on foot, while driving, and indoors (with HUD toast feedback and `forecast` reset). Added cabin-muffled rain ambience (`monsoon_rain.wav` at `-20.0` dB) while driving in rain/storm.
- **`tests/run_weather_clock.gd`**: Added new 26-check regression test suite covering `Y` cycling (on foot, driving, indoors), `24x` clock math and `Engine.time_scale == 1.0`, dynamic forecast transitions, dawn/dusk/night street lighting, puddles/wetness, `SurfaceRegistry` wet-road grip (`0.72`), rain particles, automatic windshield wipers, and cabin rain ambience.

### Verification (All 16 Suites + Node Validation + Visual Capture)
- `node tools/validate_project.mjs`: **120 dialogue lines checked — 0 errors, 0 warnings**
- `tests/run_tests.gd`: **63/63 passed**
- `tests/run_physics_tests.gd`: **85/85 passed**
- `tests/run_campaign_tests.gd`: **53/53 passed**
- `cinematics/opening/tests/test_opening_cinematic.gd`: **86/86 passed**
- `tests/run_village.gd`: **49/49, 0 failures**
- `tests/run_combat_and_vehicles_tests.gd`: **9,191/9,191 passed**
- `tests/run_morality_tests.gd`: **72/72 passed**
- `tests/run_hud_atlas.gd`: **37/37 passed**
- `tests/run_island_atlas.gd`: **48/48 passed**
- `tests/run_menu_flow.gd`: **28/28 passed**
- `tests/run_daily.gd`: **0 failures**
- `tests/run_living_world.gd`: **0 failures**
- `tests/run_community_bonds.gd`: **40/40 passed**
- `tests/run_flores.gd`: **20/20 room routes, 0 failures**
- `tests/run_wilhelm_rig.gd`: **`wilhelm` (9 clips) & `wilhelm_field` (21 clips) passed**
- `tests/run_weather_clock.gd`: **26/26 passed**
- **Graphical screenshot review (Vulkan 1.4.357 Forward+, RTX 5050 Laptop GPU, 1280×720)**: Inspected all 9 rendered captures (`01_title_screen` through `09_driving_storm_wipers`). Verified no black screens, no missing textures, visible Wilhelm and Mateo's car, all 6 weather presets (clear, overcast, light rain with puddles/umbrellas, coastal fog, heavy rain/storm, windy with drifting leaves), nighttime street lamps & lit windows at `11:12 PM`, and first-person cockpit view in Heavy Rain.

### Standalone Windows Build & ZIP Packaging
- Updated `export_presets.cfg` `[preset.1]` `"Windows Desktop"` target to `build/windows/Requiem.exe` (official Godot `4.8.stable` release template, `x86_64`, `embed_pck=false`, `s3tc_bptc=true`).
- Output in `build/windows/`: `Requiem.exe` (`99.63 MB`), `Requiem.pck` (`205.63 MB`), `Play-Island.bat`, `Play-Story.bat`, `Play-Compatibility.bat`, `Run-Diagnostics.bat`, `README.txt`, `LICENSES.md`.
- Verified independently outside the repo in a spaced path (`%TEMP%\Requiem Standalone Build Test\windows\`): Story mode `STORY_EXIT=0`, Island mode `ISLAND_EXIT=0`, zero script or resource-loading errors.
- Packaged `build/Requiem-to-Die-For-Windows-x64.zip` (`224.17 MB`), extracted to `%TEMP%\Requiem Zip Extract Test\`, and verified Island mode `ZIP_ISLAND_EXIT=0` with zero script or resource-loading errors.

### Known Remaining Limitations
- Minor visual polish: NPC rain umbrellas currently lack a visible handle shaft from the default third-person camera angle, and Mateo's car windshield wipers sit low along the dashboard line in first-person cockpit view.
- Benign abrupt-exit diagnostic: headless `--quit-after` runs can log `2 ObjectDB instances were leaked at exit` / `1 resources still in use at exit` when quitting mid-scene.

## 2026-12-30 — Phase 7 storefront pilot

Reoriented Café Solís and Doña Rosa's pavilion toward the sidewalk. The
selected café now has a walkable threshold and an open counter. The second
instance and registered source meshes remain intact. Updated the first pass
after review with framed windows, louvers, painted panels, Spanish signs and
batched produce displays. Use `-- --legacy-storefronts` for placement rollback.

The Studio mission probe confirmed both clearances, one parts interaction,
repair reload and completion. All 53 campaign checks passed. Fixed boarding
and disembarking on the campaign rig without a field pose. The animated
boarding path remains available for modular rigs. Forward+ 1280×720 captures
matched the second café and restored all four baseline views on rollback.
Headless connected travel reached 20 southbound and 10 northbound arrival
chunks, with save restoration in both directions. Concurrent capture makes
the 16.434 and 4.207 ms p95 simulation intervals unsuitable for FPS claims.
See Game Studio phase7 for evidence. Revised art awaits owner review.

## 2026-12-30 — Phase 2 structured QA

Game Studio jobs 11 and 12 validated the new schema 1 test output. Headless
rig checks covered 62 bones at four sample points across 9 civilian and 21
field clips in 1.46 s. All four clinic branches passed five replay checks
each, one contract and 45 cash in 28.20 s total. These are job times, not
rendered performance. Evidence in the sibling Studio checkout records the
base game revision and exact test runner hashes. No shipping dependency added.

## 2026-12-30 — PC checkpoint and population

The connected scene now restores exploration coordinates before showing its
menu, loads the aircraft set on demand and queues nearby villagers and animals.
A single PC check reached 715 peak streaming draws and a 2166 ms reload
interval. The subsequent town distance change measured 840 draws in the
isolated checkpoint test. A bridge batching experiment measured 886 and was
discarded. The 800 draw target and reload latency remain open. The arrival
skip and replay test passed at normal speed. Accelerated shutdown produced
an audio cleanup warning. No new assets.

## 2026-12-30 — Chapter I coastal highway

The Chapter I highway now crosses a 553 m causeway from the viewpoint at Z 235
to the northern junction at Z 788. The existing chapter scene keeps its player,
sedan, mission and town coordinates. Isla Libre uses a 1408 m Z offset and a
1 m lower sea level. Its terrain, roads, landmarks, village, residents and
interiors share code with the standalone island. The latter retains its
station activities and separate coach travel. Select Isla Libre from the
Chapter I map's region list to plan a drive. After completion use E to explore,
enter the sedan and head south. Save on foot outdoors after exiting.

The studio harness drove both ways using isolated completed-chapter saves,
restored both checkpoints and tested the atlas coach buttons at the oil stage.
A rendered southbound rehearsal at 960 × 540 confirmed the bridge and junction.
The final headless fixed-step crossing had 20 chunks southbound and 10 northbound
at arrival. Wall-time p95 was 4.74 and 4.60 ms per simulation step respectively,
with maxima 62.06 and 46.27 ms. These are not rendered frame rates. Settlement
creation is staggered on approach. Distant buildings stay resident after entry.

Core 63/63, campaign 53/53, physics 85/85, HUD atlas 37/37, island atlas 48/48
and village 49/49 passed during implementation. Chapter I completed with skips
and five replay checks after correcting the clinic test to wait for the reply.
Project validation passed. WebGL2 release export succeeded in a temporary copy.
Browser gameplay on this revision and full island activity parity remain open.

## 2026-12-30 — Unified WebGL2 Release (Combat/Arsenal/Fleet + Neighborhoods/Highland Farm/Kitchen & Sushi)

Unified `unified-2026-12-29` (`64d288c` — Puerto Solís + Calle Flores + Isla Libre two-scale Atlas & Coach Transit, Community Bonds, grounded melee combat, 15 period weapons, tropical gazebo, Quaternius CC0 vehicle fleet) with `Requiem-Antigravity` (`a15e92de` — Neighborhoods, 114 walkable interiors, Highland Farm, livestock/dogs/wildlife, refrigerator/oven/AC/cooking/plumbing/4-stage kitchen fire & extinguisher, hidden West Harbor Sushi Restaurant).
- Resolved all 5 merge conflicts (`ASSET_REGISTRY.json`, `character_rig.gd`, `player_controller.gd`, `island_exploration.gd`, `ambient_npc.gd`) preserving both sides cleanly.
- Deduplicated `ASSET_REGISTRY.json` (removed 10 duplicate entries) and registered `SportsCar2.glb` (**441 unique assets**, 0 validation warnings).
- Exported local WebGL2 release build (`build/web/index.html`, exit `0`, `index.pck` 213.9 MB, `index.wasm` 32.0 MB).

### Verification (Godot 4.8.stable Headless — All 15 Suites + Node Validation Passed)
- `node tools/validate_project.mjs`: **120 dialogue lines checked — 0 errors, 0 warnings**
- `tests/run_tests.gd`: **63/63 passed**
- `tests/run_physics_tests.gd`: **85/85 passed**
- `tests/run_campaign_tests.gd`: **53/53 passed**
- `cinematics/opening/tests/test_opening_cinematic.gd`: **86/86 passed**
- `tests/run_village.gd`: **49/49, 0 failures**
- `tests/run_combat_and_vehicles_tests.gd`: **9,191/9,191 passed**
- `tests/run_morality_tests.gd`: **72/72 passed**
- `tests/run_hud_atlas.gd`: **37/37 passed**
- `tests/run_island_atlas.gd`: **48/48 passed**
- `tests/run_menu_flow.gd`: **28/28 passed**
- `tests/run_daily.gd`: **0 failures**
- `tests/run_living_world.gd`: **0 failures**
- `tests/run_community_bonds.gd`: **40/40 passed**
- `tests/run_flores.gd`: **20/20 room routes, 0 failures**
- `tests/run_wilhelm_rig.gd`: **`wilhelm` (9 clips) & `wilhelm_field` (21 clips) passed**

## Clinic reception placement and indoor check-in objective

Rotated the clinic reception desk to face the entrance aisle with clear standing room behind it (`scripts/world/story_rooms.gd`), repositioned Carmen to `(66.09, 0.1, 2.76)` facing `-90°` with a collision capsule and gaze tracking toward Wilhelm (`scripts/missions/mission_01_world.gd`), and aligned the clinic-hours interaction target (`scripts/world/interior_activities.gd`). Updated `scripts/main/chapter_play.gd` so the objective switches from entering the clinic to **Check in with Carmen · [E]** once Wilhelm is inside, and switched foot contact normal smoothing in `scripts/character/field_pose.gd` from `slerp` to normalized `lerp`. Added reception clearance, indoor objective, and check-in assertions to `tests/run_story_interiors.gd`.

### Verification
- `tests/run_story_interiors.gd`: 167 checks, 0 failures.
- Visual check: `/tmp/carmen.png` confirmed Carmen stands clearly behind the desk with the updated objective and minimap marker.
- `node tools/validate_project.mjs`: passed (116 dialogue lines checked).
- `tools/chapter_one.sh build`: rebuilt `build/chapter01.pck`.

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

Integrated the portrait head on both modular Wilhelm variants with 14 expression and speech targets. Checked the airport taxi shots, idle, walk, run, and field helmet fit in Godot 4.8. The rig test sampled all 9 civilian and 21 field clips and checked live expression and speech weights. Project validation passed. The accelerated headless Chapter I test completed 70 dialogue beats over 121 frames (18.15 ms mean, 237.09 ms maximum, including scene transitions). These timings measure the test harness. Gaze is painted and speech uses the existing text timing approximation.

## Wilhelm airport lighting and wardrobe pass

Adjusted both variants' skin and swept hair and added a procedural knit, ribbing and athletic chevron to the civilian hoodie. Inspected the rendered airport dialogue, field helmet and civilian walking pose. Both rig tests passed. The five-mission headless run completed 70 beats in 121 test frames (27.76 ms mean, 255.61 ms maximum including transitions).

## Wilhelm facial refinement

Both variants now share curved eye surfaces, sculpted ears, shared cheek vertices outside the mouth and revised facial proportions. Checked the taxi shot and neutral, blink and speech poses in Godot. The two rig tests passed. The accelerated headless chapter run completed 70 beats over 121 frames (16.52 ms mean and 24.65 ms peak). Godot reported one resource still in use at exit. Eye color and gaze remain texture-based.

## Wilhelm dialogue gaze

Added a per-actor cornea shader to both portrait rigs. Gaze follows targets in head space and resets when a target disappears. Verified left, right and blink captures in Godot and ran both rig checks and project validation. The accelerated chapter test reached all 70 dialogue beats (121 frames, 16.66 ms mean, 51.40 ms maximum). One resource remained at shutdown. A fine light seam is visible on the closed lid at close range.

## Wilhelm facial shading

Added close-range skin variation, lid coverage during blinks, directional hair shading and a separate UV layout for shaded teeth and tongue inside the existing lip opening. Checked rendered gaze, speech and full closure. Both rig tests and all 70 dialogue beats passed. Accelerated headless run averaged 16.52 ms over 121 frames with a 23.08 ms peak.

## Fitted field helmet

Replaced the oversized prop on Wilhelm with a head-weighted shell, rolled edge, camouflage cloth and retaining band. Checked the field rig in Godot from three angles and sampled walk and run. Both rig tests passed. Accelerated Chapter I completed 70 beats (121 frames, mean 16.52 ms, peak 26.96 ms).

## Wilhelm clothing detail

Added separate front and rear cloth panels for both outfits, hoodie pouch and shorts stitching, field jacket flaps, placket, back yoke, and trouser hems. Captured idle, reverse, walk and run poses and the airport taxi sequence. Both rigs passed and the five-mission run completed 70 dialogue beats over 121 accelerated frames (16.52 ms mean, 24.83 ms peak). Godot reported one resource at shutdown.

## Wilhelm proportions

Reshaped civilian and field bind meshes and matched the helmet and finger pivots. Wilhelm uses the neutral stance for idle. Inspected front, profile, walk and run in Godot. Both rig checks passed. The accelerated chapter run reached all 70 dialogue beats over 121 frames at 16.52 ms mean and 25.96 ms peak.

## Wilhelm gameplay face and jump

Removed the baked rim light from the jaw and softened ear shading in the portrait shader. Both outfits now jump from neutral with controlled joint rotations, shin-following shoes and blended landing compression. Inspected both profiles and jump and landing poses in Godot 4.8. Both rig checks passed including shoe alignment through four pose samples. Headless Chapter I completed 70 lines over 121 accelerated frames (16.70 ms mean, 46.94 ms peak). This run wrote the default chapter preview save.

## Chapter I ensemble

Built 15 civilian roles, a separate memory figure and seven squad variants for the modular Chapter I scenes. Used the character bible, four turnaround sheets and two original generated portrait atlases. The cast shares facial topology and 62-bone rig conventions with individual proportions, clothing, hair and accessories. The legacy campaign retains its original story rigs.

Godot 4.8 verified 23 unique portraits with 14 facial targets, blink, speech and finite idle, walk and run poses. Both Wilhelm variants passed. Inspected the Godot face and body sheets, airport, therapy, reunion, visitor and customer shots. Rechecked the visitor after fixing crown clipping. The graphical accelerated run including visitor captures completed 70 lines and five missions over 121 frames (25.18 ms mean, 230.21 ms peak). The headless full-opening path completed 70 lines (121 accelerated chapter frames, 16.51 ms mean, 33.82 ms peak). Headless shutdown retained a metal_drop.wav playback and stream. The final graphical run exited cleanly. All chapter runs used disposable save directories.

## Cast art direction revision

Replaced both realistic portrait atlases with stylized paintings referenced directly to Wilhelm’s in-game render and source portrait. Reanchored eyes and lip seams, matched cheek color to the skin material, and shared the swept-hair shader. Adjusted Elena’s frames and the customer’s hairline and moustache. Compared Wilhelm and all 23 cast members with the same camera and lighting. The 23 cast rigs, both Wilhelm variants and all five missions passed. The headless accelerated chapter covered 70 lines in 121 frames (16.52 ms mean, 30.24 ms peak) using disposable saves.

Graphical chapter capture completed 70 lines (57.30 ms mean, 228.68 ms peak including captures). The first accelerated clinic and customer frames were dark. Subsequent shots were lit.

## Clinic response handoff

Reproduced the invisible choice menu on a copy of the saved clinic checkpoint. At 1280×720 the panel started at (−160, −240). Explicit bottom-center offsets now place all four responses on screen. Added initial keyboard/controller focus and restored the therapy camera field of view and lighting on resume. The chapter test verifies the button bounds and clicks a response through the viewport. It completed all 70 lines in 121 accelerated frames (29.22 ms mean, 173.69 ms peak) alongside a graphical checkpoint test. The click advanced to the clinic exit.

## Chapter I ElevenLabs cast and direction

Run `python3 tools/generate_elevenlabs_voices.py chapter` to preview the six assigned roles. With ELEVENLABS_API_KEY configured, append `--generate` to synthesize into `.tools_cache/elevenlabs-expressive`. Use `--resume` only for the same cast and settings. The Graviera customer is the presumed assistant. The separate antagonist remains unassigned.

Dry run verified 67 story lines and six market lines including Wilhelm’s replies. Mock synthesis passed OGG conversion and resume checks. No live synthesis, listening review or replacement of game audio occurred. Market exchanges still use text. Godot 4.8 launched headless and reported six leaked instances and three resources in use on forced exit. No runtime performance measurement for these offline tooling changes.

## Opening trap and flight home

Cut a 2.4 m shaft into the valley, hinged the earthen cover and reframed the fall. Footsteps now follow distance traveled and pause during the hurdle. After the title, Wilhelm wakes in a window seat, a twin jet lands and he walks through arrivals to the existing taxi objective. The cabin, airliner and runway are runtime geometry. Reused project audio and the existing cast.

Inspected Vulkan frames at 800×450 on RTX 3060. Godot 4.8 passed 61 opening checks and the arrival skip, replay and handoff test with disposable saves. The accelerated headless chapter replay completed five missions and 70 lines in 124 frames (16.69 ms mean, 35.54 ms peak). This measures the test run, not graphical gameplay. Audio timing was checked programmatically without a listening pass.

## Aero Solís landing model

Replaced the primitive exterior with the original game-studio jet (8173a19). Retained the separate cabin and landing trajectory. Gear and flaps remain deployed throughout the shot. Verified the exterior in Godot Vulkan at 960×540 and checked the imported scene path in the arrival test. Project validation and arrival skip/replay passed. The accelerated headless chapter finished 70 lines in 124 frames (16.66 ms mean, 33.78 ms peak) and reported one resource still in use at shutdown. The focused test and graphical run exited cleanly.

## Arrival over Puerto Solís

Extended the airport sequence to 35.2 scripted seconds. Added two tracking shots over a separate coastal district, hangars, apron traffic scenery, a tower, terminal signage, two original aircraft sound cues and timed credit text in airport_preview.json. Personal billing is undecided. Checked all six shots at normal speed on RTX 3060, Vulkan 960×540. The run reached walking control in 35.60 seconds across 2,085 frames (58.6 fps including captures). Reviewed the new sounds separately. Project validation, arrival skip/replay, airport audio and the accelerated five-mission chapter passed. The standalone audio test reported resources still in use on exit. The normal-speed run and focused replay test closed cleanly.

## Chapter I recorded dialogue and lip sync

Installed 67 ElevenLabs story takes and three optional Doña Rosa exchanges with Wilhelm’s replies. The separate visitor retains three Piper lines. Rhubarb 1.14.0 baked 1,034 timed mouth cues. Godot samples them from the active voice playback position with mixer and output latency compensation. Rebuild from installed OGGs with `python3 tools/build_chapter_lipsync.py /path/to/rhubarb`.

Project validation, 63 core checks, airport audio, Chapter I replay and 70 story beats passed. The voice test validated all tracks and rigs, jaw opening and rest, skip, market handoff and interruption. Inspected a 960×540 RTX 3060 taxi capture with dummy audio, 49 frames over 1.1 seconds including capture. Verified all 73 hashes and exported resources in the rebuilt chapter01.pck. Forced early pack exit still reports six instances and three resources in use. A listening review of every line remains outstanding.

## Valley opening direction and contact pass

Replaced the wave with an over-shoulder exchange between background riflemen. Added a dedicated crash shot, original burst and impact recordings, animated flame and smoke, and deterministic debris trajectories with a ground bounce. Reworked the squad routes, distance-driven sprint, stance locks, airborne leg tuck and landing. The log uses bark textures and a mesh collider. Choreographed contacts use the imported trunk bounds and sampled foot positions. Debris uses a ground plane and does not simulate collisions against every prop.

Godot 4.8 passed 69 opening checks, 80 physics checks and project validation. The accelerated chapter completed 70 lines with one resource still in use at shutdown. A normal-speed Vulkan capture at 960×540 reached the title in 52.39 seconds (3,055 frames, 58.3 fps including captures). Rechecked 12 frames and reran the opening suite after final squad timing and canopy adjustments. Auditioned both effects separately. The graphical capture used the dummy audio driver.

## Valley pond and recovery rig

Replaced the five berms with the game-studio pond (1115fd8), wet banks and animated water. Checked the foot, knee and wrist hierarchy of 32 modular GLBs. Fixed untracked root-level shoes during the imported rise, derived leg reach from bind offsets and revised the two-hand rifle transfer. Retimed the hurdle and recovery strides. Captured the Vulkan opening at 960×540 in 53.0 seconds to title (3,028 frames, 57.1 fps including capture). Fixed the camera losing Wilhelm after pickup and inspected six additional angles. Passed 82 opening checks, 80 physics checks, 23 cast rigs, both Wilhelm variants, project validation and the accelerated five-mission replay.

## Calle Flores residential extension

Added a 91 m side street east of Coastal Highway, sidewalk and four numbered homes on existing terrain. Shared geometry drives floor plans, room labels, routes and collision. The homes share a layout with open entries, separate bedrooms, bathrooms and kitchens, plus open living and dining areas. Reused project models and runtime geometry. No external ZIP assets imported.

Godot 4.8 passed run_flores (20 route and physics ray checks), run_navigation, run_chapter_navigation and run_chapter_one (70 dialogue beats, 16.65 ms mean headless frame). Inspected three isolated district renders at 960 × 540 on RTX 3060. District construction took 470 ms in that standalone graphical test. Rebuilt local Chapter I pack. Route checks do not test full character or camera clearance.

## Chapter I story interiors

Expanded Wilhelm’s home, Mateo’s rooms and Dr. Ruiz’s office with shared navigation and collision geometry, interactive hinges and louvers, optional activities, short NPC routines, checkpoint state and post-chapter exploration. Used existing registered assets and runtime geometry. Added isolated movement, obstruction, camera, activity and save tests. Reviewed rendered seats, beds, therapy and overnight views. Fixed raised thresholds, the guest door intersecting the bed, louver reach, replay visibility and anchor saves.

Godot 4.8 passed 128 interior checks headlessly and graphically, 80 physics checks, navigation, chapter navigation, Flores, legacy and updated save restoration, chapter walking and replay with 70 dialogue beats, and a skip pass. RTX 3060 at 960×540 with fixed simulation timing took 596 ms for 60 physics frames in the exploration sample. This is throughput, not a sustained FPS benchmark. Some test exits reported resources in use. Added audio teardown to the interior test and verified a clean headless rerun. Rebuilt and launched the local pack. Browser performance remains unmeasured.

## Wilhelm’s bungalow studio benchmark

Integrated the Blender 5.3 assembly from game-studio 2a0cadd with the existing solid furniture footprints, matched the wash interaction to the new basin and kept story props separate. Added cream and teal plaster with stucco normal detail, pendant lighting and a central shadow caster. Matched Godot 4.8 Forward+ views at 960×540 on RTX 3060 are stored in game-studio under projects/requiem/work/wilhelm_home/review. Observed frame draw calls rose from 1136 to 1256 in the kitchen, 410 to 449 in the bath, 1763 to 1841 in the living room and 661 to 766 in the bedroom. Profile before scaling this pass across town.

Inspected the photograph and radio framing. Chapter I walk/replay passed all five missions, with one resource still in use at shutdown. Project validation, 128 interior checks, 80 physics checks and Chapter I navigation passed. Rebuilt and launched the local pack. Browser rendering is unverified.

## Studio furniture, inspection shots and seating

Studio checkpoint b4b9a7f contains twelve before/after captures, Blender sources, eleven new GLBs and ratings for all 328 registry entries. Reviewed 130 model renders and 40 images or maps at thumbnail scale. The ratings script uses asset names and categories for visual triage. Sound, buffers and animation received technical checks only. Six stale character file sizes were reconciled with the local files and hashes. Preserved legacy models.

Replaced the blank radio, mismatched photo frame, phone, sofa, consultation and dining chairs, bench, coffee table, café set, market crate and parked delivery truck. Reframed desk close-ups. Fixed the reversed sofa anchor, increased clearance from 0.525 m to 1.41 m for the 0.70 m capsule, synchronized the route obstacle, blended sitting and standing, corrected ankle height and resting hands, and moved Dr. Ruiz’s standing marks clear of the chair. The shared furniture changes include Mateo’s home and Calle Flores.

Godot 4.8 passed 139 interior checks including both exit directions, 80 physics checks, 20 Flores routes, Chapter I navigation and all five missions with walking, replay and 70 dialogue beats. Project validation passed. Rebuilt and launched the local pack. The matched living-room shot rose from 1841 to 1936 draw calls at 960×540 on RTX 3060. The temporary graphical chair inspection script reported one resource still in use on exit. Browser performance and continuous animation quality across every seat remain unverified.

## 2026-12-29 • Clinic street, companion movement and story poses

Wilhelm starts without glasses. The wardrobe remains optional. Beds clear movement and seating state, close his eyes and add a fitted procedural cover. Extended Calle de las Palmas to a shaded clinic court with neighboring buildings and matching map geometry. Mateo uses a moving capsule and recent player footsteps during free movement. Hide both walking actors during travel. Ambient residents occupy collision space. The incident uses a Blender spanner (Studio 9cedb83), a wrist-driven swing and timed release onto the garage slab.

Godot 4.8 passed 147 story interior checks (65.598 ms for 60 headless physics frames), chapter navigation, skip/replay and checkpoint tests. Project validation passed. Inspected the airport, beds, clinic street, drive, swing and drop. The 800×450 RTX 3060 accelerated pack run reached all 70 dialogue beats. The 415 measured iterations averaged 19.43 ms including capture waits with a 1176 ms maximum. This is not sustained gameplay FPS. An earlier temporary capture script reported resources in use on exit. No such errors appeared in the final pack run. The cover and garage action are authored animation. Cinematic blocking remains scripted.

## Workshop fall animation

Replaced both whole-body tip-overs with articulated poses. The customer recoils, steps, buckles and braces. Wilhelm folds and rolls sideways. The next shot restores the final skeletal poses even on skip. Both are timed to the scene and garage floor, without dynamic ragdolls. Inspected the packed incident at 60 simulation steps per second and captured 230 silent frames at 960×540, 30 fps. Godot reached the returning sequence. All 151 interior checks passed including reaction order, skip continuity and hospital reset. The headless 60-frame sample took 123.489 ms during concurrent capture. Project validation passed.

## Workshop wrist alignment

Removed the fixed hand direction and forced curl from both falls. The wrist follows the solved forearm with limited extension near the floor. Adjusted arm reach and elbow direction. Checked bracing and landing in the rebuilt 230-frame silent clip. All 157 interior checks passed including six wrist angle samples. Headless timing was 101.8 ms for 60 physics frames. Project validation passed. An early capture harness reported resources in use at shutdown. The final packaged recording exited cleanly.

## Customer hand proportions

The imported left wrist to last middle-finger joint spans about 97% of the forearm in the rest skeleton. Applied a customer-only 0.69 wrist scale before posing, including idle and collapse. Checked standing and landing captures from the rebuilt pack and recorded 230 silent frames. All 161 interior checks passed, including bilateral reach ratios during bracing and after skip. The 60-frame headless sample took 87.64 ms. Project validation passed.

## Ground contact and collision

Added per-foot ground probes, leg IK, pelvis adjustment and slope alignment for Wilhelm and following Mateo during gameplay. Grounded movement checks overhead and forward clearance before stepping onto low static surfaces. Added movable prop masks and local collision boxes for outdoor benches and café sets. The packed Godot test climbed a 16 cm curb, stopped at the taller wall, measured 16 cm between ankles across the edge and 5.63 cm on the slope, and verified table, bench and crate contacts. Inspected both poses on RTX 3060. Physics 80 checks, interior 161 checks, Flores 20 routes, chapter skip/replay with jump and validation passed. Headless 60-frame sample took 141.962 ms during concurrent tests. Scripted cinematic movement remains separate.

## Opening valley footsteps

Replaced the repeated opening footstep with four original damp-ground walking contacts and four running variants. Matched the advance clip and sound to the same distance clock, with heel contacts at 1/8 and 5/8 cycle. Lowered off-camera cues and retained airborne silence. The accelerated headless check reported resources in use on exit. An early pack launch overlapped export and failed to load resources. After export finished, all 86 opening checks passed cleanly on the RTX 3060 with dummy audio. Project validation passed. The isolated sound preview uses a regular cadence. Actual cadence varies with travel speed. No live speaker listening test.

## Sleep scene and live rebuilds

Session logs confirmed an invalid memory JSON read after a live pack overwrite. Export into a temporary directory and publish only on success. The launcher keeps a private hard link or copy per session for late reads. Start both sleep poses only on a director-controlled beat and omit unavailable memory inserts. Verified with a disposable copy of the affected nightmare checkpoint in the rebuilt pack on RTX 3060. Forward input held for 35 frames left Wilhelm at (39.4, 0.69, -0.72). Visually checked the mattress and blanket, then skipped to the clinic with sleep cleared. All 164 interior checks passed. Headless 60-frame sample took 120.673 ms.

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

## 2026-12-29 — Grounded combat, 1976 arsenal and optional fleet checkpoint

Branch: `feat/grounded-combat-vehicle-polish`. The accessible upstream main was `7e9e8b56d5bc56a12cc987bc016a58c2387d6928`; the brief's `1b49019` could not be resolved and its combat scripts/data did not exist on this main. The implementation therefore adds those systems to the current Atlas/campaign architecture instead of patching an unavailable implementation. Main was not modified or pushed.

### Implementation
- `tools/train_combat_movesets.py` and `data/combat/melee_moveset_data.json`: 35 original, individually timed procedural poses, nine authored samples each, bounded cubic Hermite wrist/foot interpolation. Wind-up, contact and follow-through, varied stamina and poise, buffered combos, guard/parry, counters, slip/backstep, armed attacks, and optional close-range grapple/subdue entry.
- `scripts/combat/`: physics-tick melee state and swept shape contacts with obstruction rays, per-swing target deduplication and local hitstop; target-specific stagger, knockdown and non-lethal defeat; opt-in sparring and range reaction, no regression on training; catalog-backed equip/holster, inventory, reload and recoil, aim, spread, muzzle feedback and swept gravity-driven gameplay projectiles. Authorization is checked on each target contact. Handling and reload use immutable base morality parameters; damage does not scale.
- `scripts/character/{player_controller,field_pose,character_rig}.gd`: queued input, bounded acceleration/reversal/attack mobility, camera-facing aim, soft focus, layered reach-clamped analytical IK, pelvis/chest weight shift, grounded support-foot approximation and secondary grip correction. Preserve non-combat, seat, sleep and cinematic pose owners; wrist attachment is removed on holster/model change.
- `tools/build_1976_arsenal.py`, `data/combat/weapons_catalog.json`, 15 original GLBs, and original gazebo GLB. The illustrative assets are intentionally stylized, not exact real-world replicas. `tools/import_car_pack.py`, `data/vehicles/vehicle_presets.json`: five missing CC0 car bodies imported from supplied Quaternius license-verified November 2018 archive; existing curated sedan and taxi remain unchanged. Wheels are separately simulated, with per-vehicle mass, engine, axle, radius, suspension travel/grip and loaded-arch alignment. Measured police body-floor overlap corrected; hub visuals use actual raycast contact point and normal. Added progressive fleet torque, reverse/brake control, active driver collision ownership and ground/capsule-checked exits; Atlas and streaming follow active fleet vehicles.
- `scripts/world/training_fleet.gd`, `scripts/missions/mission_01_world.gd`, `scripts/main/{chapter_play,island_exploration}.gd`: five Puerto Solís cars, bag and optional Carlos partner, four Isla Libre cars and four reactive range targets, two coastal gazebos. No compulsory combat, no story state replacement. Existing sedan remains the story car.
- `scripts/ui/{hud_controller,navigation_map}.gd`: compact combat status hidden in cinematic, pause, atlas, journal, settings and minimal HUD; active vehicle location for navigation. Added 21 GLB registry entries (15 weapons, gazebo and five cars) with byte sizes and SHA256, documented licenses, repaired one pre-existing duplicate-key registry entry for field_walk_3/fruit basket. Prototype reference images and unverified-license RAR packs were not imported.

### Actual verification
Godot `4.8.stable.official.6b1d9928d`; Blender installed version `4.3.2` (5.3 unavailable). Imported with `godot --headless --editor --path . --quit` after generating GLBs. Final project validation: `node tools/validate_project.mjs` checked 116 dialogue lines; diff whitespace clean.

Each test suite ran with separate temporary APPDATA and XDG_DATA_HOME; command pattern `APPDATA=<isolated>/appdata XDG_DATA_HOME=<isolated>/xdg godot --headless --path . --script tests/<suite>.gd`. All exit codes 0.

| Suite | Actual result |
|---|---:|
| run_combat_and_vehicles_tests.gd | 9191 checks passed / 0 failed (including 8960 individual trajectory interval/joint checks) |
| run_tests.gd | 63 passed / 0 failed |
| run_morality_tests.gd | 72 passed / 0 failed |
| run_hud_atlas.gd | 37/37 |
| run_island_atlas.gd | 41/41 |
| run_menu_flow.gd | 28/28 |
| run_flores.gd | 20 room routes, 0 failures |
| run_wilhelm_rig.gd | both variants passed (9 civilian and 21 field animation clips), no failure; suite does not print assertion total |

The new suite additionally ran with headless `--fixed-fps 30`, `60`, and `120`; each returned 9191 checks and zero failures. At all three settings the exact measured 60-physics-tick travel printed 2.495 m locomotion and 1.186 m vehicle forward travel. Contact hit/dedup/solid obstruction, stamina, parry, reload base-value/ammunition conservation, weapon sockets, authorization, subdue, all seven vehicle contact and visual floor bounds, stable parking, forward acceleration, entry/exit, reversal/braking are covered. These are deterministic headless checks, not rendered frame-rate benchmarks. Core and morality suites logged shutdown RID/ObjectDB/resource warnings despite success. The initial baseline import and core run succeeded; the remaining baseline attempts overlapped implementation and are not claimed as an independent clean baseline.

### Remaining validation and intentional approximations
A dummy Xorg launch was attempted; the environment refused display sockets (cannot establish listening sockets). No actual rendered game screenshots or visual animation inspection, 1976 silhouette review, GPU FPS, or full-world wheel clipping certification is claimed. Numeric collision and floor checks are from controlled scenes. The 35 moves are original procedural gameplay trajectories, not captured professional martial arts, and exact foot contact under arbitrary slopes and two-person synchronized grapples need a graphical animation pass. Throws use bounded opponent velocity/knockdown and validated range/clearance, not a fully authored paired animation. Weapon geometry, grip/reload visuals and muzzle effects remain stylized; individual firearm mechanical animations, sound variations and historical visual details require artist/playtest review. Fleet uses Godot VehicleBody3D approximations, not a full tire/engine simulation; extra fleet positions/inventory are not persisted in campaign saves. User assets with unclear provenance were excluded. Training bag and target are runtime geometry; no real actors or copyrighted game artwork replicated.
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

### 2026-12-30 — Phase 7B in-game animation pass

Applied Studio job 29 sole offsets and cinematic stride timing to terminal_exit, adjusted Wilhelm's crouch and two-hand prop alignment, and moved sedan transitions through vehicle-relative seat and door positions. At fixed 60 Hz the live sampler reported zero stopped frames in 216 and approximately 0.134 m total planted-foot travel across five windows (previously 0.508 m). Mean finger-end distance to grip bounds at pickup frame 93 fell from 4.76 to 1.44 cm. Frame 108 still measures 4.91 cm during the lift. Bounds measure proximity only. Sedan entry/exit took 74/59 sampled frames and restored collision.

Arrival skip/replay/handoff, both rigs (9 and 21 clips), and combat/vehicles (9,191 checks) passed in the working tree. Verified the desktop menu on RTX 3060 Forward+ (~666 MiB RSS nine seconds after launch). No gameplay FPS benchmark.

## 2026-12-30 — Playable vehicle interiors and boarding

Game Studio e1a07dc generated a shared cabin for seven fleet presets and the chapter sedan. Interactive garage boarding and exit use the animated path. The modular driver moves with the vehicle and returns to the player on exit. Cockpit and exterior views were inspected on NormalCar1. Per-body fit and opening doors remain in docs/vehicle-production.md.

Godot 4.8 fixed 60 Hz headless checks in the working tree passed 9,202 fleet/combat assertions. Five missions completed in 270 test frames (6.36 ms mean, 53.61 ms peak, accelerated headless run). Skip and five replays completed in 196 frames. These timings exclude rendered GPU performance. Studio recorded 99 entry, 30 seated and 59 exit frames with restored collision. The separate Bloodshot terminal motion fit and playback passed.

## 2026-12-30 — Hinged front doors

Game Studio 7ca8d1b generated seven playable shells with cut front doors, inner trim, grips and rear fittings. Interactive boarding uses the approached side. Exit checks the landing and door arc again before transferring control. The Studio trace now includes both hinge angles. Original static cinematic shells and rear doors remain unchanged.

Godot 4.8 working-tree checks passed 9,222 assertions, including forced passenger-side exit beside a wall. Chapter I completed with 71 dialogue beats and five replays in 406 accelerated headless frames (5.85 ms mean, 51.84 ms peak). Studio recorded 150 entry, 30 seated and 140 exit frames with restored collision and passed its separate Bloodshot fit and playback. Inspected rendered fleet shells and both sides of sedan entry. Door clearance uses sampled volumes and does not continuously track moving obstacles.

## 2026-12-30 — Open World 2.0, checkpoint 1: water traversal and asset staging

Branch: `feat/modern-world-2026`, created locally at `3763e8ca1a0500e8cc7d53032785705286e4be22`. Main and the combat checkpoint are preserved. No push. The protagonist-era decision is still open, so this checkpoint retains the 1976 story and makes timeline-independent improvements.

**External asset blocker:** GitHub connector repository and README requests to `shiven24k/game-studio` return 404 even after the user reported contributor access. Direct shallow clone failed TLS certificate verification; the local GitHub CLI has no authenticated account. No external asset copied or downloaded. `tools/audit_external_assets.py` inventories an authorized checkout read-only with file type, byte size, SHA256, LFS pointer detection, license-file candidates and source revision. All rights remain unreviewed until the source and licenses are available. A synthetic fixture (two candidate files, one unresolved pointer, one license candidate) passed. This is not an inventory of the friend's repository.

**Implemented:**
- Scene-owned bounded water volumes match the existing Puerto Solís and island sea planes. The player samples the local surface, with depth hysteresis for entering/exiting swim and a consistent physics-tick swim movement channel.
- Isla Libre no longer restores an on-foot swimmer to the last-safe shore position. Buoyancy-inspired damped vertical velocity, acceleration, surface/diving controls, breath, stamina and impact-dependent injury use collision-resolved motion. The island's ordinary shallow terrain permits natural walk-out. Puerto Solís gains a continuous sand ramp at the open beach and its own sea volume.
- Swim exclusively owns action input and field-pose treading motion. Combat commands are cancelled, held ranged/blade visuals hidden during swimming, and dry-land movement restored. Context controls appear while relevant, warn of low breath, respect pause/atlas/minimal HUD, and suppress combat strip while swimming.
- Restore saved submerged island position depth constrained by seabed. No full mid-action state serialization. Added runtime geometry and pose provenance to ASSET_REGISTRY.json and LICENSES.md; no new GLB files.

**Verification:** Godot 4.8.stable.official.6b1d9928d and Blender 4.3.2 installed. Headless editor import succeeded; no parse errors. Each baseline suite ran with an isolated APPDATA and XDG_DATA_HOME. All eight returned exit code 0.

| Suite | Actual result |
|---|---|
| run_combat_and_vehicles_tests.gd | 9191 passed, 0 failed |
| run_tests.gd | 63 passed, 0 failed |
| run_morality_tests.gd | 72 passed, 0 failed |
| run_hud_atlas.gd | 37/37 |
| run_island_atlas.gd | 41/41 |
| run_menu_flow.gd | 28/28 |
| run_flores.gd | 20 room routes, 0 failures |
| run_wilhelm_rig.gd | both rigs passed (9 and 21 clips); no assertion total printed |
| run_water_traversal.gd | 21/21 at fixed FPS 30, 60 and 120 separately |

Water test exercises the live island scene, bounded surface lookup, equilibrium, lack of forced shoreline reset, movement, dive, breath depletion and recovery, atlas prompt restoration, pose-channel reset, and swimming-to-walking across the actual sloping seabed. Godot 60 FPS water run logged shutdown resource warnings despite exit 0. Native graphic display unavailable (no DISPLAY/Xvfb); no visual fidelity or GPU FPS claim. `node tools/validate_project.mjs` verified 116 dialogue lines; diff whitespace clean.

**Still pending:** boat buoyancy/vehicle water damage, dock ladder and climbing anchor system, moving vehicle exits, cockpit, authored swimming stroke clips, underwater rendering, visual effects, verified coastal ramp visuals, full save/reload of swimming breath and fatigue. Legacy recovery for unsafe land vehicles and out-of-world void remains, as does explicit coach travel. Full 2026 migration and Vietnam-memory redesign await protagonist decision; era-independent work can continue. All other planned new systems remain outstanding. No source repository modification.

## 2026-12-30 — Open World 2.0, checkpoint 2: ladder and rope traversal

Continued `feat/modern-world-2026` from water checkpoint `7ae60a2`. The user has cloned `game-studio` locally on Windows at `C:\Users\comet\Downloads\Requiem-Antigravity\Requiem\game-studio`; environment discovery lists only the managed Linux workspace, not the user's Windows desktop. The folder is not mounted here and a GitHub API retry still returned 404. Requested an authorized asset ZIP or attached Windows environment; no new external assets accessed or claimed. Existing project materials/rig retained. No canon changes or pushes.

- Added `scripts/world/climb_route.gd` reusable bounded authored path, endpoint proximity and sight checks, one occupant, separate ascent/descent speeds, distance-based stamina, and fixed-rung hand/foot target generation. After a short mount approach, physics sweeps the actual character capsule along the route; no transform snap. Obstruction blocks advancement and prompts the player to reverse or release.
- A climb state in player_controller arbitrates other movement/combat, clears weapons and pose channels, supports [E] mount/release and W/S climb or descend. Release restores gravity; top and bottom dismounts retain actual world position and normal collision. Full input remapping/controller-specific prompts are still pending.
- Added an original 3.2 m timber practice tower near the Isla Libre starting stop, with a collision-backed deck, rails, ladder and a fixed anchored rope on separate approach points. Rope is a constrained static route, not deformable rope simulation. This is a playable pilot, not a full mountain or roof network.
- Existing field_pose uses alternating world-space rung targets, smooth contact transitions and reach-clamped two-bone IK; blend out at the deck. Visual hand contact, rope grasp, and body motion need graphical animation review. Contextual HUD and controls panel updated, combat strip hidden during climbing. Original runtime geometry/pose recorded in registry/licenses.
- No imported GLB updates. Headless editor import completed without script errors. `node tools/validate_project.mjs` verified 116 dialogue lines; whitespace validation clean. No DISPLAY or Xvfb, so graphics inspection and frame-rate certification remain unavailable.

**Actual test results** on Godot 4.8 stable; isolated APPDATA/XDG_DATA_HOME, all baseline suites exit 0:

| Suite | Result |
|---|---|
| run_combat_and_vehicles_tests.gd | 9191 passed / 0 failed |
| run_tests.gd | 63 passed / 0 failed |
| run_morality_tests.gd | 72 passed / 0 failed |
| run_hud_atlas.gd | 37/37 |
| run_island_atlas.gd | 41/41 |
| run_menu_flow.gd | 28/28 |
| run_flores.gd | 20 room routes, 0 failures |
| run_wilhelm_rig.gd | both variants passed (9 and 21 clips); no total printed |
| run_water_traversal.gd | 21/21 during climbing integration |
| run_climb_traversal.gd | 29/29 separately at fixed FPS 30, 60 and 120 with final collision geometry |

Climbing test exercises live island mount acceptance/rejection, no initial position jump, contact targets, occupied route, bounded speed, stamina, held position, obstruction handling, physical deck dismount, walking to rope, controlled descent, release, grounded return and pose cleanup. The initial deck assertion was corrected to release ascent input when the route ends, because continued W is ordinary walking after a completed dismount. No actual rendered animation quality or target-hardware FPS measurements claimed.

**Next:** extend validated routes to mountain/rooftop paths, zipline and constrained grapple, including authored dismounts and moving physics. Continue vessel and cockpit work, economy and narrative modernization per master plan. Asset import remains blocked until the authorized checkout or export is accessible.

## Stage 2 checkpoint 3 — Isla Libre zipline

Added a 17 m horizontal run from the training tower, rear rail opening, original tower frames, moving grip, slope-based acceleration, speed-dependent resistance, terminal braking, automatic trolley return and momentum-preserving E release. Uses the existing climb mount and sweeps the character capsule. The initial import exposed an acceleration inference error. Explicit float typing fixed it before the final suite runs.

Godot 4.8 isolated headless runs completed with zero failed checks. Combat 9191, core 63, morality 72, HUD 37, island 41, menu 28, Flores 20 routes and both Wilhelm rigs (9/21 clips). Water 21/21 and climbing 29/29. Zipline 16/16 each at fixed 30, 60 and 120 FPS including a collision obstacle, manual release and full ride. Editor reimport and project validation (116 dialogue lines) passed. These are simulation checks. No graphical display or rendered performance review. The straight cable and automatic trolley return are approximations. Hand placement, suspended legs and first-person framing need visual review. See ANTIGRAVITY_QA.md. Windows-only assets remain unimported.

## Checkpoint 5 — Sierra del Viento, northern Isla Libre

Deferred checkpoint 4 per request. Added procedural relief with three connected highland formations, 21 markers and shared collision/atlas terrain. Mountain Coach Stop approach leads to a lookout above 220 m. Walking estimates reject steep direct lines. Imported three checksum-verified Poly Haven Rock Face maps with world-space triplanar mapping. Registry total corrected from stale 285 to 371 actual file entries.

Godot 4.8 editor import and 116-line project validation passed. Isolated 60 fixed FPS headless suites all exited 0. Combat 9191, core 63, morality 72 (resource still in use at exit), HUD 37, island 41, menu 28, Flores 20 routes, both Wilhelm rigs 9/21 clips, water 21, climbing 29, zipline 16. Highlands 1423/1423 including 201 trail collision and slope samples, elevation and 1020 road samples. Initial seven road overlaps corrected. Maximum measured trail grade 32.725 degrees. This tests ray hits, not continuous player movement.

Blender Cycles 1280x720 terrain preview inspected after revising the cliff outline. Reproduce from root with godot --headless --path . --script tests/run_highlands.gd -- --export-relief then blender -b -P tools/render_highlands.py on Linux. Preview uses exported Godot triangles, vertex colors and rock diffuse with separate Blender lighting, excluding vegetation, roads and props. No graphical Godot playback or GPU performance measurement. Blocky material transitions, close-up vegetation, trail walking and distance visibility remain visual QA work. No Windows-only assets imported.

## 2026-12-30 — Living island geography 5.1–5.3

Branched from bcc1b78. Stage 4 remains deferred. Preserved the setting, story, missions, training areas, 21 trail posts and existing water system. Integrated six normalized CC0 GLBs from Quaternius, KayKit and Kenney and a derived Cosindra relief field. Blender 4.3.2 built these assets. The registry now contains 378 file entries. Unverified and restricted model packs were excluded.

Added overlapping mountain-pass and valley detail outside the path, an indexed 4–8 m terrain grid with shared chunk edges, smooth normals and blended triplanar rock. The road corridor index matches the existing graph at 1,700 probes. Replaced sphere decorations with seeded batches, distance culling, root-weighted wind, trunk and rock convex hulls and slope-aligned soft undergrowth. Positions follow actual triangle interpolation. Uphill speed and stamina recovery depend on heading and actual ascent. Downhill traction is reduced. These movement changes apply to grounded player locomotion throughout the game. No new river, water, weather or vehicle mechanics in this pass.

Godot 4.8 stable editor import and headless island launch completed. Project validation passed for 116 dialogue lines. Isolated APPDATA and XDG_DATA_HOME per suite. Final results with zero failures:

| Suite | Result |
|---|---|
| combat_and_vehicles_tests | 9,191 passed |
| tests | 63 passed, shutdown warnings for one CanvasItem RID and two ObjectDB instances |
| morality_tests | 72 passed |
| hud_atlas | 37/37 |
| island_atlas | 41/41 |
| menu_flow | 28/28 |
| flores | 20 room routes |
| wilhelm_rig | both variants passed, 9 and 21 clips |
| highlands | 1,423/1,423, maximum sampled trail slope 32.721 degrees |
| island_flora | 26,738/26,738, including terrain rays below 8,334 placements |
| ridge_walk | 720/720 grounded ticks at fixed 60 FPS, +16.36 m X, +10.54 m Y, 0.016 m maximum lateral error |
| climb_traversal | 29/29 |
| water_traversal | 21/21 |
| zipline | 16/16 |
| footing | zero failures, including repeat at fixed 60 FPS |
| physics_tests | 80 passed |

The initial headless MultiMesh transform readback returned identity. The test now observes the submitted transforms directly and independently probes ground with convex obstacles disabled. Corrected the terrain shader sampler mismatch and checked final logs. The final vegetation run streamed 26 chunks synchronously in 815 ms on the test host, including 2,337 trees, 399 rocks and 5,598 understory instances. This is startup work, not frame time. Profile chunk crossings on target hardware. The test walk covers a single ridge segment and the remainder has ray-based coverage. Blender Cycles renders inspected at 1280×720 using Godot terrain and placements. No graphical Godot display available. Wind, lighting, culling transitions, full trail feel and GPU performance remain manual QA items in ANTIGRAVITY_QA.md.

## 2026-12-30 — Stage 5.4–5.5, Río Esperanza

Branch feat/isla-freshwater starts at 8668490. Added a westward channel on the northern flank of Sierra del Viento, spanning X -32 to -720, falling from 38 m to sea level. An authored profile drives terrain, river geometry, atlas tint, flow direction, foam and swimming. A 14 m gravity-shaped waterfall drops into a plunge pool. The lake centre is near (-212,-737), the timber footbridge near (-364,-728), the ford near (-480,-751) and the outlet near (-720,-787). Kept the previous story, roads and training grounds. No Stage 4 changes.

Shared the terrain grid diagonal with depth probes. Added sediment and wetness, rock shoulders, clustered bank plants, a sea-plane cutout, shallow-water drag, current drift, upstream stamina cost, freshwater save-depth restoration, camera fog, spray, mist and five spatial noise emitters. Current and water levels are prescribed, with no dynamic fluid solver. Floating wood follows the flow kinematically and has no collision. Boats and vehicle water rescue changes are deferred.

Godot 4.8 stable editor import, headless island launch and project validation (116 dialogue lines) completed. Isolated fixed 60 FPS headless results during implementation, zero failures:

| Suite | Result |
|---|---|
| combat_and_vehicles_tests | 9191 passed |
| tests | 63 passed, existing shutdown warnings for one CanvasItem RID and two ObjectDB instances |
| morality_tests | 72 passed |
| hud_atlas | 37/37 |
| island_atlas | 41/41 |
| menu_flow | 28/28 |
| flores | 20 room routes |
| wilhelm_rig | both variants passed, 9 and 21 clips |
| water_traversal | 21/21 |
| climb_traversal | 29/29 |
| zipline | 16/16 |
| footing | zero failures |
| physics_tests | 80 passed |
| ridge_walk | 720/720 grounded ticks |
| highlands | 1423/1423, max trail slope 32.715 degrees |
| island_flora | 28574/28574 |
| esperanza | 2753/2753 |

After the bank polish, corrected a strict type inference error and repeated highlands, island_flora and esperanza. The river test checked downhill progression, bed rays, dry banks, walking through the ford, drift, upstream swimming, the camera environment and a dry 31.05 m input-driven bridge crossing. Final river streaming call took 2271 ms on the test host without Blender, versus 4946 ms during rendering. These are synchronous multi-chunk loads, not frame times. Profile boundary stalls on hardware. Blender 4.3.2 Cycles mesh previews inspected at 1280×720. No graphical Godot or audible playback verification. Inspect shoreline seams, mist, lighting, sound balance and save restoration locally using ANTIGRAVITY_QA.md.

## Stage 5.6 — Coastal water and vehicle escape

Started feat/isla-coast from f692a60. Replaced the static ocean with a camera-centred, variable spacing grid. Shared two gravity-wave coefficients, the physics clock and a semidiurnal tide with the shader. Added depth-driven surf, wet sand, an eastern wave-cut cliff, coastal rock placement, twelve drifting branches and a quiet estuary transition. Underwater cameras now receive different ocean and river lighting and fog. Added continuous stroke phase, a dive pose, stamina-based swim speed, velocity-dependent entry damage and drag, and shared cabin/swimming breath.

Removed automatic recovery on water entry. Four keel probes supply displacement and drag. Flooding reduces sealed volume, stalls the engine and lets cars sink. F or interact chooses a capsule-checked side or overhead exit and moves the driver over 0.45 seconds before restoring collisions and carrying velocity into swimming. Out-of-bounds and below-terrain safeguards remain. Tide and breakage are approximations. No dynamic sediment simulation, door animation, rigid-body debris or boats. Existing car save data does not persist flooding or submersion state.

Initial testing caught an unavailable autoload identifier in direct script runs, doubled height in the escape endpoint and a parked-car regression. Fixed the clock lookup, exit transform and dry-vehicle early return. Checked logs as well as return codes. Godot 4.8 stable editor import and headless island launch completed. Project validator passed 116 dialogue lines.

Isolated APPDATA and XDG_DATA_HOME per fixed 60 FPS suite. Latest results across development, zero failed checks:

| Suite | Result |
|---|---|
| combat_and_vehicles_tests | 9191 passed |
| tests | 63 passed with existing exit warnings for one CanvasItem RID and two ObjectDB instances |
| morality_tests | 72 passed |
| hud_atlas | 37/37 |
| island_atlas | 41/41 |
| menu_flow | 28/28 |
| flores | 20 room routes |
| wilhelm_rig | both variants passed, 9 and 21 clips |
| physics_tests | 80 passed |
| climb_traversal | 29/29 |
| zipline | 16/16 |
| footing | zero failures |
| ridge_walk | 720/720 grounded ticks |
| highlands | 1423/1423 |
| island_flora | 28574/28574 |
| water_traversal | 21/21 |
| esperanza | 2753/2753 |
| coast | 22/22 |

Final targeted reruns covered coast, island atlas, water traversal and Esperanza. At tick 145 of the coastal drop the occupied sedan had sunk to Y -3.09 m with 10.42 seconds of air remaining. Driver exit, breath continuity, surfacing and fast-entry damage passed. The river streaming call took 2509 ms and the 26-chunk flora run took 2958 ms on the test host. These synchronous loads may hitch. No hardware FPS measurement. Inspected a Blender 1280×720 terrain and wave preview. Godot graphical playback, animated foam, real-time poses and blocked door cases remain manual checks in ANTIGRAVITY_QA.md.

## Stage 5.6 integration audit

- Consolidated five duplicate character albedos and three concrete maps (16,635,663 bytes). Updated wall references, texture fetch manifest, provenance and license records. Registry sync preserves reviewed and runtime entries. Validation rejects duplicate content, IDs, case-folded paths and missing or unregistered files. A temporary identical PNG was rejected and removed. Repeat sync left both files byte-identical.
- Reserved ranged R for reload, including crouch, full magazines and repeat presses. Guarded chapter interactions during traversal and consumed vehicle exit input. Reused wheel visuals and body instances on repeated setup. Added chapter input and seven-car regression checks and cleaned up detached test UI.
- Godot 4.8 stable headless editor import and 19 isolated suites, zero failed assertions. Combat/vehicles 9233, core 63, morality 72, HUD 37, island atlas 41, menu 28, Flores 20 routes, Wilhelm 9 and 21 clips, physics 80, coast 22, freshwater 21, Esperanza 2753, highlands 1423, flora 28574, ridge 720/720 grounded ticks, climb 29, zipline 16, footing and chapter navigation zero failures. Project validator checked 116 dialogue lines and 370 files. Graphical inspection pending in Antigravity.

## 2026-12-30 — Retrograde Studio opening branch
- Local opening branch based on recovered e8ea8d2; remote main b4460f0c has newer island/vehicle work, no push/merge performed.
- Cold-boot studio gate + actual threaded resource loading/failure escape, original geometric identity, first-time content consent, returning checkpoint/menu path.
- Existing fictional memory remains in-engine; gentle rain/breath entry, bounded mouse/controller observation, hold-to-skip, explicit title action with dedsecriley and yahiko credits, muted one-shot transition, threaded arrival handoff.
- Remove random tips and fake progress from legacy HUD. Preserve existing campaign and assets, register original new emblem, retain inherited licensing restrictions.
- Global 30 FPS cap; 60 Hz physics; fresh render scale 0.85, MSAA off, medium opening shadows/particles and hidden battlefield suspension. Headless profile averages near the cap but showed frame spikes; no hardware render benchmark.
- See docs/opening/ and Asset_Manifest.md; current remote adaptation is source-level only and requires final Antigravity integration/runtime checks.

## 31 December 2026 • Home, completion and water traversal

Reviewed GitHub main 1816887. Built a separate local source snapshot from 02589c5 and the three subsequent GitHub changes, using the matching supplied Mission 1 media. Original blobs checked for every patched file. Retained the revised studio launch, disclaimer, shorter opening, credit removals, pause hub, 30 FPS cap and regional unlock.

Home opens directly on actionable choices with a checkpoint label. Completion releases control at the hospital exterior and resumes saved exploration without another keypress. Removed the recurring coast objective. Swimming now uses dedicated contextual inputs, controller movement, surface priority and a hip-led pose. Corrected local water coordinates, shifted wave grid and the invalid deep-water reset.

Godot 4.8 headless. Menu 27/27, opening 23/23, interiors 181 checks, connected dive and active-camera checkpoint, island unlock, coast 22/22, Esperanza 2753/2753 and physics 85/85. Chapter skip and accelerated clearance/replay completed. The previous sleep test sampled before the transfer. It now verifies sitting first and tests the lying pose beyond 3.55 seconds. The resume test checks the active gameplay camera instead of the inactive cinematic camera. Some suites report ObjectDB warnings on shutdown. No display was available to verify shader output, scene composition or GPU frame rate.

Personal wallet — added separate saved personal cash, receipt checks and status display. Headless run_personal_cash passed.

Clinic and visibility pass
- Wake at home after nightmare. Use reception for immediate, one-hour or next morning booking. Check in, wait one minute in reception, then walk into the office. Therapy and optional medicine use separate personal receipts.
- Classic vehicles request lights at night, in fog and storms while occupied or moving. Existing damage cutoffs remain.
- Godot 4.8 headless tests passed for interiors (187), chapter navigation, skip, replay with clearance, personal cash and visibility lights. No rendered performance benchmark.

Morning routine • Six timed, location-dependent tasks before booking. Saved progress, owner lock and unlock, instance-only shirt dye. Legacy clinic saves bypass the routine. Headless Godot 4.8 final interiors run passed 201 checks. Chapter skip and navigation passed during development. Visual review pending for gesture alignment and water.

Aftercare • Four response-specific stops, saved notes, interruptible produce selection and one-time checkout at Colmado Navarro. Recognition starts after checkout. Shared beach walk with distinct journal reflections. Godot 4.8 headless aftercare 68/68 and chapter clearance/replay passed. Legacy run_mission_revision.gd stops on the removed NPC body property at line 65. Rendered contact and route review pending.

Scenic routes • Added the coastal ladder destination and links in both journals. Click prioritizes a named stop, Shift-click appends. Town walking A*, first-leg distance, driving access, queue caching and independent arrival checks. Headless HUD atlas 57/57, island atlas 48/48 and chapter navigation 0 failures. Rendered traversal and frame times pending.

Coastal transit • Integrated six service markers, two scheduled services, fare collection, continuous ride cameras, Mirador dwell, passenger rigs, rail supports, station platforms and nine verified Poly Haven CC0 texture maps. Updated the immediate-transfer test for real journey progress. Godot 4.8 headless unlock/ride integration passed, HUD 57/57 and chapter skip reached the ending. Separate Blender cabin renders reviewed. Live traversal and target GPU profiling remain pending. Runtime vehicles have no traffic collisions, captions stand in for live vendor transactions and ticket inspection, and the separate atlas fast travel route is unchanged.

## Calle de las Palmas
Added a post-chapter street circuit with signals, pedestrian clearance, night and fog lighting, contextual horn, incident dispatch and two-way paid taxi rides. Godot 4.8 headless checks passed for Palmas (29 across three pedestrian phases), HUD atlas (57) and transit unlock. Project validator passed. Pending live GPU profiling, street-level animation review and expansion beyond this road.

## Passenger service on Calle de las Palmas
Added motorcycle taxis, driver and pillion poses, rotating wheels, visible taxi passenger and a commuter who takes the sedan between curbs. Godot 4.8 headless street suite passed 48 checks across three crossing phases, including fare isolation, cancellation and local pose measurements. Transit unlock and validation passed. Offline pose review found missing face materials in export. Check in-engine hand contact, wardrobe, transitions, chapter shutdown objects and 30 FPS on hardware.

## Living City Phases 3-6 Integration (2026-12-31)
- Integrated Phase 3 (city_incidents, 40/40), Phase 4 (city_citizens, 49/49; community_bonds 40/40), Phase 5 (impact_reaction, 42/42; combat_and_vehicles 9264/9264; physics 85/85), and Phase 6 (chapter_consequences, 77/77; aftercare 68/68; campaign 53/53) onto 8fdbd04 while preserving all 8fdbd04 connected-save, causeway, MultiMesh rail, and audio soak repairs.

## Astra P0 Session and Checkpoint Safety — first repair checkpoint (2026-12-31)

Baseline main: 7947b0ef82ef0bb257811ed882836909ac4ed950. Whole-repo audit found normal startup could reset the current campaign after the disclaimer even when a chapter record existed, failed warm loading could leave a dead screen, and future schema/malformed nested wallet records could be offered as valid Continue checkpoints.

- Studio splash retained. Any existing chapter record (even unreadable) opens the title menu, without resetting a campaign or replacing its record. A truly new save-free profile retains canonical initial setup and the original disclaimer/nightmare/arrival path. Explicit New Game retains existing confirmation behavior. A minimal silent loading wordmark/status is present only during warm-up; a 90-second wall-clock deadline or load failure offers focused Return to menu and abandons/drains outstanding tickets.
- SaveManager accepts supported 1.0.0/1.1.0/1.2.0 schemas, rejects incompatible schema and malformed nested wallet/receipt values, validates checkpoint world before deserializing, retains backwards-compatible absent earned map.
- New disposable-profile run_boot_recovery.gd runner added to existing Pages workflow, covers returning boot save bytes and live flags, invalid record left intact, future schema and malformed wallet, legacy receipts and forced loading deadline/return/drain.
- Headless Godot 4.8 verification: boot recovery 21/21, opening 23/23, menu 27/27, resume with -- --resume four cases, personal cash, phase 6 continuity 77/77, living city reload 67/67, campaign 53/53, project import and Node validator (250 dialogue lines) passed. Teardown ObjectDB warnings remain in boot/opening/menu runners; not claiming leak-free behavior. No real GPU, actual 90 s wait, full rendered playthrough, or platform export was verified.
- This is an initial P0 patch, not closure of every audit item. Pre-nightmare quick accessibility, backup/transaction crash consistency and deeper nested state migration remain follow-up. Do not merge main until reviewed.

## Modern overhaul foundation — 2027-01-01
- Dedicated branch modern-overhaul/foundation starts from Astra save/session checkpoint. Main and active legacy story remain unchanged. Proposed 2026 modern profile is explicitly inactive; owner review and separate save namespace before activation.
- Added master plan, 585-row asset migration ledger and reproducible integrity/triage tool. All registered files present, 448 recorded hashes match, 137 registry entries lack hash (observed current hashes captured; provenance not rewritten). No assets removed/replaced/generated.
- Astra Light proved and fixed the enter→bag snap: ordinary door interaction preserves player root, velocity, view and objective change; restore still uses saved spawn. Regression exercises doorway walk and duffel placement. Added crosswalk boundary continuity checks; existing crossing behavior was already correct (no code change there).
- Godot 4.8 headless isolated-profile Palmas 60/60 (including new checks). Focused doorway/duffel 16/16 (temporary focused test, teardown warning); full story-interiors 201/205 passed, remaining 4 incident/hospital failures reproduced on original test (197/201) and not fixed here. Expanded original code failed 6/205, patched 4/205. Node validator 250 dialogue lines and asset inventory --check passed.
- No full human playthrough, actual GPU benchmark, new world layout, modern playable profile or new assets yet. Next: shared transport collision and transition architecture plus owner design review of modern narrative and geography.

## Modern overhaul — regional transport foundation (2027-01-01)
- Bus and train now use layer 4 animatable shells and physics-tick placement. Sweep plus destination overlap checks cover layers 2 and 4 during route motion. A blocked scheduled service holds its phase, then resumes. Ticket purchase checks the origin before charging. Locked services have disabled hulls.
- Service activation creates the existing six occupants independently of player boarding. Leaving keeps those actors visible in idle poses. This is a fixed roster. Per-stop demand, varying outfits and physical boarding are pending.
- Godot 4.8 headless, fixed 60 FPS and disposable profiles. run_isla_transit_unlock passed including passenger visibility, walk obstruction, stop/resume and swept tunnelling checks for both services. run_living_city_reload writer passed 67/67. Node validator passed 250 dialogue lines. Source files verified against 036ee72c before editing.
- Remaining limits include instantaneous braking, timetable seeks during booking, persistent route blockers delaying travel, visual-only traffic outside this change, no GPU/seat pose review or real-time player playthrough. No change to active era or existing asset files.

## Modern overhaul — Calle de las Palmas traffic and seat fit (2027-01-01)
- Added layer 4 hulls to the four Palmas vehicles and layer 2/4 swept clearance plus heading overlap tests. Fleet spacing continues to use lane distances. Other coastal traffic, cinematic cars and emergency units are separate systems and remain outside this patch.
- Corrected passenger identity to use Wilhelm's in-game rig scale. Adjusted runtime car shell proportions and seat offsets. Roof triangle samples against mesh bounds show about 8.8 cm driver clearance and 14.8 cm passenger clearance for the taxi. Original asset files unchanged. This estimate does not cover full skeletal deformation or animation. The patrol model in particular needs visual review of its adjusted proportions.
- A failed sedan test revealed a building collider across both lanes (center 59,24). Moved mesh and collider together behind south sidewalk (center 59,41) and reserved its footprint in pedestrian routing. Same test location now remains walkable.
- Godot headless fixed 60, disposable profiles. Palmas 77/77, campaign 53/53, city incidents 40/40, reload writer 67/67, navigation and chapter navigation zero failures. Chapter navigation exit warning 26 leaked ObjectDB instances. Node validator passed 250 lines. Xorg display startup failed, so no new rendered evidence or GPU timing. Verify in motion before signing off on visual fit.

## Modern overhaul — Garage test drive continuity (2027-01-01)

- Wilhelm now has to drive within 4 m of the south marker. On foot, interact can re-enter the sedan but cannot complete either driving objective. The return checks the sedan within 6 m of the garage, speed below 0.5 m/s and a completed exit on foot. A blocked door or a drive-through leaves the objective active.
- Removed the payment spawn and forced turn. The objective changes beside the car and the player walks back for the existing $45 interaction. Existing payment saves retain their recorded position.
- Godot 4.8 headless at fixed 60 with disposable profiles. The automated chapter run used interact to exit and passed all 144 dialogue beats plus six beach lines, one contract and $45. A separate drive using throttle, reverse, braking and disembark reached payment. Reloading that checkpoint restored Wilhelm at x 2.10, z 143.84 and finished with one payout. Project validator passed 250 dialogue lines.
- The runner positions Wilhelm at walking targets. Check the walk to the counter, blocked doors and camera framing in a rendered playthrough. The full test still logged a camera interpolation warning before reunion and 24 leaked ObjectDB instances at shutdown. No era or asset changes.

## Modern overhaul — Chapter I on-foot continuity (2027-01-01)

- The reunion used to end about 4.1 m from the playable beach start. The garage introduction and next workday each ended about 1.4 m from the gameplay spawn. Shared standing positions now cover all three handoffs. Mateo starts following from his market position and remains at his garage mark through the repair tasks. Restores still use saved positions.
- Fourteen objective changes in the bungalow, clinic exit and workshop retain the walking camera and avoid resetting player velocity. The photo and radio return control to the active camera after the inspection. Deliberately facing an item during a shop or morning action is a separate behavior.
- Run tests/run_chapter_one.gd with --continuity in a disposable profile. This checks first-person orientation and the active camera and walks to the beach and tools with movement inputs. The runner still positions Wilhelm directly at other walking targets. The additional --skip --replay pass completed with six beach lines, one contract and $45. Chapter navigation reported zero failures and the project validator checked 250 dialogue lines.
- Godot 4.8 headless, fixed 60. Full run passed 144 dialogue beats plus six beach lines. Measured gaps of 5.4 cm at the market and 4.1 cm at both workshop transitions. The runner measured 12.1 ms mean and 377.4 ms worst over 2,131 frames, with accelerated dialogue. These are not rendered FPS measurements. Camera interpolation warning and 25 leaked ObjectDB instances at exit remain.
- Review the shots visually. Dinner to spare room, boarding for the beach drive, and hospital discharge to free roam still use separate staging and need further work. No new assets or live era changes.
