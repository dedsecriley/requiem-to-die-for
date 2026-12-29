# Requiem to Die For — development handover

## Latest local build — island practice and daily life

On `feat/overnight-mechanics-and-quirks` only. Launch **Explore Isla Libre** from the title or use `godot --path . -- --island`. Stay near Central Coach Stop for the practice targets. No push, merge or main edit.

- Meet Inés, Luz, Raúl and Mario. Use E nearby. Watch the bench, exercise and cycling routines and let Inés and Luz converse. Spoken lines use subtitles and facial cues. Drawing equipment or approaching for direct interaction interrupts the exchange. Town contacts also use short work routes, approach responses, clock and weather. Civilians react to nearby visible equipment and blast events, then calm down. The island sandbox is the playable armed context.
- Press **U** to start or end practice. **Z** selects six bouncing timed grenades and **X** selects four impact rockets. Left click uses the selected item. **0** holsters. Facing the reddish crate at the station, left click unarmed for a stamina-costed practice strike. The brick wall collapses, loose props move, the sedan takes damage and nearby blasts can injure Wilhelm. Starting practice again resets ammo and targets. Leaving the survey restores campaign state.
- **Settings → Accessibility → Blood effects** toggles short blood particles on player blast injury. Reduced motion suppresses the flash and camera dip. The sudden noise limiter applies to impacts.
- Reused AmbientNPC, GameState, existing cast and bench, modular poses, HUD toast, dialogue data, HealthSystem, vehicle damage, destructible masonry, movable prop and licensed project audio. New bicycle, equipment and particles are runtime geometry. No external asset files added.
- QA passed 463 individual checks across 12 suites plus Chapter I skip/replay and walk/taxi resume, using Godot 4.8 headless. Node validated 116 dialogue lines. The earlier shutdown warnings in the core, morality, community, impact and resume runners cleared after cleanup changes and reruns. See TEST_PLAN.md for commands.
- Remaining work includes rendered QA, weapon and hand alignment, polished equipment art, detailed civilian injury simulation, character combat AI, obstacle routing beyond short ray checks, traffic, ambient singing, larger schedules, relationships and the wider campaign. The bicycle is NPC-only. Short routes may clip geometry. Station exercises and pedaling are procedural. No graphical performance or production quality claims.

## Earlier baseline

**Baseline snapshot: 29 December 2026.** For the next developer, including a new ChatGPT/Codex/Antigravity session. This is an inspection of the repository, not a declaration that the entire intended game has shipped. Read [AGENTS.md](AGENTS.md) before modifying anything.

This baseline predates the local overnight work. See OVERNIGHT_LOG.md for the local branch, added controls, feature toggles and verification. The overnight session is local only.

## 1. Git and working agreement

| Item | Value at inspection |
|---|---|
| Repository | `dedsecriley/requiem-to-die-for` |
| Cumulative mechanics branch | `gameplay-mechanics` |
| Inspected mechanics revision (before this document) | `043452f4d8388c3425cfdb71b81eab151063afc6` |
| Remote main revision | `7e9e8b56d5bc56a12cc987bc016a58c2387d6928` |
| Common ancestor | `83b61a6c785816becef13ce48014e9b0a00b2d6b` |
| Divergence | 92 main-only commits; 1 gameplay-only commit before this document |

**Do not develop separate permanent branches for each mechanic.** Use the cumulative branch, numbered design documents under [docs/mechanics/](docs/mechanics/README.md), runtime code in its existing subsystem folders, and regression tests in `tests/`. Update [PROGRESS.md](PROGRESS.md) and [TEST_PLAN.md](TEST_PLAN.md) as features land. No changes to main were requested for this handover.

