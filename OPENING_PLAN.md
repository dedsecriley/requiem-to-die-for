# Chapter I • The War Within

[Canonical script](REQUIEM_TO_DIE_FOR_CHAPTER_I.md) governs story order. Keep the existing Puerto Solís, Puerto Rico, 1976 setting. The older OpenSpec homecoming proposal combines three missions. Its airport, home, clinic and beach suggestions can be reused in the order below. The ferry and scenic overlook are outside this chapter.

## Play and review

Run `tools/chapter_one.sh play` from the project root. The review pack uses the local Godot 4.8 binary. After a fresh checkout run `tools/chapter_one.sh build` first or run `tools/chapter_one.sh` for the source version. Set GODOT to the engine path if the local cache is absent. The normal launch now enters the Retrograde studio gate on a fresh profile and opens the existing title menu for returning saves.

The prologue depicts fictional wartime distress with sudden sounds. Hold E / Space (or controller X) to skip the opening nightmare to the title. Continue to Puerto Solís with Enter, controller A, or the button. Later cinematics retain their existing skip binding. Press R on foot to replay the most recent cut in the current session. Esc opens accessibility settings.

Use WASD and the mouse to move, Shift to run, Space to jump on foot, M to open the map and E at the gold marker. The clinic accepts keys 1–4 or a click. In the garage, enter the sedan with E. Drive south with W and reverse with S to return to the marker. The car exits automatically on return. F exits early and E near the sedan re-enters it.

The dedicated chapter_one_preview slot resumes via `tools/chapter_one.sh resume`. Starting a fresh run replaces the checkpoint. Saving occurs on entry to each stage and between beach lines. Resuming a cinematic starts that cut again. The payment and the garage incident each have a separate outcome flag. The final save opens the chapter completion screen.

## Script and runtime mapping

Run `python3 tools/chapter_one_script.py` to regenerate [chapter data](data/campaign/chapter_one.json). The [chapter controller](scripts/main/chapter_play.gd) uses its dialogue IDs and the [recorded lines](data/dialogue/chapter_one.json) alongside the four taxi recordings. The [stage sets](scripts/world/chapter_sets.gd) extend the existing Puerto Solís world. The older campaign uses a separate save.

| ID | Playable sequence | Review notes |
|---|---|---|
| CH01_PROLOGUE | Wartime memory, title and confirmation | Existing opening runs about 52 seconds. The script targets 90–120 seconds. |
| CH01_M01 | Airport, taxi, street ride, bungalow, bag, kitchen, photo, radio, bedroom and nightmare | The yellow taxi stops on Calle de las Palmas. Follow the marker from the sidewalk to the front door. The nightmare uses the same uniform and face as the prologue. |
| CH01_M02 | Visit Dr. Ruiz, talk, select a response, leave | All four options grant follow-up care. The choice is stored for future dialogue. |
| CH01_M03 | Shop reunion, beach walk, drive, dinner and overnight stay | Six lines play while walking. Mateo follows a fixed offset. The drive uses exterior tracking shots. |
| CH01_M04 | Workshop, repairs, test drive, payment, visitor and Graviera conversation | The test uses the sedan with real wheel physics. The repair is a sequence of contextual actions. The $45 payment is applied once. |
| CH01_M05 | Workday, rain, memory, customer, scripted incident, Mateo’s return, hospital and closing montage | The incident has no combat input or reward. The hospital conversation and montage lead to the completion flag. |

## Review and limitations

Run `XDG_DATA_HOME=$(mktemp -d) .tools_cache/godot --headless --fixed-fps 60 --script tests/run_chapter_one.gd -- --walk --drive --realtime` for the complete route. This skips the prologue to the title, uses simulated movement, confirms all 70 spoken lines and checks five mission completions, payment and ending flags. Remove `--realtime` to advance the cinematic timeline one beat at a time. Add `--opening --motion` to include the prologue, a jump and a taxi clearance check. Add `--skip --replay` for skip and replay checks. Use `--stop=incident` followed by `--resume` with the same disposable profile to check restoration. A graphical run with `--capture` writes stills in build/.

The five missions form a short playable draft. Travel between districts uses staged arrivals. A full pass from title confirmation takes about five and a half minutes in the automated run. The script calls for longer exploration, more street activity, more detailed repair work, a functioning business, vehicle customization, NPC schedules and richer faction behavior. The modular cast uses procedural hand, leg, eye and brow motion. The garage incident includes hand tracking, a dropped wrench and a fall. The hospital needs more set dressing. Temporary Piper voices share a voice across the driver, visitor and customer. Further review should cover in-car performances, more natural pauses and the final sound mix.

## Exploring the interiors

Press E at the chapter completion card to return to Puerto Solís. Approach a door, window, sofa, bed, washbasin, bookshelf, reception desk or wardrobe and follow the E prompt. Prepare toast and fruit at either kitchen counter, then eat at the table. Use E or move to stand up. Story objectives take precedence during missions. Room changes are saved to the chapter slot. The wardrobe toggles glasses. Cooking and washing are short contextual actions. Mateo and Dr. Ruiz alternate brief work and idle poses.
