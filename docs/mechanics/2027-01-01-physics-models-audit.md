# Puerto Solís gameplay and model audit · 1 January 2027

**Recommendation** — Keep Godot 4.8 and the 60 Hz controller. Fix collision consistency and test coverage first. Review body contact in motion before replacing meshes or retuning movement. No engine comparison was run.

## Source and scope

Fast-forward pulls confirmed game main at 7947b0e and Game Studio main at 9606fe4, both equal to origin/main. Existing import metadata, generated UIDs, file modes and untracked workspace files were left alone. This review changes documentation only. It covers code, asset inventory, targeted automated play and short rendered samples. It does not certify every mission, gamepad feel, lip sync, license rights or a sustained hardware frame rate.

## First fixes and how to verify them

1. **Shooting and cover.** In scripts/combat/weapon_manager.gd lines 97–126, the camera and shot rays use mask 23. Movable props use layer bit 8. A separate Godot probe froze the actual movable_prop.gd crate at the origin and cast from (0,0,2) to (0,0,-2). Mask 23 missed and 31 hit. The chest-to-muzzle check uses mask 5, also excluding hinged doors. Define one cover policy with explicit exceptions for penetrable materials. Test from both cameras with a crate, closed door, car and clear lane, including a muzzle already beyond the obstacle. Verify hit recipient, ammunition, recoil, reload cancellation and feedback. The ray probe isolates filtering, it does not simulate a complete trigger pull. The island practice suite uses a separate firing path. Preserve player authorization and Mission 01's noncombat route.
2. **Café regression test.** tests/run_footing.gd lines 82–84 failed both table rays. scripts/world/puerto_solis.gd lines 412–422 has two layouts. The test expects X/Z (29,32.6) and (33.2,32.6). A temporary copy targeting the pilot positions (28.45,33.25) and (34.55,33.25) passed with zero failures. Probe named table transforms in each layout and assert two tables plus a bench. Check the walking gap and seated exit separately. Moving the furniture to satisfy the old test would undo the current layout.
3. **Prop response.** scripts/engine/physics_character_bridge.gd lines 13–35 floors approach speed at 0.45 m/s and applies an impulse per slide contact. The core's 0.28 s cooldown gates events after that impulse. Tangential or repeated contacts can add energy. Use relative normal velocity at the contact, skip separating contacts and aggregate once per body per tick. Test grazing, resting, moving away and sustained pushing with light and heavy props. Verify zero added impulse at rest and stable displacement across render caps. Existing push test moved the crate 1.163 m. No runaway motion was observed in that test.
4. **Interaction selection.** player_controller.gd lines 1092–1128 gives story and objective priority, then favors distance within 3.2 m. Indoor objects get an extra 1.85 m sight check with a fixed world height. Use authored reach points and local heights for stairs and upper floors. Add facing weight and a small retention margin between equally eligible targets. Test two adjacent seats, a workshop beside a car, a wall between player and target and a blocked exit. The displayed action and the executed action should agree throughout a slow camera pan.

## Movement and character work

| Area | Current evidence | Next Studio and in-game check |
|---|---|---|
| Walk, jog, sprint | Controller defaults 1.5, 3.0 and 5.8 m/s, crouch 0.9. Ground acceleration 8.5 and braking 10.5 m/s². The locomotion fixture traveled 2.418 m in 60 ticks including acceleration. | Record starts, 90° turns, reversals and stops on flat ground, stairs and wet slopes. Match cadence to measured travel and mark heel strikes against footstep audio. Measure planted sole drift before changing speed. |
| Feet and stairs | ground_motion.gd probes a 22 cm curb. Floor snap is 25 cm. Footing samples measured ankle height differences of 16.0 and 5.5 cm. | Sweep 20, 22 and 24 cm curbs in both directions. Require no wall climbing or head penetration. Track sole penetration and pelvis pops separately from ankle height. |
| Jump and fall | 4.45 m/s launch, 9.81 m/s² gravity, 120 ms input buffer, grounded launch condition. Ideal level-ground apex is about 1.01 m after 0.45 s. This is a calculation. | Capture actual takeoff, apex, contact and recovery at 60 Hz. Trial 60–80 ms of ledge grace only after a grounded step, consumed once. Clear it on climbing, swimming, seat entry and restores. Check low ceilings and stamina denial. |
| Posing | character_rig.gd maps kit Wilhelm jump states to Idle_Neutral. field_pose.gd adds procedural torso, arm, knee and ankle motion. This is an animated jump. | Compare procedural poses with retargeted takeoff and landing clips from the existing character set. Check silhouette, lead leg, hand clearance, weapon alignment and landing compression before promotion. Keep one Wilhelm identity. |
| Combat and recovery | Directional reaction checks passed. The controller scales aimed movement to 55% and blends dodge and impact motion. | Film strafing, recoil, reload, interrupted melee and recovery from both shoulders. Check opposite-hand grip and wall clipping. Verify save, pause and replay clear transient poses without losing inventory. |
| Vehicles and props | Vehicle fixture traveled 1.186 m in 60 ticks. Active movable props build a BoxMesh and box collider. | Keep simple colliders and dress visible boxes with reviewed 1976 meshes. Sample hand-to-handle, hip-to-seat, feet-to-road and wheel grip through entry and exit. Verify blocked doors and moving-vehicle rejection. |
| Physics scheduling | Interpolation enabled. The core requests CCD on registered bodies and checks slow props beyond 35 m from camera every 0.75 s. | Test a spinning object with low linear speed during a cinematic camera cut. Consider angular speed and player proximity before forcing sleep. Compare cooldown behavior across pause and slow motion. |