**Integration risk.** gameplay-mechanics is not a copy of current main. Main has continued development independently (including airport/interior/character work and the unified Isla Libre campaign HUD and two-scale atlas). Its head adds regional coach stops, canonical region and round-trip positions, region-aware save data, and changes to map/menu/HUD and campaign travel. On this branch the island still behaves as an independent survey. These differences are source-inspected, not newly tested on main. Review branch differences before integrating changes; do not overwrite main, silently reset either branch, or assume test results transfer. Review overlaps in `game_state.gd`, `field_pose.gd`, `player_controller.gd`, `chapter_play.gd`, `mission_01_world.gd`, `ambient_npc.gd`, `hud_controller.gd`, save and atlas scripts, and PROGRESS. Preserve both community mechanics and main's regional travel/character updates.

```sh
git fetch origin
git switch gameplay-mechanics
git pull --ff-only origin gameplay-mechanics
git status --short
git log --oneline --left-right origin/main...HEAD
git diff --stat origin/main...HEAD
# When integration is explicitly authorized, on gameplay-mechanics only:
# git merge --no-ff origin/main
# Resolve conflicts, reimport, run all tests, inspect visually, then commit/push.
```

## 2. Vision, setting and narrative direction

An original third-person, cinematic, narrative open-world action/adventure set in 1976 around the fictional coastal town of **Puerto Solís** and the fictional region of **Isla Libre**. The central fantasy is not simply gaining power: a returning Vietnam veteran tries to build a life worth protecting, while conflict tempts him into relying on methods he wishes to leave behind. The town should feel inhabited, not an arena. Everyday favors, friendships, honest mechanical work, driving and exploration establish an emotional baseline before any larger conflict. The player should see the community's response to choices and the impact of recovery.

Wilhelm is an Asian-American veteran, athletic, medium wheatish complexion, dark hair and eyes, period-appropriate clothing. He is disciplined, courteous and does not consume alcohol, smoke, use recreational drugs/stimulants or use profanity/abusive language. His reserve, grief, compassion and occasional withdrawal should be conveyed by acting, posture, pauses, dialogue and choices—not a caricature of trauma or a mandatory violent response. The period dialogue should use appropriate language such as combat fatigue/war neurosis rather than a modern clinical label as a diagnosis in 1976. Respect the established appearance, glasses continuity, and relationships. Mateo is his longtime friend and a connection to work and belonging; Elena is a clinical/support relationship; the community and Warsaw Motor Works create a material stake in his recovery.

### Story sources and scope ambiguity

- [CHARACTER_BIBLE.md](CHARACTER_BIBLE.md), [STORY_BIBLE.md](STORY_BIBLE.md), [GAME_DESIGN.md](GAME_DESIGN.md), [WORLD_BIBLE.md](WORLD_BIBLE.md) and [REQUIEM_TO_DIE_FOR_CHAPTER_I.md](REQUIEM_TO_DIE_FOR_CHAPTER_I.md) are the design sources; gameplay code and data determine current implementation.
- `project.godot` and `data/campaign/campaign_manifest.json` establish 1976 Puerto Solís. An older Chapter I screenplay mentions Puerto Rico and an unspecified exact year; earlier user direction contemplated Costa Rica. Treat these as **unresolved setting continuity**, not permission to silently replace the fictional location or claim a real country is criminal. Keep the current fictional geography until an explicit narrative decision and coordinated rewrite.
- The active Chapter I route uses `data/campaign/chapter_one.json` and `scripts/main/chapter_play.gd`. A separate legacy 16-mission/three-act manifest (`data/campaign/campaign_manifest.json`) still lists mission_01 Prelude Before Storm and mission_02 Rust and Daylight as active/playable, missions 03–16 planned; they are not equivalent to the CH01_M01–05 route. Legacy endings Open Harbor, Quiet Garage and Long Watch are configuration/design, not a verified finished branching campaign. Resolve this dual naming and map the old material into the new campaign before authoring Chapter II.

