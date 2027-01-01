# Test results

Environment: Godot 4.8.stable.official.6b1d9928d, headless Linux, fresh disposable user profiles. The fixed-fps runs accelerate deterministic simulation; they are functional tests, not graphics benchmarks. All listed exit codes are 0 unless noted.

| Test | Result |
|---|---|
| tests/run_opening_flow.gd | 29/29 checks: 30 FPS enforcement, 60 Hz physics, first-boot studio, back during load, consent, resource readiness, direct memory, bounded gaze and reduced motion, no launch blast, short tap vs hold skip, no input bleed, world suspension, exact credits, title action, airport and save checkpoint. |
| cinematics/opening/tests/test_opening_cinematic.gd | 86/86; serial verbose rerun passed cleanly. Includes existing animation and camera checks, timing, title mix and three quality profiles. |
| tests/run_menu_flow.gd | 27/27; including confirmed new game gate, pause/resume, save, load/manual checkpoint. |
| tests/run_tests.gd | 63/63 |
| tests/run_physics_tests.gd | 85/85 |
| tests/run_campaign_tests.gd | 53/53 |
| tests/run_skip_key.gd | E skip and state restore passed (recovered branch mapping). |
| tests/run_island_atlas.gd | 48/48 |
| tests/run_daily.gd | 0 failures |
| tests/run_chapter_one.gd | Full five missions; 65 dialogue beats + 6 beach lines; 45 cash, 1 contract, ending flags; exit 0. |
| tests/run_chapter_one.gd -- --walk --drive --replay | Full route with simulated input-based walking/driving and replay checks; 3252 frames, 71 dialogue/beach lines, payment and completion flags; exit 0. |
| Import | Godot editor headless import and project parse completed with no script errors. |
| Unfixed wall-clock profiling | Both baseline and branch exit 0; see Performance_Report.md. |

A prior full-chapter attempt waited for controller A because the title's UI action matching was not explicit; added direct joypad A activation and bounded arrival wait. Both subsequent full runs passed.

Exit cleanup: headless menu/opening-flow tests logged 12–13 ObjectDB instance shutdown warnings; one concurrent opening test logged an exit resource warning. The serial verbose opening suite completed without those warnings. They are reported, not silently treated as clean runtime verification. No new fatal test failures remain. No rendered UI screenshot, listening test, real controller hardware, exported Windows playable build or actual GPU frame-time measurement is claimed. Threaded request handling and scene transition logic are tested; slow physical storage and render shader warm-up remain manual acceptance tests. Newer remote main patch was checked for textual applicability against genuine fetched Git blobs, not runtime tested as a whole.

## Reproduction

Run from repository root, using an isolated data directory (Linux/macOS) and Godot 4.8:

    godot --headless --editor --import --quit
    XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 60 --script tests/run_opening_flow.gd
    XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 60 --script cinematics/opening/tests/test_opening_cinematic.gd
    XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 60 --script tests/run_menu_flow.gd
    XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 60 --script tests/run_chapter_one.gd -- --walk --drive --replay
