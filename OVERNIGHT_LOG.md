# Morning review — Requiem to Die For

## Latest local build — island practice and daily life

On `feat/overnight-mechanics-and-quirks` only. Launch **Explore Isla Libre** from the title or use `godot --path . -- --island`. Stay near Central Coach Stop for the practice targets. No push, merge or main edit.

- Meet Inés, Luz, Raúl and Mario. Use E nearby. Watch the bench, exercise and cycling routines and let Inés and Luz converse. Spoken lines use subtitles and facial cues. Drawing equipment or approaching for direct interaction interrupts the exchange. Town contacts also use short work routes, approach responses, clock and weather. Civilians react to nearby visible equipment and blast events, then calm down. The island sandbox is the playable armed context.
- Press **U** to start or end practice. **Z** selects six bouncing timed grenades and **X** selects four impact rockets. Left click uses the selected item. **0** holsters. Facing the reddish crate at the station, left click unarmed for a stamina-costed practice strike. The brick wall collapses, loose props move, the sedan takes damage and nearby blasts can injure Wilhelm. Starting practice again resets ammo and targets. Leaving the survey restores campaign state.
- **Settings → Accessibility → Blood effects** toggles short blood particles on player blast injury. Reduced motion suppresses the flash and camera dip. The sudden noise limiter applies to impacts.
- Reused AmbientNPC, GameState, existing cast and bench, modular poses, HUD toast, dialogue data, HealthSystem, vehicle damage, destructible masonry, movable prop and licensed project audio. New bicycle, equipment and particles are runtime geometry. No external asset files added.
- QA passed 463 individual checks across 12 suites plus Chapter I skip/replay and walk/taxi resume, using Godot 4.8 headless. Node validated 116 dialogue lines. The earlier shutdown warnings in the core, morality, community, impact and resume runners cleared after cleanup changes and reruns. See TEST_PLAN.md for commands.
- Remaining work includes rendered QA, weapon and hand alignment, polished equipment art, detailed civilian injury simulation, character combat AI, obstacle routing beyond short ray checks, traffic, ambient singing, larger schedules, relationships and the wider campaign. The bicycle is NPC-only. Short routes may clip geometry. Station exercises and pedaling are procedural. No graphical performance or production quality claims.

## Earlier baseline

Local branch `feat/overnight-mechanics-and-quirks` starts at `043452f` on gameplay-mechanics. No remote writes, merges or changes to main. [Development handover](DEVELOPMENT_HANDOVER.md) covers the starting build and broader roadmap. The newer regional travel work on main remains separate.

## Commit list

Run `git log --oneline 043452f..HEAD` for the full list including the log commit itself.

```
6250f4c Occasionally hush ambience during stillness and restore it across transitions
261736f Remember long visits locally and recall them on the next greeting
4213c33 Let neighbors quietly acknowledge repeated greetings through ambient dialogue
c2f1745 Add reduced-motion-aware camera and sound feedback for hard landings
7e5230e Offer optional stamina-based guard and counter timing practice near the neighbor
d6daa17 Buffer jump input through ordinary landings and clear stale requests
6e5f682 Document Godot architecture, branch differences, tested gameplay and mechanics roadmap
```

## Review route

Launch Godot 4.8 with F5. Reach the on-foot neighborhood in Chapter I. Settings for the three ambient features are under `quirks` in `data/ambient_dialogue/puerto_solis_ambient.json`. Change a boolean to false and restart to disable it. Use a fresh profile for repeat testing.