## Asset and Game Studio audit

Scanned assets recursively excluding hidden filenames and .import/.uid sidecars. All 585 distinct registry paths matched disk, including 213 GLBs. All 448 supplied SHA-256 digests matched. **137 entries lack hashes** and four pause/radio MP3 entries lack byte counts. These are metadata gaps. Review sources and licenses before filling digests. Do not treat a matching hash as permission.

| Model | Triangle primitives counted as triangles | Materials | Embedded clips |
|---|---:|---:|---:|
| kits/cast/wilhelm.glb | 10,778 | 10 | 9 |
| kits/cast/wilhelm_field.glb | 12,320 | 12 | 21 |
| characters/char_wilhelm.glb | 46,178 | 7 | 38 |
| characters/char_wilhelm_memory.glb | 58,728 | 7 | 38 |

Counts sum triangle-mode primitive index or position counts divided by three. They are source geometry totals, not frame costs. Both kit GLBs match Studio work/wilhelm_active_cast byte for byte. Godot found 62 bones on each and sampled four poses per clip. Compare the face, hair, complexion, clothing and duffel contact under identical lighting across gameplay, memory and dialogue. Check whether material consolidation or crowd LODs reduce measured draw calls before simplifying hero geometry.

Studio projects/requiem/asset_ratings.csv contains 328 rows. Comparing by asset path gave 320 current matches, all matching observed hashes, eight historical paths and **265 current paths absent**. The inventory registry digest also differs from today's file. Refresh the Studio snapshot with its documented sync workflow, preserve historical reviews, and queue changed or unseen assets for human inspection. Extend contact_review.py beyond its fixed 216-frame exit window with timestamped markers for gait, jump, hand grips and seating. Store source hash, clip, camera and game revision with each review. Keep promotion manual.

## Render and test log

Godot 4.8 stable, Linux, RTX 3060, Vulkan Forward+, requested 1280×720, dummy audio and disposable profiles. The first long city capture was stopped and replaced with a complete five-second-per-phase run. The six phases passed including paid rides and checkpoint reload. Capturing three PNGs per phase and loading scenes affects these timings. A temporary variant disabled screenshots and waited 60 process frames before each six-second measurement. It logged completion with zero assertions failed, but the wrapper exited 143. Use those numbers as observations only. Other headless testing ran concurrently.

| View | Capture FPS | Warm FPS | Warm p95 ms | Warm peak draws |
|---|---:|---:|---:|---:|
| Road | 20.67 | 29.95 | 37.08 | 1,641 |
| Taxi | 26.12 | — | — | — |
| Motorcycle | 24.83 | — | — | — |
| Train | 25.90 | 29.93 | 37.17 | 5,108 |
| Bus | 18.08 | 29.97 | 35.77 | 2,086 |
| Reload | 17.76 | — | — | — |

Warm averages approach the 30 FPS cap. All three p95s exceed 33.33 ms. Repeat with isolated 60-second travel paths, separate capture and timing passes, and mark shader compilation and scene activation before attributing stalls. Inspect repeated train geometry and shadow passes first. In all three train captures the foreground seat obscures almost the entire seated figure and the attendant is cropped at the right. Try an offset aisle view with a camera obstruction check. Review the bus separately. The captured road and reload views show Wilhelm upright with the HUD visible. These stills cannot establish foot sliding or hand contact during play.

