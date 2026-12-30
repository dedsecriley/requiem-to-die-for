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

## HUD and town atlas
Run `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 60 --script res://tests/run_hud_atlas.gd`. Verify cinematic gating, opening/closing with keyboard, actual physics pause, live coordinates, region/category filtering, zoom/pan/recenter, route leg calculation, removal, objective isolation, health/stamina bounds and canonical discovery serialization. Also run existing Chapter I and legacy navigation, core, physics, campaign, morality and opening suites. Manual graphical check: open the atlas on foot and while driving at 1280×720 and a larger window; review sidebar scrolling and focus, drag/zoom, label clipping, and contrast. Confirm M/Esc/H restore correctly and cinematics never display the atlas.

### Title and pause menus
Run on a disposable save profile: `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 60 --script tests/run_menu_flow.gd`. Verify title/any-key, empty Continue, settings persistence/live backdrop, content notice, opening/arrival freeze, movement freeze, nested atlas, manual records, cancelled exit, title return and load. Manually review at 1280×720, 1920×1080 and smaller window sizes; check logo readability, keyboard/controller focus, title artwork crop, optional diorama composition, settings scroll, pause contrast and audio continuity. Verify web export separately; fullscreen and vsync are desktop settings.

### Community Bonds — Mechanic 01
`XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 60 --script tests/run_community_bonds.gd`. Verify optional request, paused choice/cancel, peaceful and coercive branches, G return and pickup, carry pose/movement, checkpoint restore, earned/forfeited refreshments, one-time consumption, direct/nearby/blocked/unaware witnesses, sourced report, authorization-safe future combat stats, no side quest override of the main objective. See docs/mechanics/01-community-bonds.md.

## Living world and island practice
Use Godot 4.8 on a disposable profile. Run from the project root.

```sh
for suite in run_living_world run_practice run_impacts run_island_atlas run_community_bonds; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 --script "res://tests/$suite.gd" || exit 1
done
```

Near Central Coach Stop check sitting, jogging, exercise, conversation, bicycle ground contact and response to E. Start U practice, check immediate cancellation of ambient speech and individual retreat. Confirm 0 holsters, the crate responds to one close strike and a distant swing misses, shots consume ammo, a rocket breaks masonry and a grenade bounces and expires. Test reduced motion, blood option, sudden sound limiter, turning off practice, getting in a car, travel, pause and returning to title. Inspect overlay placement, camera aim, rig poses, clipping and obstacle avoidance in a rendered build. Check the campaign remains peaceful and unchanged after exit.