1. Press Space just before landing on a low step. The controller retains the request for 120 ms and spends stamina once. Landing recovery, low stamina, crouch, carrying, water, pause and mode changes suppress the request. A damaging fall produces an 180 ms camera dip and soft footstep. Compare reduced motion and sudden sound settings.
2. At the neighbor near X 13, Z 20.5, look for the practice prompt. With neutral or warm standing, press B to start, then B, T, B within two seconds per cue. Each response costs four stamina. Check retry after a miss, timeout or insufficient stamina. E still greets. A checkpoint stores the highest streak in practice_best. This is a non-contact timing exercise. It never sets combat authorization.
3. **Familiar hour** (`familiar_hour`). Greet the same ordinary neighbor three times with gaps of at most 12 seconds. The third greeting gets a weary aside once per neighbor. Optional quest dialogue and guarded responses take priority.
4. **Long wait** (`long_wait`). Stand still beside the same nearest neighbor for 20 seconds, walk away and repeat. Greet them for a comment about melting ice. The second neighbor at X 25.5, Z 21 keeps separate memories. Counts and replies persist through normal checkpoint saves. These observations use nearest interaction distance without a separate sightline test.
5. **Missing tide** (`missing_tide`). Stop on foot for 24 seconds with ambience playing. A single roll at 12% briefly lowers the ambience channel for four seconds. Move and stop again to retry. Set quiet_chance to 1.0 for manual QA, then restore 0.12. A new cue or mode change restores normal volume.

## Reuse decisions

- Kept the existing Godot 3D physics loop and player inputs. The template's TypeScript and 2.5D assumptions do not apply here.
- Extended existing landing recovery, health signals, camera accessibility scale and SFX limiter. Existing wall destruction already owns dust effects.
- Reused interaction prompts, stamina and checkpoint flags for practice. No new combat permissions, global time scaling or competing save system.
- Extended the existing ambient JSON, DialogueManager and neighbor controller. New lines carry emotion and delivery metadata. No generated voice or additional assets.
- Used bounded per-neighbor story flags for trivial habits, keeping the morality evidence ledger separate.
- Reused AudioManager's ambience player to preserve voice, music and settings.
- Selected three optional behaviors. Animal AI, full melee with authored contact poses, hitstop, further collision work, flight, war and the other roadmap systems remain open. Review whether B/T should be rebindable and whether the neighbor should have a specific story connection to training.

## Verification

Each gameplay increment ran Node validation plus targeted Godot headless tests in fresh Linux user-data directories. The first quiet-event test caught repeated rolls. Fixed the observer timer and allowed the dummy mixer real time to release its stream. Final Godot 4.8 runs passed 439 checks across nine suites. Core logged a CanvasItem RID and two ObjectDB instances at shutdown despite exiting successfully. No claim of leak-free operation. Chapter I skip/replay reached CH01_COMPLETE. The runner measured 53 loop frames averaging 11.94 ms during concurrent headless testing. Rendered performance, placement, prompt visibility in the live camera and audio mix still need native review. No graphical export tested.

```sh
node tools/validate_project.mjs
for suite in run_overnight run_physics_tests run_tests run_campaign_tests run_morality_tests run_community_bonds run_menu_flow run_hud_atlas run_island_atlas; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 --script "res://tests/$suite.gd" || exit 1
done
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 --script res://tests/run_chapter_one.gd -- --skip --replay
git diff --check 043452f..HEAD
```

| Overnight | Physics | Core | Campaign | Morality | Community | Menu | HUD | Island |
|---|---|---|---|---|---|---|---|---|
| 25 | 85 | 63 | 53 | 72 | 40 | 27 | 33 | 41 |

### Additional feature and QA commits since the first overnight log

```
31ee1d1 Drain scene audio and free detached pause UI in regression runners
7de1a99 Release effect audio before the headless island teardown
f96a0f1 Add a stamina-costed practice strike with timed contact and prop feedback
6223e5a Let Inés and Luz converse and interrupt their exchange on danger
8b77481 Populate Central Coach Stop with four responsive residents and a procedural bicycle
b78a62a Add opt-in island grenade and rocket practice with swept collisions and ammo
662001f Connect authorized blast feedback to health, vehicles, debris and accessibility
23b4ae5 Give town contacts local routines, proximity responses and alarm recovery
```