### Reproduction and outcomes

Run each headless suite from the game root with a fresh profile, replacing NAME with the suffix below.

```sh
profile=$(mktemp -d)
XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" \
  .tools_cache/godot --headless --path . --script res://tests/run_NAME.gd
```

- Passed physics_tests (85), combat_and_vehicles_tests (9,264 assertions), combat_reactions (42), tests (63), climb_traversal (29), zipline (16), water_traversal (28) and wilhelm_rig (two rigs).
- Passed impacts, mission_motion, practice and navigation. Navigation initially rejected the reused profile and passed with a fresh one. Footing remains red in the checkout. The adjusted probe had three leaked objects and one resource at shutdown. A separate prior game session reported 42 leaked objects on exit. Reproduce with verbose teardown before assigning causes.
- Passed engine_physics_render and living_city_render with a real display. For the latter set REQUIEM_RENDER_OUT to an existing empty directory and REQUIEM_RENDER_SECONDS=5. Replace --headless with --audio-driver Dummy --resolution 1280x720.
- Game Studio passed 15 tests from projects/requiem using python -m unittest test_contact_review test_geometry test_sync_game test_bloodshot_job test_qa_jobs. These are selected tests. No Blender exports, asset promotions or edits to either runtime were made.

**Next checkpoint** — Start with the two-layout footing fixture and end-to-end cover tests, then fix confirmed behavior. Record the same gait, jumps, pickup, seat entry and firing sequence before and after the next Studio export. Review contact errors and frame times together so smoother poses do not hide collision regressions.

## Implementation log · 1 January 2027

### Gameplay checkpoint

- Shared cover masks now include movable props and hinged doors. Camera, hit, projectile and muzzle checks use the physical layers. A blocked muzzle consumes no ammunition. The cover fixture uses real weapon logic, a sparring target and layer-specific barriers from both cameras.
- Replaced the duplicate player push with one strongest closing contact per body. Impacts use a simulation clock. Distance sleep respects player proximity and spinning props. Driveway crates use the existing wooden crate mesh fitted to the box collider.
- Retained analog input magnitude, adjusted cadence and tied early footfalls to new low-speed stance contacts. Static ground allows up to 4.5 cm of horizontal correction. Ledge grace lasts 75 ms and an overhead capsule probe rejects blocked jumps. The takeoff and descent poses keep the knee flexed. Weapon support follows the aiming basis and seated fingers close around the wheel.
- Interaction scoring now favors facing and resists small distance changes. Indoor objects can supply a ReachPoint child. Objectives still win. Vehicle prompts reject moving or rotating cars. Both storefront layouts now test actual furniture transforms.
- Moved the transit view into the aisle. Repeated rigid cabin fittings share MultiMesh batches. Animated doors, wheels and transparent glass remain independent. Removed the redundant boarding notification that could persist into the next trip.
- Filled 137 registry digests and four missing music sizes and types. Studio retained earlier reviews, checked all 585 records and reviewed thumbnails of 91 additional models and 29 images. No rights hold changed.

### Verification

All 18 entries in the targeted headless run passed, counting both storefront layouts. Palmas also passed 58 checks. The updated combat and vehicle suite passed 9,266 assertions. The contact fixture ran 240 frames at 60 Hz, reached 1.047 m and spent 55 ticks airborne. Reviewed eight rendered poses from walk through landing and rest, plus train and bus frames. The first takeoff looked too upright, so the revised pose brings the lead knee forward sooner. The live ankle trace measures 3D displacement including vertical roll, not isolated sliding.

At requested 1280×720 on RTX 3060 Forward+, six-second samples after 60 warm-up frames and with screenshots disabled gave the following results. Other tests were active. The view changed, so draw-count differences cannot be assigned to batching alone.

| View | Mean FPS | p95 ms | Peak draws |
|---|---:|---:|---:|
| Road | 29.97 | 36.72 | 1,644 |
| Train | 29.94 | 36.64 | 3,985 |
| Bus | 29.94 | 37.01 | 1,541 |

A separate 60-second train run recorded 1,784 active ride frames at 29.73 FPS. The p95 was 38.28 ms, the slowest frame was 246.36 ms and peak draws reached 7,508. The probe completed without failed assertions. Godot warned that both player and transit cameras triggered interpolation outside physics processing. Investigate camera ownership changes and scene activation before tuning render quality.

