# ARCHITECTURE.md — Requiem to Die For Technical Architecture (Godot 4.x)

## Engine & Rendering
- **Engine**: Godot 4.x (GDScript, strict static typing where practical).
- **Renderer**: Forward+ (with Compatibility fallback supported by standard PBR `StandardMaterial3D` assets).
- **Coordinate System**: Godot standard right-handed Y-up, 1 unit = 1 meter.

## Autoload Singletons (`scripts/autoload/`)
1. `GameState`: Global campaign flags, relationship scores (`mateo`, `elena`, `community`), Warsaw Motor Works state, combat authorization flag (`combat_authorized = false` by default), active location, and player mode (`CINEMATIC`, `ON_FOOT`, `IN_VEHICLE`, `MENU`).
2. `AccessibilityManager`: Persisted accessibility settings (`subtitles_enabled`, `subtitle_scale`, `dialogue_volume`, `music_volume`, `sfx_volume`, `nightmare_intensity`, `sudden_noise_intensity`, `screen_distortion`, `camera_shake`, `reduced_motion`, `content_warnings_seen`). Applies audio bus gains and visual shader/camera multipliers live.
3. `AudioManager`: Manages `Master`, `Dialogue`, `Music`, `SFX`, `Ambience` buses with peak limiting, crossfading musical cues, ambient soundscapes, and spatial SFX.
4. `DialogueManager`: Loads `data/dialogue/**/*.json` and `data/ambient_dialogue/**/*.json`, resolves stable dialogue IDs, enforces canonical character rules, drives subtitles, voice playback, and facial/viseme signals.
5. `CinematicDirector`: Executes data-driven JSON cinematic timelines (`data/cinematics/**/*.json`), controlling dedicated `Camera3D` rigs, actor blocking, animations, expressions, lighting transitions, music cues, skip/restore, and replay.
6. `MissionManager`: Drives the 3-phase mission state machine (`PROLOGUE` → `GAMEPLAY` → `EPILOGUE` → `COMPLETE`), tracks objectives, checkpoints, and 16-mission campaign dependencies from `data/campaign/campaign_manifest.json`.
7. `SaveManager`: Atomic JSON save/load under `user://saves/`, storing mission checkpoint, player/vehicle transforms, relationship states, health, clock and weather.
8. `Diagnostics`: Toggleable (`F3`) performance & state HUD (FPS, frame ms, active mission/phase/beat, player coords, draw calls, memory).

## Gameplay & Scene Subsystems
- **Character System (`scripts/character/`)**:
  - `PlayerController` (`CharacterBody3D`): camera-relative movement, smooth rotation, walk/jog/sprint, interaction ray/area query, `SpringArm3D` collision avoidance, surface-aware footstep audio.
  - `CharacterRig` (`Node3D` wrapping rigged GLB `Skeleton3D` + `AnimationPlayer` + `AnimationTree`): interchangeable clothing/accessory sockets (`GlassesSocket`, `RightHandSocket`), facial expression blendshapes, procedural breathing & lip-sync driver.
  - `CompanionAI`: Mateo follows/walks beside Wilhelm using `NavigationAgent3D` with adaptive speed matching and natural side-by-side offset.
- **NPC & Ambient Interaction (`scripts/npc/`)**:
  - `AmbientNPC`: Patrol/idle schedules, look-at awareness, interaction prompt, weighted contextual dialogue selection with cooldowns and familiarity tracking. Hard rule: never initiates offensive combat unless `GameState.combat_authorized` is true.
- **Vehicle System (`scripts/vehicle/`)**:
  - `ClassicVehicle` (`VehicleBody3D`): 1970s sedan suspension, steering curve, smooth throttle/brake, enter/exit seat markers, driver/passenger rig parenting, engine pitch audio, and toggleable 1970s AM radio.
