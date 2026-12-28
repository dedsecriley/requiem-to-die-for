# Chapter I • The War Within

[Canonical script](REQUIEM_TO_DIE_FOR_CHAPTER_I.md) governs story order. Keep the existing Puerto Solís, Puerto Rico, 1976 setting. The older OpenSpec homecoming proposal combines three missions. Its airport, home, clinic and beach suggestions can be reused in the order below. The ferry and scenic overlook are outside this chapter.

## Play and review

Run `tools/chapter_one.sh play` from the project root. The review pack uses the local Godot 4.8 binary. After a fresh checkout run `tools/chapter_one.sh build` first or run `tools/chapter_one.sh` for the source version. Set GODOT to the engine path if the local cache is absent. The normal project main scene still opens the older campaign.

The prologue depicts fictional wartime distress with sudden sounds. Space skips to the title. Press a key or controller button to enter the airport. Space skips the current shot sequence. Walk toward the taxi with W and steer with the mouse. Esc opens settings during the airport sequence. The preview ends after “Long enough.” Close the window to exit. The dedicated chapter_one_preview slot resumes via `tools/chapter_one.sh resume`. Replaying a fresh run replaces that preview checkpoint.

## Script and runtime mapping

Run `python3 tools/chapter_one_script.py` to regenerate [chapter data](data/campaign/chapter_one.json). It checks the mission order, all 70 lines and the four arrival lines against the playable dialogue. Only the airport exchange is currently wired to this chapter's dialogue playback. The remaining entries are authored data for development. The legacy campaign IDs retain their original meanings.

| ID | Storyboard and handoff | Review state |
|---|---|---|
| CH01_PROLOGUE | Darkness → jungle → rise → flight → fall → heartbeat → title confirmation | Reused opening reaches title around 52 seconds. Needs the longer scripted edit, improved movement and lighting. |
| CH01_M01 | Families meet while Wilhelm waits alone → approach taxi → four-line exchange → street journey → bungalow → bag, rooms, photos, bed → nightmare → wake | Playable through taxi dialogue. Walk and taxi checkpoints tested. No completion flag. |
| CH01_M02 | Attend Dr. Ruiz’s appointment → optional conversation → treatment plan → clinic exit | Reuse clinic and Elena rig. All response paths must retain care and lead to finding Mateo. |
| CH01_M03 | Country shop reunion → companion beach stroll → Mateo drives → spare room → overnight safehouse | Reuse Mateo, coastal terrain and sedan. Needs shop, house, passenger staging, collision-aware follow and overnight save. |
| CH01_M04 | Organize workshop → inspect, repair and test-drive → receive payment → visitor → Mateo explains Graviera | Reuse workshop, parts stations, vehicle damage and business fields. Require a single payment across reload and unlock ownership after the conversation. |
| CH01_M05 | Ordinary work → customer → controlled incident → Mateo returns → two days later in hospital → closing montage | Requires antagonist and customer rigs, hospital and rain staging. Keep responsibility with Wilhelm. No combat prompt, reward or repeatable incident. Keep concealment offscreen. Commit consequences once, then chapter completion after montage. |

## Reuse inventory and review criteria

- **Game direction, narrative and cinematics.** Keep the Vietnam prologue distinct from the short memory after resting at home. Next review should follow the taxi from passenger perspective through occupied streets to the house, test each home objective, then play and skip the nightmare. Confirm that only a completed rest and nightmare unlock the clinic.
- **Environment, characters and animation.** The registry contains 51 GLBs, two glTF scenes and two buffers, 15 PBR textures and one atlas. Reuse the bilingual pavilion blockout, existing clinic, house, market, coastal road, garage, civilian and military Wilhelm rigs, Mateo, Elena and driver. The bag is a temporary procedural prop. Close shots show shirt penetration and stiff poses. Refine body weights, strap contact, eye alignment and lighting before final approval.
- **Gameplay, vehicles and NPCs.** Reuse the player controller, vehicle physics, interaction anchors, companion and ambient actors. Correct right-side cockpit placement, show occupants, test entry and exit, and add traffic, pedestrian schedules and persistent ownership. The preview's isolated save covers only the approach and exchange.
- **Sound.** The registry contains 48 OGG voices and 26 WAVs. Four preview lines use temporary synthesis. Existing cues include footsteps, engine, rain, sea and interior room tone. Airport activity, market and street beds, mechanical detail, final dialogue and scoring need production. Review legacy licenses before distribution.
- **QA and performance.** Run the two preview tests in disposable profiles. The recording uses controller confirmation and simulated forward input. Check every shot in addition to the tests. Headless exit warnings about live resources remain open.