| Active story unit | Current beats |
|---|---|
| CH01_PROLOGUE — The Last Memory | Opening/title memory, transition to Chapter I |
| CH01_M01 — A Stranger at Home | Arrival, house, bag, personal belongings, rest/nightmare |
| CH01_M02 — The Things We Carry | Clinic travel, appointment with Elena, departure |
| CH01_M03 — Brothers Without Blood | Reunion with Mateo, beach, his home, spare room, rest |
| CH01_M04 — Honest Work | Workshop, customer car service, repair/oil change/parts, test drive/payment |
| CH01_M05 — The Breaking Point | Ordinary workday disrupted by scripted incident; hospital and chapter completion |

Chapter I has a runnable beginning-to-completion path, including cinematic skip/replay; not all interactions have production-quality manual simulations or animation. Story expansion proposal (not committed canon): escalate from community life and mounting coercion into a fictional gang conflict and a devastating incident treated through loss and survivor perspectives; follow with grief, rehabilitation, preparation, mutual aid, a protective hero arc, confrontation, institutional accountability and neighborhood reconstruction. Let fear, loyalty, anger, remorse, refusal and reconciliation matter. Depict rescue, shelter, medicine, transport, repairs, and fictional equipment/ammunition as abstract inventories through community assistance, not a real-world playbook. Non-combat community members have agency and may refuse support. Consequences persist; the aspirational ending is a safer recovered fictional community, not an assertion of a literally crime-free real country.

## 3. Technical orientation

- Engine: Godot **4.8**, GDScript, 3D, Forward Plus. Default project scene is `res://scenes/main/title_screen.tscn`; 1280×720 canvas-item stretch, configured FPS cap 60 (not an achieved benchmark). Blender 5.3 was used for original GLB props; Node is used for validation. Use the project's installed Godot version; no need to rewrite the game in another engine.
- Godot paths and resource UIDs matter. Keep original meshes, generated assets, scripts, scene links, metadata and registry in sync. See [ARCHITECTURE.md](ARCHITECTURE.md), [ASSETS_3D_PLAN.md](ASSETS_3D_PLAN.md), [ASSET_TRACEABILITY.md](ASSET_TRACEABILITY.md), `ASSET_REGISTRY.json`, [LICENSES.md](LICENSES.md) and [PERFORMANCE_BUDGET.md](PERFORMANCE_BUDGET.md).
- Title → `scenes/main/chapter_one.tscn` (opening) → `scenes/main/chapter_play.tscn` (campaign runtime, inherited airport preview/base world infrastructure). `scenes/main/main.tscn` is the older vertical-slice entry. `scenes/main/island_exploration.tscn` is the separate survey on this branch. Entry logic lives under `scripts/main/`, particularly title_screen/chapter_one/chapter_play/island_exploration.

### Runtime map

| Subsystem | Main entry points / responsibility |
|---|---|
| State | `scripts/autoload/game_state.gd`: canonical time-independent game flags, relationships, business, morality/reward/memory state, mission combat authorization. |
| Persistence | `scripts/autoload/save_manager.gd`: stable slot validation, JSON state/checkpoints, atomic saves, restore and title continuation. |
| Mission and cinematics | `mission_manager.gd`, `cinematic_director.gd`, `dialogue_manager.gd` in autoload; `scripts/main/chapter_play.gd`, `scripts/missions/mission_01_world.gd` host live Chapter I stage progression and interactions. Structured dialogue/cinematic data under `data/`. |
| Morality | `scripts/autoload/morality_manager.gd`, `data/morality/war_within_config.json`; stable event IDs, witness memories, reward ledger, tiers and future combat adapters. |
| Player | `scripts/character/player_controller.gd`, `field_pose.gd`, modular rig and facial/lip-sync scripts: locomotion, camera, contextual body poses, cinematic handoff. |
| NPCs | `scripts/npc/ambient_npc.gd`, companion AI; ambient reactions, walking and dialogue, favor integration. |
| World | `scripts/world/` (Puerto Solís, town detail/set builders, coastal landscape, island geography/terrain, interactions, rest, favors); mission world creates and connects live NPCs and endpoints. |
| Vehicles | `scripts/vehicle/classic_vehicle.gd` and period car presentation; entry/exit, vehicle physics, cameras and telemetry. |
| Health/environment | `health_system.gd`, `time_weather_manager.gd`, `surface_registry.gd`: health/stamina/nourishment, time/weather, surface behavior. |
| Audio/accessibility | AudioManager, AccessibilityManager: buses, settings, captions and sensory controls. Diagnostics is used for F3 telemetry. |
| UI | `scripts/ui/hud_controller.gd`, `navigation_map.gd`, `road_network.gd`, `atlas_catalog.gd`, `atlas_notes.gd`, `pause_menu.gd`, menu_theme/pages/settings, community_choice and completion_panel. |
| Data/tools | `data/campaign/`, `data/cinematics/`, `data/dialogue/`, `data/ambient_dialogue/`, `data/map/`, `data/morality/`; `tools/validate_project.mjs`, Blender/audio generation and QA tooling under `tools/`. |

