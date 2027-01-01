# Local review after the zipline checkpoint

Use Godot 4.8 stable. Work from the game folder containing project.godot. Keep the separate game-studio checkout outside the Godot project and leave it unchanged. Inspect local git status before editing. Keep changes on a feature branch and do not push.

## Play the route

Launch with godot --path . -- --island or choose Isla Libre on the title screen. From the default spawn walk 27 m west and 24 m south. Climb the left ladder with E and W, then release W at the deck. Walk to the middle of the rear rail opening. Press E when Ride zipline appears. The trolley should descend, brake and release near the ground. Wait for it to return before trying another ride.

## Antigravity tasks

1. Record side and first-person views at launch, midpoint and landing. Inspect hand placement, head clearance, leg posture, trolley alignment and camera clipping. In scripts/world/zipline.gd compare the two wrist targets with actual wrist transforms after IK. Adjust grip height or animation within normal joint reach. Add a dedicated suspended leg pose and blend the landing in scripts/character/field_pose.gd if needed.
2. Verify E release halfway through carries the rider forward and down. Inspect the approach to the rail and make sure the capsule clears both uprights. Add a test for any observed regression. Preserve the swept collision and never assign a new player position to fix clipping.
3. Inspect the local game-studio collection with the read-only tool below. Look for permitted climbing clips, cable hardware, wood textures and a trolley. Review source licenses and LFS status before importing individual assets. Keep collision geometry separate. Document chosen sources and edits in ASSET_REGISTRY.json and LICENSES.md.
4. Run tests/run_zipline.gd at 30, 60 and 120 fixed FPS, then the water, climbing and eight baseline suites with isolated save directories. Record observed results and graphical limitations in PROGRESS.md.

PowerShell from the game checkout, with Python installed:

    $source = Join-Path $HOME 'Downloads\Requiem-Antigravity\Requiem\game-studio'
    py -3 tools/audit_external_assets.py "$source" --output "$HOME\Downloads\requiem-inventory.json"

Review the report before sharing it. It contains filenames, hashes and candidate licenses, not media files. Share only approved assets and license files.

## Checkpoint 5 • Sierra del Viento

Open Isla Libre in Godot 4.8. Use Mountain Coach Stop (9, -611). Walk east toward the first amber post at (40, -624), follow the line to (440, -704) and walk back. Capture the trail entrance, steepest bend and top at sunrise and midday. Check the tread against the foot bones, gravel/grass boundary, tiling and transitions at x=256. Check camera and terrain visibility when driving in from Cloud Hill. Keep all existing roads intact. If an approach feels too steep, adjust trail_z or the grade in highlands.gd, preserving road clearance. Inspect grass/stone joins on both sides of the trail. Run tests/run_highlands.gd and all traversal suites before committing. For local asset upgrades, inventory game-studio, review rights and prefer matching licensed highland foliage. Keep its source checkout read-only.

## Living island geography 5.1–5.3

Work in feat/living-island-geography. Keep Stage 4 deferred. Use Godot 4.8 stable with a disposable user data directory. Do not push.

1. Reimport from the project root with `godot --headless --editor --path . --quit`. Run `godot --path . -- --island` with the graphical renderer. Review console messages for shader errors. Inspect a palm near the coast and a leafy grove near X -54, Z -505. Confirm the base stays fixed in wind, leaf colors and brightness look natural and the player cannot walk through a trunk or solid rock. Shrubs should allow passage.
2. Follow the 21 amber posts from X 40, Z -624 to the summit X 440, Z -704. Jog both ways. Look for foot sliding, changes in speed on a contour, camera clipping and holes near X 256. Test variable frame rates. Inspect lighting at noon and dusk. Compare visual bounds to Debug > Visible Collision Shapes. Record exact XYZ and a screenshot for any mismatch.
3. Drive from the training yard across chunk boundaries, turn around, then reload. Check the parked car, range, tower, gazebo, coach stops and path clearance. Capture profiler frame times during chunk loads and GPU cost for distant foliage. Investigate sustained stutter before increasing density. Collision is synchronous and distance culling currently works per batch.
4. After fixes, run `godot --headless --fixed-fps 60 --path . --script tests/run_ridge_walk.gd` and repeat with run_island_flora.gd and run_highlands.gd. Inspect logs for ERROR even on success. Keep new art registered. Record changes and real measurements in PROGRESS.md.

Linux preview reproduction uses both run_highlands.gd and run_island_flora.gd with `-- --export-relief` after each script path, followed by `blender -b -P tools/render_highlands.py`. Re-export both before rendering. Blender uses separate lighting, flat ocean and simplified materials. It omits roads, posts, HUD and gameplay actors.

