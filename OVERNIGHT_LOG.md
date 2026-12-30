# Neighborhoods and Highland Farm · review build

In Godot 4.8 import the extracted Requiem/project.godot, wait for import, press F5 and choose **Explore Isla Libre**. See the Island playtest section below for controls. Use a separate directory to keep your old checkout intact.

- Walk toward the café southeast of Central Coach Stop (approximately 25, 98) or follow the road past the cyclist to a home. Look for E at the front. Entering loads a walkable interior in first person. The front door behind you returns you to your previous view. V changes camera. Coach travel, street combat and weapon practice are unavailable inside.
- Homes have a living area, bedroom, shower and toilet, books and food. E at the bed rests two game hours. E at the shower reduces fatigue. E at the bread table packs a serving. The kitchen counter displays readings. E switches the tap, refrigerator, AC and stove. Let the soup reach 78°C and turn off the stove to pack one serving. Use 5 to eat. Opening the fridge while cool grants one drink. A filled sink drains when switched off. Food claims last for this session. Appliance temperatures and switches reset on unloading the room.
- Open M and mark Highland Farm (-611, -231). Look for a windmill, well, barn, silo, water tower, chicken coop, pasture and pumpkin rows. Enter the barn from the south. Use E beside the table for produce. Near the station, market, eastern stop and farm, approach a calm dog for E. Wildlife grazes, walks and reacts to nearby noise. Nearby residents use the existing greeting, alarm, injury and routine logic.
- Easter egg hint — find the fish sign at West Harbor. Ask for the special at the middle counter. Return for a different reply.
- Outdoor census at construction is 66 area residents plus the five named station regulars. They activate by distance. The island has 114 entry points with eight room categories. Floor plans and cast members repeat. Interiors load separately from the exterior and generally represent one floor. Farm outbuildings other than the barn are scenery. The animated cow, deer, horse, donkey and dogs use imported clips. Cats and crows retain their procedural models. People have local routes, not full family or work simulations.
- The faucet, basin, burner, heat, cold storage, AC and steam are simplified real-time simulations. There is no building-wide plumbing, structural fire spread or detailed appliance door animation. No physical electrical grid, full fluid solver or crop economy. No recorded voice for the new exchanges. Distant crowd and GPU performance, asset orientation, camera clipping and all individual door approaches still need a graphical playtest.

Godot 4.8 headless checks for this expansion include run_village (41 checks including all eight room types, kitchen, interaction cleanup and sushi), run_island_atlas, run_daily, run_living_world, run_physics_tests, run_menu_flow, run_practice and run_impacts. Also run node tools/validate_project.mjs. Example with a fresh profile on Linux:

    XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 60 --script tests/run_village.gd

Selected user-supplied CC0 models are listed in ASSET_REGISTRY.json and LICENSES.md. The train, tank and unrelated gun assets were left out of residential scenes. The uploaded character and animal models use their native animation clips.

# Island playtest · 30 December

Use **Godot 4.8**. Extract the entire project ZIP to a new directory, import project.godot, let the editor finish importing, and press F5. Choose **Explore Isla Libre**. New Game opens the scripted chapter, where the weather and combat follow story rules. This is source, not an exported Windows executable.

## First five minutes

1. Approach Luz or Inés and press E. Listen for station ambience and watch each subtitled turn. Walk away to interrupt. The ten new exchanges are text with facial animation, without recorded speech.
2. Walk and sprint with Shift. Stamina costs 5.25 per second, giving about 17 seconds of uninterrupted sprint from full. V changes camera. At the sedan, approach the side and press E. Stop before leaving with F. Interactive entry and exit move Wilhelm. The doors do not articulate and scripted transitions still use the instant path.
3. Hold N for 24× clock time. Y cycles clear, overcast, light rain, fog, heavy rain and wind. Allow several seconds to blend. Watch lamps and windows at dusk, the stall during rain and the clock around lunch. 5 eats, 6 drinks, 7 uses medicine, and E sits by the covered counter. 8 triggers fever in a debug build.
4. U starts weapons practice near the coach stop. Use Z for grenades, X for the launcher, 0 for unarmed and left click to use. Watch the reticle, ammo and blast radius. Nonessential island residents flee and can suffer temporary injury, knockdown and recovery. Blood is controlled by Settings → Accessibility → Blood effects. This is not persistent NPC death or a full firearm inventory.
5. Exit practice with U. I enables separate street events. Debug keys 1–4 start a dispute, demand, pickpocket or stall theft. Left and right click strike, G shoves, Z guards, X dodges and P pays a close demand.
6. M opens the atlas. Visit other points of interest for local walkers. Follow the coast beyond the road network to swim. The vehicle returns to dry land if it enters deep water. The sea has wave displacement, animated normals, a wake and buoyancy. It does not simulate currents, breaking surf or boats.