Autoloads are registered in `project.godot`: GameState, MoralityManager, AccessibilityManager, AudioManager, SurfaceRegistry, HealthSystem, TimeWeatherManager, DialogueManager, CinematicDirector, MissionManager, SaveManager, Diagnostics. Do not bypass central state by introducing a second authoritative save or alignment system. Prefer configuration-driven systems, stable IDs, explicit state transitions, signals and scoped scene ownership. Avoid unrelated global rewrites.

### Saves, state and cinematic rules

- `user://saves`, JSON schema 1.2.0; serializes game/mission/health/world state, with timestamp and safe legacy defaults. Atomic temporary file and rename. Never delete the user's saves during QA.
- Legacy `slot_01`; Chapter I autosave `chapter_one_preview`; manual copies `chapter_manual_01` through `chapter_manual_03`, exit backup `chapter_exit_backup`. Manual copies are the **last stable checkpoint**, not arbitrary mid-action snapshots. Resume validates and consumes the requested slot once; retain stable world/milestone data.
- Survey atlas records under `user://atlas` independently of campaign. On this branch exit restores canonical story state; survey progress does not write campaign checkpoints. Main's unified travel changes require save migration/regression.
- Major story missions should preserve prologue → interactive play → epilogue and deterministic cinematic skip/replay. Cinematic previews must not mutate real progress, repeat morality awards or overwrite checkpoint bytes. Returning to title during paused cinematics must cancel safely without applying completion end-state.
- `GameState.combat_authorized` is the gate for enemy initiation and future player combat capabilities. Peaceful missions and nightmares must remain noncombat by default. The narrative may contain scripted conflict, but that is not an operational player combat system.

## 4. Verified implementation status on gameplay-mechanics

**Implemented** means code and existing regression evidence; **foundation** means a partial reusable feature, not a complete mechanic; **planned** means no complete gameplay implementation verified. Historical results are from PROGRESS.md, test scripts and the inspected branch. Current-turn reruns are listed separately below.