## Stage 5.4–5.5 — Río Esperanza

Use feat/isla-freshwater and preserve the worktree. Keep Stage 4 deferred. Run the Godot 4.8 editor import and launch Isla Libre. Use a disposable save. From Mountain Coach Stop walk northwest towards the spring. Coordinates below are world X and Z in metres. Use the remote inspector to locate issues and record video, render settings, frame times and XYZ. Do not push.

1. Follow the stream from (-38, -744) to the lip at (-64, -744). Inspect the drop from a bank. Check foam, mist, noise falloff, rock collision and the pool at (-78, -744). Check that the falling sheet cannot be climbed by swimming.
2. Follow the river west. Swim and dive at the lake, checking the camera above and below the waterline in both views. Verify the ocean does not show through the bed. Save and reload underwater. Swim against the flow in the outlet and compare stamina with the same trip downstream.
3. Cross the timber footbridge along Z at X -364. Walk across the shallow ford at X -480, checking current and footing. Inspect shorelines at X -256 and -512 during chunk changes. Follow the mouth to X -720 and check for cracks or stranded objects.
4. In a disposable APPDATA and XDG_DATA_HOME directory, run godot --headless --fixed-fps 60 --path . --script tests/run_esperanza.gd and repeat for run_water_traversal.gd, run_island_flora.gd, run_ridge_walk.gd and run_highlands.gd. Inspect logs even when exit codes are zero. Profile streaming before increasing density.

To regenerate the two Linux Blender previews, run the highlands, island_flora and esperanza suites with -- --export-relief and then blender -b -P tools/render_highlands.py -- --river. These are mesh studies with separate lighting and material approximations. They omit the bridge, runtime particles, driftwood and game cameras.

## Stage 5.6 — Coastal gameplay

Open feat/isla-coast with Godot 4.8 stable. Keep Stage 4 deferred. Preserve local edits, use disposable saves and do not push.

1. Run godot --headless --editor --path . --quit and godot --path . -- --island. Inspect the eastern headland from X 1300, Z 260 facing west and the southern beach near X 0, Z 900. Check wet sand, cliff collision, transparent foam, grid motion and pop-in from both cameras. Inspect the Río Esperanza mouth near X -720, Z -787. Compare the waterline at 17.5 and 23.5 game hours.
2. Walk from the south beach into deep water. Hold C to dive and Space to surface. Test exhaustion, passive drift, fast water entry and camera changes. Check chest, arm and ankle poses and confirm the Atlas pauses movement. Look for any abrupt visibility change at the river mouth.
3. In the sandbox drive Mateo’s sedan and a fleet car off the beach into deep water. Confirm loss of power, sinking and air loss. Use F before reaching the bottom. Test a blocked driver side, a steeply tilted vehicle and underwater escape with minimal HUD. Verify free movement, camera, collisions and breath after exit. Check parked-car retention after coach travel.
4. Run tests/run_coast.gd, run_water_traversal.gd, run_esperanza.gd, run_island_atlas.gd and run_physics_tests.gd with godot --headless --fixed-fps 60 --path . --script and a fresh APPDATA and XDG_DATA_HOME for each. Check console errors as well as exit codes. Profile GPU time, memory and chunk crossing latency at 1080p. Record actual results and fixes in PROGRESS.md.

Linux preview reproduction uses godot --headless --path . --script tools/export_coast.gd followed by blender -b -P tools/render_highlands.py -- --coast. This renders a snapshot with separate lighting and depth colors. Runtime animated surf, camera effects and HUD require in-engine review.

## Integration check after Stage 5.6

Use the cumulative fix/isla-integration branch once. Save local work before switching. Open the project in Godot 4.8 and let imports finish. Inspect all five character skins and the workshop and stucco walls for missing textures. After a Chapter I cinematic, equip a pistol with 5. Press R with a full magazine, then during a reload. Neither should replay the cinematic. Holster with X and verify R replays an available cut. Enter and exit parked cars with E and F, checking for immediate re-entry or doubled wheels. Run `node tools/validate_project.mjs` after asset changes.

## Mission 1 revision

Use the feat/mission-one-revision branch and start Chapter I. Review MISSION_1.md for the scene script and remaining production work. Play the airport-to-hospital route once without skipping. Confirm E only skips one scene and never advances an adjacent interaction. Check the glasses and photo in third person, bath spray height, clock movement, hand contact during the hug and fight, and cockpit and curb clearances. Confirm the courier leaves and Mateo finds only Will. Repeat from a checkpoint after collecting the $45. The OGG files in m1_temp are synthesized guide performances. Use a fresh temporary save profile for tests/run_mission_revision.gd and tests/run_chapter_one.gd with -- --clearance --replay.
