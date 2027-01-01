# Opening asset manifest

Baseline: recovered Requiem to Die For source checkpoint `e8ea8d2` (derived from a15e92d, with SOLÍS recovery changes). GitHub main was separately checked at `b4460f0cb13c2e7ab167c342f30ba92ea9b5edce`. See the handover for adaptation notes.

## New / modified asset files

| Status | Repository path | Purpose / technical details | Provenance / installation |
|---|---|---|---|
| NEW | `assets/ui/identity/retrograde_emblem.svg` | Original 256×256 vector mark, ivory/copper, transparent; no embedded raster, typeface or image. | Created for Retrograde Studio. Editable source is the asset; imported by Godot 4.8 using standard SVG texture importer. Its SHA-256 and byte count are in ASSET_REGISTRY.json. |
| NEW import metadata | `assets/ui/identity/retrograde_emblem.svg.import` | Godot texture import, no special external dependency. | Generated locally, Godot reimports automatically. |
| RECONFIGURED | `default_bus_layout.tres` | Routes CinematicMusic via Music; BattlefieldAmbience via Ambience; Vehicles, CharacterFoley, VocalPerformance and UI via SFX. Master limiter remains. | No new audio data. Bus volumes honor existing settings. |
| RECONFIGURED | `project.godot` | Dark engine boot with no old splash image; 30 FPS cap, 60 Hz physics; default MSAA disabled. | No new raster splash. |
| RECONFIGURED | `cinematics/opening/title/title_overlay.gd`, `scripts/main/opening_gate.gd` | Consistent type, compositing, original mark, real status/progress, bounded interactive gaze, explicit title actions. | Programmatic UI; no external texture, shader or typeface. |
| RECONFIGURED | `cinematics/opening/cinematic_timeline.gd`, `cinematics/opening/quality_manager.gd` | Revised mix, fade, no initial blast, one-shot heartbeat, lower shadow/particle profile, suspend expired 3D world. | No existing media bytes changed; original animation and scripted continuity maintained. |

## Existing selected dependencies (no duplication or new distribution)

| Asset / exact drop-in location | Use | Provenance in baseline |
|---|---|---|
| `assets/ui/fonts/BarlowCondensed_400Regular.ttf`, `BarlowCondensed_700Bold.ttf` | All new UI type | SIL OFL 1.1; notice in `Licenses/Barlow-OFL-1.1.txt`. |
| `assets/ui/identity/requiem_wordmark.svg`, `long_way_home.webp` | Dramatic title reveal | Original vector and existing project ImageGen artwork; applicable project terms. |
| `assets/audio/ambience/valley_rain.wav`, `assets/audio/sfx/field_breathing.wav` | Low-level environmental entrance | Sonniss GDC 2024 licensed excerpts; Justsoundeffects, Jake Fielding, UberDuo. Registry has sources, lengths and excerpt offsets. |
| `assets/audio/music/warsaw_soft_piano.wav`, `assets/audio/ambience/coastal_waves.wav` | Coastal title release | Original studio procedural cues, reused rather than composing or sourcing new music. |
| `assets/audio/sfx/military_flyover.wav`, `startled_gasp.wav`, `distant_blast.wav`, `valley_impact.wav`, `valley_burst.wav`, `wood_debris.wav`, `field_walk_*.wav`, `field_run_*.wav` | Existing fictional memory cues | Sonniss/project-generated audio and original foley; details per registry. No standalone rights inferred. |
| `cinematics/opening/audio/heartbeat_tinnitus.wav`, `climax_scream_cut.wav` | Existing closing cues (heartbeat triggered once, intensity-scaled scream) | Baseline notes call them supplied; exact individual license records missing. No new files shipped. |
| `assets/kits/cast/wilhelm_field.glb`, `squad_field.glb`, `wilhelm_lay_to_idle.tres` | Original actor identity/recovery, squad and movement | Existing modular cast and retargeted CC0 Quaternius animation. Current remote main uses distinct Solís squad rigs; preserve those in integration. |
| `assets/kits/vehicles/valley_huey.glb`, `assets/kits/nature/`, `assets/kits/coast/PalmTree_4.glb`, `assets/textures/pbr/coastal_sand/`, `cinematics/opening/environment/` | Existing 3D valley and terrain | Studio assets and CC0 kits, exact source attribution as available in baseline registry/LICENSES.md. |

**Audit:** 1,517 tracked baseline paths; 738 under assets. 382 tracked media resources across assets and cinematics/opening; 373 existing registry records; 18 media paths (all in cinematics/opening) had no exact-path registry entry. Registry paths all existed locally. Those 18 are recorded below. This is an inventory and focused cinematic dependency review, not a complete legal audit or a claim that all 382 media files visually meet final production quality.

No new music, external sound, textures, 3D models or animations are necessary to run this iteration. Studio intentionally opens in silence, followed by the existing world sound; no network asset dependency or missing drop-in requirement. No external source links are presented as independently verified download URLs because external downloads were unavailable. The shipped emblem is original. Existing sources are preserved, not recertified. See `Licenses/Opening_Asset_Terms.md`.