## Scope and review

The previous station-only build used a camera-space weapon, one repeated footstep effect, overlapping map hints and no blast damage for civilian nodes. This pass extends the existing systems on feat/overnight-nature-daily-life. It reuses the project's registered architecture, palms, cast, movement clips, field footsteps and ambient recordings. New props and animations are procedural. No outside downloads or remote Git changes.

Headless passes include island atlas (48), physics (85), community (40), menu (27), overnight (25), daily, practice, impacts, living world, navigation, chapter skip/replay, resume and airport audio. Node project validation checked 120 dialogue lines. A clean Godot import was tested. GPU rendering and listening checks are pending. Review hand clipping and grip, movement and audio mix, map and subtitle spacing at different resolutions, performance, wave shading, roads and building alignment. The island still has sparse stretches, repeated architecture and character models, short local routes and no citywide economy. The campaign has separate scripted scenes.

# Morning review — nature and daily life

Local branch `feat/overnight-nature-daily-life` starts at `2dda883` on the previous overnight branch. No remote updates or merges. Local main remains at c2452b0. This is a playable station-scale prototype. The island uses session-only conditions and a separate ₡40 wallet. The campaign retains its own clock, weather, mission state, health and combat permissions.

## Five-minute tour

Run Godot 4.8 with `godot --path . -- --island` or select **Explore Isla Libre**. Stay near Central Coach Stop. The awning is near map coordinates (6, 94), about six metres from spawn. Keep HUD visible, close the atlas and stand on foot for controls.

| Control | Expected result |
| --- | --- |
| Hold N | Advance world time at 24×, about 5.2 seconds per game hour. Movement and physics stay real time. Watch dusk from 17 to 19 and dawn from 5 to 7. |
| Y | Cycle clear, overcast, light rain, fog, heavy rain, wind. Allow several seconds for blending. The automatic forecast resumes after two simulated hours. |
| Walk over (9,88) | In sustained rain, look for a small reflective puddle and ripple. Watch the dog, cat and crows by the stall. Run nearby or trigger a practice blast to scatter them. |
| E beside covered bench at (8,93) | Sit. Move or press Space to stand. E also greets a nearby resident. |
| 5 / 6 / 7 | Take soup, hibiscus tea or medicine while still, seated or standing. Wait three seconds. Running cancels the benefit and spends the serving. Refill under the awning when a supply runs out. |
| 8 in debug | Set fever to maximum. Wait eight seconds near a neighbor for a cough. Exposure, cold and exhaustion also build the fictional condition. Rest under cover, warm up with tea or soup, or take medicine. Hold N to observe recovery. |
| I | Enable optional incidents. I again dismisses the event. Sitting, entering the car or switching to U practice ends street mode. A random event check runs after 12 seconds, then every 22–46 seconds while idle nearby. |
| 1 / 2 / 3 / 4 in debug | With I enabled and no active incident, trigger an argument, demand, pickpocket or stall theft. Stay within 25 metres of Raúl. Toggle I off and on between tests. |
| P / run / click | At a close demand pay up to ₡8, escape beyond 26 metres or fight. A pickpocket takes up to ₡6. Catch up after the bump within 12 seconds or intervene in the chase. Mar pursues stolen produce. |
| Left / right mouse | Intervene within three metres of Raúl during a dispute, demand or chase. Light and heavy strikes require close range and clear contact. |
| G / hold Z / X | Shove, guard and step back in a player fight. Watch stamina. Withdraw beyond 14 metres to disengage. Guard stops stamina recovery. Rest seated to reduce wear. |
| U | Separate weapons practice. Z and X select grenade and rocket here. See earlier notes below. |