- **Asset Pipeline (`tools/`)**:
  - Blender 5.3 headless Python generators & processors (`tools/blender/`) exporting normalized GLBs with skeletons, blendshapes, materials, collisions, and LODs.
  - Node.js validation scripts (`tools/validate_project.mjs`) checking dialogue IDs, canonical rules, asset registry, and licenses.

## Campaign runtime and checkpoint boundaries

The main scene owns transitions. Chapter select reads playable entries from
`data/campaign/campaign_manifest.json`. Each playable chapter supplies a
`runtime` block with its entry method, initial checkpoint, objectives, optional
opening and rewards. Cinematics live in `data/cinematics/<mission_id>/`.
Only chapters with runtime data appear as playable. The first completion grants
rewards. Repeated completions still display the result panel.

The shared scenery builder is `scripts/world/puerto_solis.gd`. The existing world
scene adds cast, vehicles, interaction stations and triggers. Workshop progress
uses the mission checkpoint as its single source of truth. The world signals
checkpoint and epilogue requests to Main. The completion panel owns its buttons
and passes the next playable chapter ID to the HUD.

SaveManager writes a temporary sibling file before replacing the slot. Saves
represent on-foot objective boundaries, including the player, companion, sedan,
view, fuel, damage, weather and clock. Older checkpoint-only slots use chapter
spawn defaults. Free-roaming physics objects and live vehicle motion are outside
the snapshot. Cinematic previews bypass normal end-state rewards and saves.

## The War Within Morality Architecture (`MoralityManager`)
- **Autoload Registration**: `MoralityManager` (`scripts/autoload/morality_manager.gd`) is registered immediately after `GameState` in `project.godot`.
- **Single Source of Truth**: Persistent state (`humanity`, `regression`, `processed_morality_events`, `npc_moral_memories`, `pending_rewards`, `claimed_rewards`, `reward_ledger`, `narrative_consequences`) lives on `GameState` and serializes atomically via `SaveManager` (schema `1.2.0` with backward compatibility for `1.0.0`/`1.1.0` saves).
- **Data-Driven Configuration**: Action point tables, thresholds, reward definitions, exclusions, and rumour scopes are loaded from `data/morality/war_within_config.json`.
- **World & UI Integration**: `CommunityFavorInteractable` (`scripts/world/community_favor_interactable.gd`) powers Doña Rosa's produce favor and physical reward handovers in `mission_01_world.gd` and `chapter_play.gd`; `AmbientNPC` queries witness-scoped stances; `HUD` (`scripts/ui/hud_controller.gd`) renders restrained notifications and the `[J]` Journal ledger; `Diagnostics` (`F3`) surfaces live telemetry.

## Interactive town atlas and HUD

The existing navigation renderer consumes `data/map/puerto_solis_atlas.json` through `scripts/ui/atlas_catalog.gd`. POI positions use the same X/Z metre grid as `navigation_data.gd`; chapter-only locations are filtered out of legacy scenes. The map uses authored environment geometry, not the supplied schematic island GIS placeholders. The atlas adds region focus, category filters, zoom, pan and up to five optional POI stops. The existing route solver computes walking estimates; these never alter the gold mission goal. Optional routes are session-local. POI discovery uses namespaced story flags and the existing save pipeline. Opening the atlas pauses the scene tree; the HUD processes while paused and restores its previous process/mouse/pause ownership on close. Navigation redraw requests are throttled to 20 Hz in steady state. No additional singleton or imported binary asset is needed.

## Studio QA boundary

Headless test runners use `tests/studio_result.gd` to emit one line starting
with `STUDIO_RESULT ` and a JSON object containing schema 1, suite and data.
This code lives under tests and the shipping game does not depend on Studio.

The chapter runner records stage order, selected response, replay names,
completion, cash, contracts and ending flags. The rig runner records both
variants, bone count, clip count and sampling density. An event alone cannot
indicate success. Studio requires a successful exit, one matching result
and no engine errors. Preserve the existing fields within this schema.
Introduce a new schema number for incompatible data changes and update
Studio's decoder before enabling new runners.