| System | Status and scope |
|---|---|
| Chapter I | Implemented vertical slice, opening, five stages, clinic, reunion/home, work, hospital, completion and resume. Full route/skip/replay recorded. Legacy two-mission route remains separate. |
| Title identity | Implemented original workshop artwork, independent hand-cut wordmark, Barlow Condensed typography, any-key entry, Continue/New Game with notice/confirmation, Load, Settings, Credits, Quit and independent island entry; optional live 3D workshop backdrop. Native visual review still needed for latest title/pause and carry. |
| Pause and navigation | Implemented real simulation freeze (including opening/cinematic), Resume, Atlas, Journal, Inventory, Progress, save copies/reload, settings, controls, confirmed return/exit. Nested atlas returns to pause; state restoration tested. |
| HUD | Implemented restrained health/stamina, location, objective, minimap, vehicle telemetry, morality notices, F3 diagnostics, cinematic gating. |
| Town atlas | Implemented data-driven markers, regions/categories, discovery, zoom/pan/recenter, five-stop optional POI routes, custom pins/fog/notes and route estimates; mission objective stays independent. |
| Island | Implemented separate Isla Libre survey (3.072 × 2.048 km envelope, 256m terrain chunks, road graph, vegetation, 16 landmarks, vehicle, discovered coach stops, parking preservation); not the new main campaign-integrated version. |
| Locomotion/camera | Foundation: walk/run/sprint/crouch/jump, third-person orbit/shoulder/first-person modes, physics/surfaces, contextual poses. Full parkour, swimming, climbing, ragdoll and advanced traversal are not verified on this branch. |
| Driving | Foundation: 1974 sedan/period vehicle, steering, acceleration/brake/reverse, wheels, handbrake, camera, dashboard/telemetry, lights/wipers/radio. Drive direction correction tested. Full traffic AI, pursuits, vehicle deformation and full garage economy are not verified. |
| Health/time/weather | Foundation: health and stamina with bounds and nourishment, environment and audio. Not a full injury, wound, ballistics or medical simulation. |
| NPCs | Foundation: ambient speech, companion, reactions and witnessed event memory; no comprehensive schedules, dynamic social network or large-scale simulation. |
| Morality and rewards | Implemented system plus two concrete encounters; details below. Many JSON actions are templates only. |
| Weapons, martial arts, aircraft, gang war | Planned or partial assets/cinematic scaffolding; no verified full real-time combat, playable aircraft, faction war or complete postwar progression. Never mark these as done simply because animations, weapons, aircraft or narrative files exist. |

### Mechanic 01 — The War Within: Humanity, Regression and Community Bonds

Canonical implementation and QA: [01-community-bonds.md](docs/mechanics/01-community-bonds.md), `tests/run_community_bonds.gd`. Humanity (starts 25) and Regression (starts 0) are separate 0–100 scores, not opposite ends of one slider. Data defines five tiers each; actions affect ethics, trust, relationships and journal. Unique event IDs prevent duplicate points; reward ledger prevents duplicate collection or consumption. Context matters: self-defense/authorized wartime/scripted/nightmare exclusions are tested. Negative choices may make future combat proficiency available but do not authorize combat or increase projectile/base damage. `MoralityManager.get_authorized_combat_stats(base_stats)` is the intended adapter, not a weapon implementation. Kindness yields period-appropriate physical rewards and trust rather than a generic XP grind.

- **Doña Rosa**: existing produce favor, +12 Humanity on completion, physical wicker fruit basket, journal consumption; witness-scoped memory and save-state rehydration.
- **Tomás, Café Solís**: request optional delivery; collect at market approximate x/z 25/23; E opens paused dialogue. Explain, pressure, or leave. Cancel leaves state untouched. Kind route records +10 Humanity and +5 community trust only upon actual delivery; juice gift physically spawns at café, can be claimed once and consumed in J journal (up to +12 health/+40 stamina). Pressure immediately records +10 Regression and trust/ethics penalties, sets direct participant memory, forfeits gift; Tomás learns via sourced report. Pick up/carry with two arms; slower movement, no sprint/jump; G returns crate to pickup and preserves choice; deliver at café ~32/30. No fighting required. This is real playable interaction, not an abstract score screen.
- States: unrequested → requested → carrying_kind/coerced → optional ready state after G → carrying → completed_kind/coerced → claimed/consumed (kind only). Persist in story flags and canonical morality ledger; stable events `favor_tomas_delivery_01` and `cafe_delivery_pressure_01`. Save/replay resynchronizes physical objects and choices.
- Witnesses: actual direct participant, nearby visible witnesses within 10 m and raycast occlusion; no omniscient local broadcast. Reports require existing memory. Do not block essential story NPC services. Future rumor propagation should be earned and delayed, not global magic.
- Configuration includes other acts (lost belongings, stranded motorist, fair repair, peaceful resolution, sparing surrendered opponent), gifts/doorstep mechanics and negative events. **Configured does not mean fully playable**. Additional scenes and acceptance tests needed.

## 5. Controls and player UX

Current keyboard/mouse controls (context dependent; consult `project.godot`, controller and menu scripts for exact bindings):