Run tests/run_motion_contacts.gd with --fixed-fps 60. Set REQUIEM_CONTACT_TRACE and REQUIEM_REVISION to export JSON for Game Studio. For side-view captures set REQUIEM_MOTION_OUT to an existing directory and use a real display. Set REQUIEM_TIMING_ONLY=1 in the city render suite for the warmed measurement path.

### Remaining work

The active models still use procedural jump offsets over existing clips. Compare dedicated retargeted clips before replacing those poses. Facial sculpting, garment deformation, material consolidation, further crowd LODs, full vehicle entry and exit contact traces, wet-slope and curb sweeps and extended performance profiling remain open. A complete mission replay and controller comfort review are still needed. No hardware frame guarantee or license approval is implied.

### Second implementation checkpoint

The two active Wilhelm exports now use retargeted takeoff, airborne and landing tracks with reduced procedural limb offsets. Studio preserves the source exports and adjusts facial relief and garment skinning offline. Full-body, portrait and side-view inspection covered the revised character. Shoulder folds still look angular in the bind pose. The skeleton retains 62 bones and the face retains 14 shape targets.

Both vehicle approaches now follow the swinging handle. Record tests/run_vehicle_contacts.gd twice at fixed 60 Hz with REQUIEM_REVISION and separate existing REQUIEM_MOTION_OUT directories. Add -- --passenger for a blocked driver door. Studio checks contact windows across all seven cars. Finger-centre distances represent grip alignment, not individual finger collision or shoe penetration.

The terrain suite passes 52 checks. Dry and wet runs climb 20 and 22 cm curbs and reject 24 cm. The measured stopping distances were 0.404 and 0.539 m. Jump apex was 1.047 m over 55 airborne ticks. Injected controller events exercise analog movement and button bindings. Physical comfort and aiming precision remain unverified.

The full chapter run covered 144 dialogue beats and six beach lines. All four accelerated choice runs reached the ending with one paid contract, 45 cash and five replay starts each. Godot reported 25 RefCounted objects during chapter test shutdown. Explicit scene unloading did not clear this warning.

#### Render timing

Forward+ on RTX 3060 at 1280×720, warmed 60-second phases with image writing off. The first process ended during reload. The separate reload probe passed. Other development jobs overlapped these measurements.

| Phase | FPS | p95 ms | Worst ms | Active ride frames / total |
|---|---:|---:|---:|---:|
| Road | 29.96 | 37.71 | 111.23 | 0 / 1798 |
| Taxi | 29.97 | 37.05 | 76.12 | 424 / 1799 |
| Motorcycle | 30.00 | 37.77 | 71.96 | 399 / 1800 |
| Train | 29.28 | 41.93 | 404.63 | 1757 / 1757 |
| Bus | 29.62 | 41.80 | 209.41 | 1778 / 1778 |
| Reload | 29.77 | 41.27 | 127.53 | 0 / 1786 |

No interpolation warnings appeared in these logs. Profile transit stalls in isolation before setting performance targets. Review crowd disappearance at 65 m and return at 57 m from moving cameras.

### Third checkpoint

The chapter test now loads the gameplay script graph before the asynchronous airport scene request. The accelerated replay covered 144 dialogue beats and six beach lines with no ObjectDB shutdown warning. A player camera interpolation warning appeared near reunion. The rendered transit probe did not report that warning.

The terrain worker calculates distant height, vertex and shading arrays. Publication, collision, flora and synchronous restore stay on the main thread. A focus change discards obsolete results. The teardown test found that calling a method on the terrain node locked it during sampling, so the worker now runs a static function and joins on exit. The test compares published vertices with synchronous sampling.

The 1280×720 RTX 3060 Forward+ probe recorded 60 seconds of active travel per service. Train p95 was 40.16 ms and worst frame 114.96 ms. Bus p95 was 42.21 ms and worst frame 114.33 ms. This run used the initial worker before the static callback adjustment. Other jobs overlapped it. The maxima were lower than the previous run but p95 remains above the 33.33 ms frame budget. Studio retains positions and timings for all frames of at least 65 ms.

The controller requires 40% trigger travel and release to 15% before another shot. Injected pressure tests and terrain checks passed 61/61. Hardware comfort is still untested. Portrait review of both exports showed softer shoulder shading. The change blends normals and leaves geometry and joint weights unchanged.
