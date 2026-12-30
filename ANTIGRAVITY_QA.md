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