| Action | Input |
|---|---|
| Move / steer | WASD or arrow keys; mouse looks/orbits on foot |
| Walk modifier, crouch, sprint | Alt, C, Shift |
| Jump / vehicle handbrake / cinematic skip | Space (context dependent) |
| Interact, talk, collect, enter vehicle | E |
| Exit vehicle | F |
| Shoulder / first-person or cockpit | Q / V |
| Radio in vehicle / replay last cinematic on foot | R |
| Headlights / wipers | L / K |
| Open atlas / toggle minimap | M / H |
| Journal and reward consumption | J |
| Return delivery crate | G (keyboard-only convenience reset) |
| Pause / back | Esc; controller Start for pause |
| Menus | Arrows/Enter, mouse; controller D-pad/A/B |
| Developer diagnostics | F3 |
| Atlas | Drag/pan or WASD, scroll or +/− zoom, Home recenter, click POI waypoint, right-click custom pin, Backspace remove last waypoint |

No finished full combat or flight control scheme exists. Remapping, controller parity for all gameplay actions, and touch outside menus are future work. Do not make combat or movement inputs fire when overlays own input. Preserve focused navigation, accessibility and confirmation for destructive actions. Goal is a crafted original 1976 visual language: weathered coastal signage, warm off-white lettering, restrained accents, physical artifacts, environmental storytelling. Use custom typography rather than copying existing game marks/layouts. Primary title typography distinct from readable functional body text; avoid generic cards, noisy borders, UI clutter and persistent moral-score spam. Menus must respond immediately and communicate current selection, disabled state, actual saved checkpoint and confirm/cancel.

## 6. Build, test and verification

Run from repository root. Godot 4.8 installed in inspection environment; Node static validation requires no graphical display.

```sh
godot --version
godot --headless --editor --path . --import --quit
node tools/validate_project.mjs
godot --path . --editor             # F5 launches title; native display required
godot --path .                     # play from title
godot --path . -- --island          # independent survey on this branch
# Fresh disposable save profile for every automated runner:
for suite in run_tests run_physics_tests run_campaign_tests run_morality_tests \
  run_menu_flow run_hud_atlas run_island_atlas run_community_bonds \
  run_navigation run_chapter_navigation; do
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 --script "res://tests/$suite.gd" || exit 1
done
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 --script res://tests/run_chapter_one.gd -- --skip --replay
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 --script res://tests/run_chapter_resume.gd -- --resume
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 60 --script res://tests/run_airport_preview.gd -- --skip
git diff --check
```

For natural Chapter I dialogue use the same run_chapter_one runner without --skip; --motion/--walk/--drive and --capture are available in its argument handling, capture requires graphics. Other targeted runners include `run_wilhelm_rig.gd` and `run_airport_audio.gd`; inspect runner requirements. See [TEST_PLAN.md](TEST_PLAN.md) for procedures. Windows developers should use a unique disposable profile/environment rather than copying the POSIX shell syntax blindly. No real profile should be used in these automation tests.

| Regression suite | Prior recorded successful result |
|---|---|
| Project validation | 116 dialogue lines; all checks passed |
| Community Bonds | 40/40 |
| Morality | 72/72 |
| Core | 63/63 |
| Physics | 80/80 |
| Campaign | 53/53 |
| Menu | 27/27 |
| HUD atlas | 33/33 |
| Island atlas | 41/41 |
| Opening cinematic | 56/56 (earlier checkpoint) |
| Navigation and chapter navigation | zero failures |
| Chapter I | CH01_COMPLETE via full and skip/replay routes; walk/taxi resume tested |

The eight numbered integration/core suites excluding opening total 409 checks; these are historical runs, not unique code coverage. At 043452f, Node validation passed (116 lines), and four fresh Godot 4.8 headless runs passed all 141 checks across Community Bonds, menus, HUD atlas and island atlas. No native display/GPU was available in this workspace. Earlier PROGRESS entries record graphical captures with known limits; headless simulation times and configured 60 FPS are not rendered FPS measurements. Review native gameplay at 1280×720, 1920×1080 and smaller windows; title artwork crop, controller focus, scrolling/clipping, HUD/map, real physics, audio, character feet/hand/crate contact, camera occlusion, transitions, and performance on target hardware. Check web/desktop exports separately using existing export configuration; exported builds and native FPS are not verified here.

