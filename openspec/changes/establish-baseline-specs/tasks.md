# Tasks

Each verification task fills that capability's rows in `coverage.md` (columns: scenario, source, evidence, commit, result). A task is done when every scenario of the capability has a row with source "test", "probe", "manual" or "untested", and every mismatch with the spec is either corrected in the spec or added to the gap table in design.md. No game code changes in this change.

## 1. Setup (Producer)

- [ ] 1.1 Create `coverage.md` in this change with one row per scenario across all 13 specs, and verify the row count equals the scenario count reported by `openspec show establish-baseline-specs --json`
- [ ] 1.2 Record the baseline run: commit hash, Godot version, and the pass counts of the three test suites and the validator, and verify they match 63 / 80 / 52 and "ALL VALIDATION CHECKS PASSED"

## 2. Campaign and missions (Gameplay → QA)

- [ ] 2.1 Verify `campaign-progression` scenarios against `mission_manager.gd`, `main.gd`, `hud_controller.gd` and the run_tests/run_campaign_tests assertions, and fill their coverage rows
- [ ] 2.2 Verify `mission-prelude-before-storm` scenarios, using the studio route log (`phase1/logs/route.log`) for the viewpoint trigger, and fill their coverage rows
- [ ] 2.3 Verify `mission-rust-and-daylight` scenarios against the workshop checkpoint, tool-lid, parts and duplicate-reward checks in run_campaign_tests, and fill their coverage rows
- [ ] 2.4 Play Mission 01 and Mission 02 once on desktop from a fresh save, recording each manual-step observation and a capture link in coverage.md

## 3. Player and vehicle (Gameplay → QA)

- [ ] 3.1 Verify `vehicle-driving` scenarios against `classic_vehicle.gd` and the physics suite, run the flat-ground drive probe for steering side and braking, and fill their coverage rows
- [ ] 3.2 Drive the sedan on the real route from the market to the viewpoint with each camera, recording handling, exit placement and gauge behaviour as manual rows
- [ ] 3.3 Verify `player-locomotion` scenarios against `player_controller.gd` and fill their coverage rows, marking speeds, jumping, swimming and interaction selection as untested where no assertion exists
- [ ] 3.4 Verify `player-health` scenarios against `health_system.gd` and the physics suite health assertions, and fill their coverage rows

## 4. Save, cinematics, dialogue and accessibility (QA)

- [ ] 4.1 Verify `save-and-checkpoints` scenarios against `save_manager.gd`, `main.gd` continue routing and the campaign suite replay checks; test the corrupted-save scenario manually with a scratch user directory, and fill their coverage rows
- [ ] 4.2 Verify `cinematics` scenarios against `cinematic_director.gd` and the skip/restore and reduced-motion assertions, and fill their coverage rows
- [ ] 4.3 Verify `dialogue-and-voice` scenarios against `dialogue_manager.gd`, `audio_manager.gd`, `ambient_npc.gd` and the validator's canon check, and fill their coverage rows
- [ ] 4.4 Verify `accessibility-settings` scenarios against `accessibility_manager.gd` and the HUD settings panel; change music volume, restart and record the result as a manual row

## 5. NPCs, assets and world (World design, Acquisition → QA)

- [ ] 5.1 Verify `npc-conduct` scenarios against `game_state.gd`, `ambient_npc.gd`, the companion and the no-unprovoked-combat assertion, and fill their coverage rows
- [ ] 5.2 Verify `asset-provenance` scenarios by reconciling `ASSET_REGISTRY.json`, `LICENSES.md` and every `res://` reference, and fill their coverage rows with the counts found
- [ ] 5.3 Verify `puerto-solis-world` scenarios against `mission_01_world.gd`, `coastal_landscape.gd` and the landscape checks, compare captures with the studio art checklist (`phase1/art.md`), and fill their coverage rows

## 6. Review and hand-off (Producer → owner)

- [ ] 6.1 Correct any spec text that disagreed with observed behaviour, move doubtful behaviour into the gap table, and verify `openspec validate establish-baseline-specs --strict` passes
- [ ] 6.2 Add a line to the game-studio `plan-local-game-studio` design noting which game capabilities studio tasks 7.x affect, and verify each 7.x task names one
- [ ] 6.3 Summarize untested scenarios and gaps G1–G8 for the owner, with one proposed follow-up change per gap, and record the owner's decisions in design.md

## Workflow follow-up

- Archive the change after the owner reviews the specs and coverage matrix.
- Propose follow-up changes from the gap table, starting with driving tests (G4) and Mission 03 (`mission-harbor-timetable`).
