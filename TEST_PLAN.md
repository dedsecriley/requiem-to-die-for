# TEST_PLAN.md — Requiem to Die For Verification & Regression Plan

## 1. Automated Static & Data Validation (`tools/validate_project.mjs`)
- Verify all 13 permanent design documents exist and are non-empty.
- Validate `data/dialogue/mission_01/*.json`: unique stable dialogue IDs, required fields present (`dialogue_id`, `character_id`, `spoken_text`, `subtitle_text`, `emotion`, `vocal_intensity`, `delivery_speed`, `pause_duration`, `facial_expression`, `gesture`, `camera_ref`, `audio_resource`, `localization_key`, `cinematic_event_trigger`).
- Validate canonical protagonist constraints: zero profanity, alcohol/drug/smoking acceptance, or abusive language in any `char_wilhelm` dialogue line.
- Validate `data/cinematics/mission_01/*.json`: all referenced `dialogue_id` values exist; every sequence defines an `end_state` for deterministic skip restoration.
- Validate `ASSET_REGISTRY.json`: every asset file under `assets/` is registered with source and license.

## 2. Automated Headless Godot Tests (`tests/run_tests.gd`)
Run via `godot --headless --path . --script res://tests/run_tests.gd`:
- `test_mission_state_machine`: Prologue → Gameplay → Epilogue → Complete transitions, objective updates, checkpoint restoration.
- `test_cinematic_skip_and_restore`: Skipping a cinematic cleanly restores actor positions, camera, input mode, and mission beat.
- `test_accessibility_settings`: Nightmare intensity, sudden-noise limiter, reduced motion, subtitles, and volume buses update and persist correctly.
- `test_save_load_roundtrip`: Save and reload preserves mission state, relationships, and transforms.
- `test_ambient_dialogue_cooldowns`: Weighted selection avoids immediate repetition and respects period/canon rules.
- `test_no_unprovoked_npc_combat`: Verify `GameState.combat_authorized == false` blocks NPC offensive combat initiation.

## 3. Live Visual & Gameplay Inspection
- Launch Godot build and play Mission 01 end-to-end:
  - Prologue (7 beats: homecoming → house → nightmare → awakening → adjustment → therapy → Mateo reunion).
  - Gameplay (7 beats: neighborhood exploration → companion walking → optional civilian/shop talk → reach car → enter car → coastal road drive → reach viewpoint).
  - Epilogue (6 beats: past → future → business proposal → workshop agreement → Warsaw Motor Works foreshadowing → Mission 02 handoff).
- Inspect character proportions, facial expressions, foot contact, hand/glasses alignment, vehicle handling, camera collision, subtitles, and FPS telemetry.

## Campaign regression

Run `godot --headless --path . --script res://tests/run_campaign_tests.gd` after
asset import. It uses a process-specific slot. Check the opening handoff,
completion button, legacy workshop spawn, objective and vehicle restoration,
natural and skipped replay, unchanged slot bytes and one-time rewards.
For manual verification, quit and resume at each station, then drive the route
and confirm the workshop objective stays visible while driving.

## The War Within Morality Automated Suite (`tests/run_morality_tests.gd`)
- Verifies Humanity & Regression `0–100` bounds, duplicate `event_id` rejection, self-defence/wartime/scripted/nightmare exclusions, witness-scoped vs. unwitnessed NPC reactions, all 5 Regression combat threshold tiers, non-stacking base-value calculation, unchanged projectile damage, `combat_authorized` enforcement, prohibited-substance rejection, cinematic preview isolation, full Doña Rosa produce-crate-to-fruit-basket vertical slice, Save/Load round trip, legacy `1.1.0` save compatibility, and essential mission NPC softlock prevention (`72/72` assertions).