## 7. Known gaps, risks and outstanding decisions

1. **Critical:** reconcile main divergence and revalidate save compatibility, map region transitions, gameplay branch's event/witness/carry logic, current rigs and all UI. Do not simply copy this branch over main.
2. **High:** no latest native graphical QA for title, pause, atlas, carry pose and controller/gameplay parity; G instant return, manual records copy stable checkpoint only; optional live title backdrop not tuned. Chapter I and legacy campaign naming conflict, and fictional geography vs earlier screenplay location unresolved.
3. **High:** two complete favors are a sample, not broad systemic reputation. More real interactions, NPC emotional/schedule simulation, combat authorization and weapon/vehicle/faction systems remain. Civilians/essential mission characters must not become progression-blocking casualties or repeatable point farms.
4. Some following design document entries are older than current code. Update outdated documentation after integration. Earlier PROGRESS audit notes two absent opening OGG references (`m01_open_001.ogg`, `m01_open_002.ogg`); verify their current availability before replacing, do not fabricate voice assets. Earlier reports also note mouse capture warnings and occasional audio/resource shutdown leaks, with targeted fixes; investigate any recurrence. Asset provenance and license records mandatory, no copies of commercial game assets, fonts, music or maps.
5. Native profiling, controller remapping, alternate accessibility controls, story-specific menu variants, photo mode, localization, arbitrary snapshot save, wider activity variety and production-level art remain incomplete. Build/export and tests may regenerate .uid/import artifacts; only stage intended changes.
6. A full war arc and the later endings require an approved mission-by-mission screenplay and integration with existing Chapter I, character relationships and moral consequences. Do not promise a complete game from the existing vertical slice.

## 8. Complete mechanics roadmap (ordered, incremental)

The first eight rows track the existing [mechanics index](docs/mechanics/README.md); subfeatures and later milestones are proposed candidates, not existing commitments. Each plan must define player loop, dependencies, state/events, cinematic gating, UI, failure and save behavior, accessibility, asset needs, acceptance tests and performance. Begin with a small integrated playable encounter, then expand.

