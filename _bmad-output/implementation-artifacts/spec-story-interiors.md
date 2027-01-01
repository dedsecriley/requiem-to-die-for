---
title: Everyday life in Puerto Solís story interiors
type: feature
created: 2026-12-29
status: done
baseline_commit: 185ae883c76ef477befad7bf9769e2e7328a4f5e
context: [AGENTS.md, OPENING_PLAN.md]
---

<frozen-after-approval reason="human-owned intent">

## Intent

Wilhelm’s bungalow, Mateo’s spare room and Dr. Ruiz’s clinic currently serve scripted scenes. Complete them as connected, furnished spaces Wilhelm can explore and use repeatedly without breaking Chapter I. A player should be able to walk from the street to a chair, sit down, get back up and leave without clipping, losing control or advancing an unrelated objective.

## Boundaries & Constraints

**Always** preserve 1976 styling, Wilhelm’s conduct, existing voices and cast, mission order, camera framing, save compatibility and accessible prompts. Keep activities optional. Use registered assets and in-engine geometry first.

**Ask first** before changing the story, adding mandatory objectives or replacing the save format.

**Never** expose patient records, turn therapy into combat, import unverified assets or require real-time waiting for mission progress.

## I/O & Edge-Case Matrix

| Scenario | Input | Expected behavior | Recovery |
|---|---|---|---|
| Competing prompts | Use near an active objective and a chair | One visible prompt and one action, story takes priority | Reevaluate when walking away |
| Blocked exit | Stand beside moved furniture | Find clear ground near the seat | Keep the seated pose and allow retry if surrounded |
| Door obstruction | Close on Wilhelm | Stop before contact | Allow reopening |
| Inaccessible item | Use through a wall | No prompt or state change | Recheck after entering |
| Restore | Reload or replay during exploration | Restore object states and safe player position | Use defaults for absent keys in old saves |
| Routine interruption | Start or skip a cinematic while an NPC is busy | Hand control to the scene | Resume appropriate routine after release |

</frozen-after-approval>

## Code Map

- `scripts/world/puerto_solis.gd` builds the bungalow and clinic. The clinic currently lacks its south wall.
- `scripts/world/chapter_sets.gd` stages Mateo’s room, supper and overnight lighting.
- `scripts/main/chapter_play.gd` clears the default interaction list at startup and controls objectives, cinematics, replay and checkpoint payloads.
- `scripts/character/player_controller.gd` selects nearby objects and controls sitting, sleeping and camera collision.

## Tasks & Acceptance

- [x] `scripts/world/puerto_solis.gd` and `scripts/world/chapter_sets.gd` add a bungalow bathroom and wardrobe, Mateo’s kitchen, bathroom, living and sleeping spaces, clinic reception, consultation area, desk and filing cabinets. Provide working doors, operable windows, lighting, fixtures and solid furniture.
- [x] `scripts/world/hinged_door.gd`, `scripts/world/interaction_anchor.gd` and `scripts/character/player_controller.gd` handle obstruction, reach, seat alignment, safe exits and third-person camera clearance.
- [x] `scripts/world/interior_activities.gd` and `scripts/main/chapter_play.gd` support repeatable sitting, sleeping, preparing and eating food, washing, reading and wardrobe use. Give Mateo and Ruiz short location-specific routines between scripted appearances. Persist relevant object changes through chapter saves.
- [x] `scripts/ui/navigation_data.gd` update walls, fixtures, doorway thresholds and labels to match the built spaces.
- [x] `tests/run_story_interiors.gd` exercise the matrix, actual player movement, camera sweeps, input, save restoration and repeated use. Record timings and limitations in `PROGRESS.md` and commit a playable checkpoint.

**Acceptance criteria**

- Given each street entrance, when Wilhelm walks through every room and back, then his body and camera clear doorways and respect closed walls and furniture.
- Given free movement, when Wilhelm uses each available activity twice, then the pose, sound or visible object change matches the action and control returns safely.
- Given an older checkpoint, when the player resumes and completes Chapter I, then all five missions, choices, subtitles, replay and skip remain functional.

## Spec Change Log

## Verification

Run `.tools_cache/godot --headless -s tests/run_<suite>.gd` with isolated save directories for story_interiors, physics_tests, navigation, chapter_navigation, chapter_resume, chapter_one and flores. Inspect in-engine daylight and night views, seat and bed alignment, therapy shots, and overnight staging. Measure graphical frame times, rebuild the local pack and verify launch.

## Suggested Review Order

- Chapter setup
  [chapter_play.gd:57](../../scripts/main/chapter_play.gd#L57)

- Activity registration and persistence
  [interior_activities.gd:36](../../scripts/world/interior_activities.gd#L36)

- Shared room geometry
  [story_rooms.gd:54](../../scripts/world/story_rooms.gd#L54)

- Hinge obstruction
  [hinged_door.gd:58](../../scripts/world/hinged_door.gd#L58)

- Safe exits
  [interaction_anchor.gd:52](../../scripts/world/interaction_anchor.gd#L52)

- Player movement checks
  [run_story_interiors.gd:63](../../tests/run_story_interiors.gd#L63)