## Inherited exact-path registry gaps (pre-existing)
- `cinematics/opening/audio/battlefield_ambience.wav`
- `cinematics/opening/audio/cello_requiem_motif.wav`
- `cinematics/opening/audio/climax_scream_cut.wav`
- `cinematics/opening/audio/heartbeat_tinnitus.wav`
- `cinematics/opening/audio/huey_rotor_loop.wav`
- `cinematics/opening/audio/mud_footsteps_flee.wav`
- `cinematics/opening/environment/burning_hut_ruin.glb`
- `cinematics/opening/environment/concealed_pit_trap.glb`
- `cinematics/opening/environment/crater_mud_berm.glb`
- `cinematics/opening/environment/fallen_mossy_log.glb`
- `cinematics/opening/environment/jungle_fern_clump.glb`
- `cinematics/opening/environment/m1_helmet_1968.glb`
- `cinematics/opening/environment/sandbag_bunker_1968.glb`
- `cinematics/opening/environment/tropical_canopy_tree.glb`
- `cinematics/opening/environment/uh1_huey_1970s.glb`
- `cinematics/opening/environment/uh1_huey_wreckage.glb`
- `cinematics/opening/environment/valley_pond.glb`
- `cinematics/opening/environment/vietnam_jungle_hut.glb`

## Solís return and swimming pass • 31 December 2026

- scripts/main/title_backdrop.gd adds a procedural clock, lockers and workshop supplies to the existing diorama. Uses the existing sedan and palm assets. No new external media.
- scripts/main/title_screen.gd reuses the existing wordmark, project artwork and menu theme. Live scenery defaults on for new settings. Reduced motion uses still artwork.
- scripts/character/field_pose.gd changes the procedural stroke, head and foot transforms on the existing rig.
- scripts/world/island_sea.gdshader aligns the ocean grid with translated campaign terrain. The ocean and river scripts sample the same local domain.

These are original edits to supplied project code. Existing project licenses and attribution remain applicable. No new provider, voice, font, music or sample license.

## Morning routine

No new or modified media files. The wardrobe duplicates the existing Athletic knit material of assets/kits/cast/wilhelm.glb in memory for Will alone. The bathroom uses existing CPU water particles and character gestures plus procedural wrist motion. The front door reuses assets/audio/sfx/door_latch.wav and the existing hinged door sounds. All original license terms remain unchanged.

## Therapy follow-ups and Colmado Navarro

No new or modified media files. Reused the café and shop cast, existing produce displays, marketplace and coastal ambience, and original voice recordings. Procedural wave and camera placement changes live in code. Existing licensing terms remain unchanged.

## Scenic navigation

Updated data/map/puerto_solis_atlas.json with original game coordinates taken from scripts/world/climb_training.gd and scripts/missions/mission_01_world.gd. The existing tower, scenery, fonts and UI are reused. No imported media or new external licenses.

## Coastal services • Puerto Solís to Isla Libre

Original code generates open passenger cabins, glazing, sliding doors, seating, cab fittings, lights, rolling stock, platforms, ramps, rail and sleepers. No third-party models or sounds added. Reused the existing Quaternius-derived hector, traveler, resident, neighbor, fisherman and assistant rigs under assets/kits/cast/solis_*.glb and assets/audio/sfx/door_latch.wav. See LICENSES.md. See Licenses/Transit.md for all texture URLs, hashes and creators. Each image includes its Godot .import settings. The scene test exports geometry descriptions for an offline preview, without any new runtime dependency.

| File under assets/textures/transit | Surface | Creator | License |
|---|---|---|---|
| brown_leather_Diffuse.jpg | Seat upholstery | Rob Tuytel | CC0 1.0 |
| brown_leather_nor_gl.jpg | Seat upholstery | Rob Tuytel | CC0 1.0 |
| brown_leather_Rough.jpg | Seat upholstery | Rob Tuytel | CC0 1.0 |
| rubber_tiles_Diffuse.jpg | Floor | Amal Kumar | CC0 1.0 |
| rubber_tiles_nor_gl.jpg | Floor | Amal Kumar | CC0 1.0 |
| rubber_tiles_Rough.jpg | Floor | Amal Kumar | CC0 1.0 |
| metal_plate_02_Diffuse.jpg | Chassis trim and seat supports | Rob Tuytel | CC0 1.0 |
| metal_plate_02_nor_gl.jpg | Chassis trim and seat supports | Rob Tuytel | CC0 1.0 |
| metal_plate_02_Rough.jpg | Chassis trim and seat supports | Rob Tuytel | CC0 1.0 |

The town atlas at data/map/puerto_solis_atlas.json includes six project-authored post-unlock stop markers. Offline previews are handover evidence rendered in Blender from the runtime geometry with the three CC0 surface sets. They are not loaded by the game.

## Calle de las Palmas
scripts/world/palmas_traffic.gd generates crossing stripes, signals, planted dividers, taxi signs, vehicle lighting, motorbike additions, ride UI and a positional dual-tone horn at runtime. Two taxi locations in data/map/puerto_solis_atlas.json. Existing Taxi.glb, NormalCar1.glb, Cop.glb, Bush_Common, character rigs and station bicycle reused unchanged. See Licenses/Palmas.md.

## Palmas passenger service
scripts/world/station_bicycle.gd adds spinning wheel assemblies. scripts/world/palmas_traffic.gd adds runtime saddle, grips, lamps, footrests and MOTO signs. scripts/character/field_pose.gd adds driver and pillion poses. Reuses solis_customer.glb, the existing fisherman and the loaded player model. No new imported assets. See Licenses/Palmas.md.