| No. | Increment | Deliverables / acceptance |
|---|---|---|
| 00 | Integration & baseline (next prerequisite) | Merge/reconcile current main into gameplay branch with approval, preserve both changes, import, verify checkpoint migration, coastal/island round trip, both favors and all regressions; native smoke test. |
| 01 | Community bonds (implemented) | Maintain Tomás/Rosa, physical gifts, independent Humanity/Regression and witnessed memory; expand favors organically, doorstep letters/food, affordable repairs, requests and optional gifts, once-only rewards and anti-farming. |
| 02 | Hand-to-hand combat (next new mechanic) | Design contextual stance, attacks, block/parry/dodge, stamina, movement, hit feedback, nonlethal resolution and surrender, recover/interrupt states. Prototype in a fictional isolated authorized encounter; no attacks in early peaceful stages, no arbitrary assaults on essential NPCs. Distinguish intentional hits/misses, cooldown, animation recovery, collision and accessibility. Test authorization per action, damage on one hit, stamina bounds, stun recovery, target selection, input/cinematic transitions, checkpoint restore and no repeat farming. |
| 03 | Emotions & NPC life | Per-character trust/fear/grief/anger/relief, daily schedules and jobs, shelter and dialogue, local witness/report chain, delayed rumors and forgiveness, companion support and relationship-specific reactions; test unseen/witnessed/source validity, persistence and essential NPC fallbacks. |
| 04 | Authorized weapons, damage and recovery | Fictional equipment inventory, equip/holster, ammo UI, aim/camera/avatar states, reload/interruption, animation and cover, game damage, enemy perception, surrender, incapacitation, aid/recovery, combat feedback and optional intensity controls. Regression unlocks proficiency/handling, not damage bonuses or authorization. Test permission, ammunition/state consistency, AI restraint, cinematic boundaries, save/replay and consequences. No real-world procedural weapon instruction. |
| 05 | Driving and vehicles | Extend existing sedan to differentiated period vehicles, suspension/traction and wet surfaces, traffic signals, NPC pathing, collisions and abstract damage/repair/fuel, refueling, garage/contracts, cargo, passengers, pursuit/escape as fictional game state, camera choices, steering assist, parking/ownership, vehicle persistence. Test hills, braking, entry/exit, transitions and nav. |
| 06 | Flight and airborne traversal | Original period-appropriate aircraft assets and fictional arcade controls; takeoff/landing gameplay, altitude, weather, camera/assist, damage/failure/respawn, airfield discovery, mission authorization, optional civilian transport routes; no real flight training claims. Boats/swimming/water travel may be parallel traversal work. |
| 07 | Faction conflict & community support | Fictional gang factions, abstract district pressure/influence, escalation and de-escalation, story-authored turning points, civilian evacuation, rescue, shelter, companion coordination, logistics choices, community supply ledger (food, medicine, spare parts, fictional equipment), grief and consequences, safe zones and rebuilding. A devastating story event can be referenced sensitively through aftermath rather than a replayable civilian-targeting objective. Avoid faction AI escalation before authored authorization; test deterministic state, civilian safety, aid availability, save/replay and multiple resolutions. |
| 08 | Open-world economy and activities | Honest workshop progression, contracts, shops, barter and prices, legal work, deliveries, discovery and collectibles, fishing/photography/leisure, weather/time-based opportunities, local events, exploration routes, persistent vehicle/storage, map rumors and accessible travel. Integrate reward ledger; no infinite resource loops or progression bottlenecks. |
| 09 | Traversal & animation polish | Contextual ledges/climbing/vaults, stairs, uneven terrain, swimming and water recovery, motion blending, foot IK, carrying/sitting/interaction alignment, seamless camera changes, crowd pathing, clothing/period props and environmental feedback. Reuse existing rigs; test slopes, edges, indoor doors, world streaming and collision. |
| 10 | Campaign expansion / emotional arc | Plan chapter after hospital, reactions to loss, medical recovery, relationship branches, hero preparation, community-led assistance, tension, authorized confrontations, civilian consequences, accountability and reconstruction. Support choices to protect, negotiate or disengage; tie endings to earned trust/ethics and story flags. Do not retcon Chapter I or add mandatory violence to safe scenes. |
| 11 | Expanded UI, accessibility and polish | Action remapping/controller/touch parity where feasible, map legends/fog/discovery, accessible marker contrast, journal relationship/equipment state, photo mode, checkpoint labels, difficulty and assist options, subtitle/voice/localization, motion/audio/violence-intensity options. Native layout, readability and focus checks. |
| 12 | World simulation and shipping | Streaming budgets, pooling/LOD, navigation load, crowd/traffic density, NPC persistence, save migration and corruption recovery, performance measurements on target GPUs, controller and display QA, sound mix and asset-license audits, desktop/web export, crash/soak testing, regression gates and release notes. |

### Development workflow / handoff prompt

For the next session: clone the repo, check out gameplay-mechanics and read this document, AGENTS, existing mechanics index, current PROGRESS, TEST_PLAN and current Git divergence. Check the intended integration target with the maintainer. Then write `docs/mechanics/02-hand-to-hand-combat.md` with the state machine, controls, fictional encounter, data/API plan, save and tests. Review the design before touching unrelated systems. Use existing architecture; implement and test one mechanic at a time rather than generating a sprawling rewrite. Commit narrowly on the requested branch, include honest results and manual QA gaps, follow the active session’s publishing instructions. Keep main untouched. Follow the same cycle for subsequent numbered increments.