## What changed

- TimeWeatherManager drives six blended states, forecast timing, sunlight, lamp thresholds, sky, windows, road wetness and fog. IslandTerrain animates canopy vertices. StationOutdoors adds runtime awning, produce, wires, laundry, leaves, moths, rain and three puddles. StationAnimal uses the existing danger hook for five procedural animals.
- HealthSystem and PlayerController handle needs, stamina penalties, condition recovery and collision-based dodging. FieldPose and DailyGestures provide arm and head motions, props, steam, breath and cough cues. Fever tint respects screen distortion and reduced motion settings.
- AmbientNPC routes residents to the counter at 07–08, 12–13 and 18–19. Mar sweeps in the morning. Look for bags, umbrellas, a seated afternoon break, watch and collar gestures, yawning, and a late visit. Mario retains his bicycle route. Direct conversation and danger can interrupt routines.
- StationConflict owns the local encounter and uses the existing authorization, impact, audio, health and pose systems. Arguments progress through a shove, alternating blows and dispersal. Intervention switches to close combat with short local hit pauses, stagger, knockdown and temporary wear. Residents withdraw or call for help. Darkness raises demand probability while nearby lamps and crowds lower it. No new external assets.
- Earlier local work included in the bundle covers the fictional valley memory (22.5 seconds of running), workshop continuity, four Dr. Ruiz responses and a 3.6-second terminal walk. Recorded native clinic lines are pending.

## Verification and limits

Godot 4.8 passed all twelve runners below, including physics 85/85, menu 27/27, atlas 41/41 and community 40/40. Project validation checked 120 lines. The final headless logs had no reported errors or warnings.

From the project root on Linux, use fresh profiles to avoid changing saves.

```bash
node tools/validate_project.mjs
for suite in run_daily run_practice run_physics_tests run_overnight run_living_world run_island_atlas run_impacts run_menu_flow run_airport_audio run_community_bonds; do
  XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 60 --script "res://tests/$suite.gd" || exit 1
done
XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 60 --script res://tests/run_chapter_one.gd -- --skip --replay
XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 60 --script res://tests/run_chapter_resume.gd -- --resume
```

The daily runner checks midnight, lamps, rain, drying, shelter, alarm, lunch, real N/Y/I/1 input, a full dispute, servings, illness recovery, combat authorization, single-hit timing, guard, dodge, interruption, payment, theft, wallet recovery and campaign weather restoration. Scripted close-range cases position actors directly. These checks do not prove long-path navigation or visual quality. Godot standalone --check-only could not resolve project autoloads, so validation used the loaded project and headless scene runs.

No native display or GPU was available. Inspect shadows, puddle height, particle clipping, hand placement, posture and HUD spacing on hardware. Wet surfaces use material highlights. Rain is a local emitter with approximate cover. Animal and pedestrian paths are short and may snag or clip. This is one stall, one recurring rival and a small cast. Meal visits have no purchase economy. Cold and illness are gameplay abstractions. The cough uses a temporary gasp. Bespoke cough and sneeze recordings, smoking extras, deforming coat cloth, hygiene simulation, bruising and dirt materials, true indoor spaces, a full crowd and citywide crime persistence remain open. No measured graphical frame rate.

## Feature history

Generated with `git log --oneline 2dda883..HEAD` before the handoff commit. Run the same command to include the handoff itself.

```
4abdf79 Animate sagging wires, leaves and wind postures and respect reduced motion during fever
34b6aa0 Prevent stacked stamina recovery and clear guard and dodge on interruption
e90280b Verify real time and encounter inputs through a full bystander dispute
6743bf1 Weight street events by light and crowds and resolve demands, pickpockets and stall chases
d5a0c25 Add opt-in station disputes and stamina-based close combat with stagger and recovery
f99330d Schedule station meals, sweeping, rain shelter, shopping and evening routines
f3e98ba Link hunger, exposure and gradual recovery to standing and seated servings
6964875 Add wet station scenery, wind and weather-responsive strays and crows
eca0b09 Drive island lighting and forecasts from the shared clock with 24x time advance
```


## Previous local build — island practice and daily life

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
