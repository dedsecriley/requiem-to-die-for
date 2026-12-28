# Proposal

## Why

The owner has replaced the Mission 01 story. Wilhelm now lands at the airport, rides home through the town to an empty house, collapses from exhaustion into a war nightmare, sees Dr. Ruiz, and spends the day with his old friend Mateo — a countryside shopkeeper — ending with the idea of a custom-car garage and a night at Mateo's because he does not want to face the nightmares alone. Puerto Solís becomes a fictional town in Puerto Rico. The current Mission 01 (ferry terminal, cold-open nightmare, drive to the scenic overlook) no longer matches.

## What Changes

- **BREAKING** Mission 01 story order: arrival → taxi ride through town with a melancholy song → empty house and photographs → collapses asleep → war nightmare → waking → therapy → reunion at Mateo's shop. The wartime-memory cold open moves to after he falls asleep.
- **BREAKING** Mission 01 gameplay becomes a beach stroll with Mateo followed by driving to Mateo's home. The scenic-overlook destination is retired from Mission 01.
- New Mission 01 epilogue at Mateo's home: the custom-car garage idea and Wilhelm staying the night.
- Prologues can be split into several scenes, each skippable and each saved as a checkpoint.
- Optional walk-and-talk lines during gameplay that never stop the player.
- Puerto Solís is stated to be in Puerto Rico in 1976: bilingual signage, cars driving on the right, left-hand-drive vehicles. The sedan becomes left-hand drive.
- Canon updates: Mateo becomes a countryside local shop owner who loves cars; Dr. Ruiz helps Wilhelm recognize his condition using 1976 terms only.
- Out of scope: reworking Mission 02 and later missions around the custom-car garage. Mission 02 keeps working and is adjusted in a later change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `mission-prelude-before-storm`: new prologue order, beach and drive gameplay, Mateo's-home epilogue, new completion flags.
- `campaign-progression`: prologues made of several skippable, checkpointed scenes.
- `save-and-checkpoints`: Continue resumes at the saved prologue scene.
- `npc-conduct`: Mateo's companion behaviour for the beach stroll and drive.
- `dialogue-and-voice`: optional walk-and-talk lines during gameplay.
- `vehicle-driving`: the driver sits on the left.
- `puerto-solis-world`: Puerto Rico setting, new locations (airport, Mateo's shop, beach, Mateo's home).

## Impact

- Data: `data/campaign/campaign_manifest.json` (Mission 01 runtime), `data/cinematics/mission_01/*`, `data/dialogue/mission_01/*`, `VOICES_PLAN.json`.
- Code: prologue-scene sequencing in `scripts/main/main.gd` and `scripts/autoload/mission_manager.gd`; Mission 01 gameplay setup and arrival trigger in `scripts/missions/mission_01_world.gd`; new locations in the world scripts; sedan model orientation and cockpit cameras.
- Tests: Mission 01 assertions in `tests/run_tests.gd` and `tests/run_campaign_tests.gd` that name the old sequences and lines.
- Docs: STORY_BIBLE, CHARACTER_BIBLE, WORLD_BIBLE, ROADMAP, CINEMATIC_DIRECTION, the Mission 01 screenplay, and AGENTS.md's setting line.
- Assets (via game-studio): airport, countryside shop, beach, Mateo's house, framed photographs, a melancholy period-style instrumental, new voice lines.
- Depends on `establish-baseline-specs` being archived first, because every capability here modifies a baseline spec.
