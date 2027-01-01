# LICENSES.md — Requiem to Die For Asset & Dependency Provenance

Every external, procedural, and generated asset in this repository is tracked in `ASSET_REGISTRY.json` and documented here.

## Code & Original Narrative
- **Original GDScript, Tools, Screenplays (Missions 01 & 02), and Design Documents**: Original work created for **Requiem to Die For**.

## Procedural 3D & Synthesized Music Assets
- `assets/vehicles/coachwork/*.glb` adapts seven Quaternius Realistic Car Pack shells under CC0 1.0 Universal. Game Studio generated the front doors, fittings, registration plates and interior additions. Studio additions are original project work with all rights reserved. The source meshes retain CC0 terms.
- `assets/vehicles/solis_cabin.glb` is original studio geometry and materials generated with Blender 5.3 from Game Studio’s `projects/requiem/cabin.py`. All rights reserved by the project. No third-party textures or meshes are embedded.
- All procedurally generated 3D characters, vehicles, workshop equipment, and acoustic music cues produced by `tools/blender/` and `tools/audio/` are original studio assets.

## Offline Neural Voice Acting
- **120 OGG Voice Lines** use ElevenLabs eleven_v3 (73 Chapter I takes), Piper (visitor and legacy dialogue), with browser **Web Speech API** fallback.

## Puerto Solís environment kits

- **Downtown City MegaKit Standard** by Quaternius. The supplied License_Standard.txt dedicates the models to [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Six models use replacement materials. Two road markings share the original decal atlas in assets/kits/downtown.
- **Auto Garage & Gas Station Kit Sampler**. The supplied LICENSE.txt specifies [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Four recolored models in assets/kits/garage retain the original animations. The game adds a period meter.

## Third-Party Open-Source / CC0 Assets
| Asset ID | Source | Author | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `monsoon_rain_cc` | [Wikimedia Commons Open API](https://commons.wikimedia.org/wiki/File:Rain_and_thunder.ogg) | User:Caesar | Public domain | Audio field recording, peak-limited to -1.5 dBFS |
| `door_latch_cc` | [Wikimedia Commons Open API](https://commons.wikimedia.org/wiki/File:E3-2000_door_open%26close.ogg) | Hitachi-Train (talk) | CC BY-SA 3.0 | Audio field recording, peak-limited to -1.5 dBFS |
| `pbr_coastal_asphalt` | [Poly Haven: Aerial Asphalt 01](https://polyhaven.com/a/aerial_asphalt_01) | Rob Tuytel | CC0 1.0 Public Domain | 2K albedo and 1K normal and roughness from 4K sources |
| `pbr_coastal_sand` | [Poly Haven: Aerial Beach 01](https://polyhaven.com/a/aerial_beach_01) | Rob Tuytel | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_wood_planks` | [Poly Haven: Black Painted Planks](https://polyhaven.com/a/black_painted_planks) | Dimitrios Savva | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_workshop_concrete` | [Poly Haven: Anti Slip Concrete](https://polyhaven.com/a/anti_slip_concrete) | Charlotte Baglioni | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_painted_concrete` | [Poly Haven: Concrete Wall 004](https://polyhaven.com/a/concrete_wall_004) | Charlotte Baglioni and Dario Barresi | CC0 1.0 Public Domain | 2K albedo and 1K normal and roughness from 4K sources |

## Chapter I dialogue and props

The 73 ElevenLabs v3 performances in `assets/audio/voice/chapter_01/` use the project script and the six user-selected voices in `tools/elevenlabs_cast.json`. Usage is subject to the generating account's ElevenLabs terms and applicable voice permissions. Commercial distribution rights have not been verified. The mouth cues in `data/chapter_lipsync.json` were generated locally from these performances using Rhubarb Lip Sync 1.14.0. No voice models or recognizer binaries are distributed.

The three separate visitor lines use Piper 1.9.2 [Joe medium](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/joe/medium/MODEL_CARD) with CC0 source data. The Godot canvas bag and terminal geometry are original project code.

The Chapter I bed, chair, window, pot and desk are converted Quaternius assets from the Ultimate House Interior, Survival and Furniture packs under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The Blender conversion recipe is in the studio workspace at `projects/requiem/work/chapter_one_props.py`.

Legacy voice audit remains open. The [Ryan medium card](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/ryan/medium/MODEL_CARD) identifies CC BY-NC-SA 4.0 training data. Do not infer commercial clearance for legacy audio from blanket MIT/CC0 registry labels. Identify the precise historical models and line assignments before distribution.

## Arrivals cart

`assets/props/arrivals_cart_1976.glb` is original studio geometry and materials created in Blender 5.3.0 for Requiem to Die For. The project may modify and ship it with the game. No external asset dependencies or third-party attribution. Editable source and generation recipe live in `game-studio/projects/requiem/work/airport_v2/`.

## Poly Haven props

- [Vintage Suitcase](https://polyhaven.com/a/vintage_suitcase) by Maximilian Schuster. CC0 1.0. Variant 01 is used at the airport.
- [Wooden Crate 01](https://polyhaven.com/a/wooden_crate_01) by James Ray Cock. CC0 1.0. Used for the market parts pickup.

The studio exported both props from the supplied Blender files with 2K color and 1K material maps.

## Quaternius character and nature kits

The supplied Ultimate Modular Men (February 2022), Ultimate Modular Women (April 2022) and Stylized Nature MegaKit Standard licenses specify [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Both character license files use the title Ultimate Modular Males. The models and textures are by Quaternius.

- The civilian exports in `assets/kits/cast` retain nine clips per rig. The field uniforms combine the Adventurer kit with the Casual_Hoodie and Casual_2 heads. The game applies procedural poses to the modular animations. The game adjusts clothing and skin colors, reshapes the driver's cap and animates the mouth, eye and brow surfaces where available.
- The nature kit in `assets/kits/nature` includes CommonTree_1, Fern_1, Bush_Common and Grass_Common_Short. The bush uses the kit's green normal-tree foliage texture.
- The original packs are in `art/inbox`. Individual sources and SHA-256 hashes are recorded in the registry.

## Puerto Solís furnishings and market

The supplied Quaternius packs use [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The studio converted the selected OBJ meshes to GLB, centered them at ground level and adjusted material roughness.

- Furniture Pack (March 2019) supplies the bookcase.
- Ultimate House Interior Pack (June 2020) supplies the sofa, lamp, plant and table.
- Ultimate Food Pack (October 2019) supplies the bananas, avocados and coconuts.
- Nature Crops Pack (January 2020) supplies the palms.
- Survival Pack (September 2020) supplies the first aid kit.

The source catalog lists other packs for review. The Animated FPS Guns folder lacks a license file. The Sonniss Game Audio GDC Bundle 2024 Part 8 is archived with its supplied license and credit spreadsheet. The game uses 17 edited cues under the supplied Sonniss Game Audio GDC Bundle agreement, which permits modification and synchronization in games. Source credits and excerpt times are recorded in ASSET_REGISTRY.json.

- Jake Fielding supplied the voices and insects for the airport and the town square recording for the market.
- Pole Position Production supplied the Beechcraft Baron 58 landing for the aircraft pass.
- Bryan Gold supplied the 1967 Corvette door recording used for the sedan.
- Rogue Waves supplied the wooden door recording used for opening and closing the house door.

The Realistic Car Pack (November 2018) supplies the Taxi and NormalCar1 bodies under CC0 1.0. The chapter uses original procedural wheel assemblies. The food pack also supplies bread, plates, oranges and apples. The house pack supplies the carpet. The conversion recipe is in the studio workspace at `projects/requiem/work/chapter_one_street.py`.

## Opening helicopter

The studio created `assets/kits/vehicles/valley_huey.glb` in Blender 5.3 using original geometry and materials. Requiem to Die For may modify and distribute the model with the game. The source is in `game-studio/projects/requiem/work/valley_huey.blend` and the generator is in `tools/blender/build_valley_huey.py`.

## Opening recovery animation

Quaternius supplied `LayToIdle` in Universal Animation Library 2 Standard under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The project retargets the 47 samples from `UAL2_Standard.glb` to Wilhelm’s field rig in `assets/kits/cast/wilhelm_lay_to_idle.tres`. Run `python tools/blender/retarget_lay_to_idle.py` with NumPy and the original pack in `art/inbox/puerto_solis_packs` to rebuild it.

The additional Sonniss cues use recordings by Pole Position Production, Justsoundeffects, Jake Fielding, UberDuo, David Dumais, Mechanical Wave and InMotionAudio. The registry records the individual files and excerpt times. The original supplied running, scream, heartbeat and title cues remain in the opening.

The source archive and duplicate batches are in art/inbox. The game uses only the edited cues.

## Wilhelm portrait revision

The January 2027 finish on both kit variants uses the existing studio-owned JumpTakeoff, JumpAir and Land actions from `assets/characters/char_wilhelm.glb`. Game Studio's `wilhelm_finish.py` transfers joint movement and adjusts facial relief, shading normals and garment weights. The existing Quaternius base terms and studio additions remain in effect.

The bodies, wardrobe, skeletons and base actions in `assets/kits/cast/wilhelm.glb` and `assets/kits/cast/wilhelm_field.glb` derive from Quaternius Ultimate Modular Men (CC0 1.0). The studio added custom Blender geometry, facial shape keys, and a texture from the approved AI-generated short-haired portrait (local SDXL concept refined with OpenAI image generation). These additions are project assets. The CC0 dedication for the original kit applies to the underlying kit. No separate redistribution license is granted here for the additions.

The embedded HarborKnit texture in the civilian Wilhelm revision is original procedural studio work generated in Blender under the project terms above.

The fitted helmet mesh, retaining band and procedural leaf-pattern cloth inside `assets/kits/cast/wilhelm_field.glb` are original studio additions under the Wilhelm project terms above.

The embedded Harbor knit and Jungle cotton fabric atlases, including pocket detailing and seams, are original procedural Game Studio work under the Wilhelm project terms above.

## Puerto Solís ensemble

The 23 `assets/kits/cast/solis_*.glb` models use the project's Quaternius Ultimate Modular Men and Women rig donors (CC0 1.0). The facial topology, shape keys and fitted helmet geometry come from the studio's Wilhelm models. The studio created the character variations, wardrobe treatments, hairstyles, accessories and shader bindings. The original fictional portrait atlases `solis.png` and `solis_field.png` were generated with OpenAI image generation for this project. Project terms apply to these additions. No separate redistribution license is granted for them.

Run `python tools/build_solis_cast.py` from the project root with NumPy installed to rebuild the GLBs and their registry entries. Keep the source rigs and the two PNGs. Godot applies the atlas, eye, mouth and clothing shaders when the character rig loads. A standalone GLB viewer shows the fallback materials.

## Aero Solís passenger jet

`assets/kits/vehicles/solis_jet.glb` is an original studio model with fictional airline markings. The Blender source and generator are in the game-studio repository under `projects/requiem/work/solis_jet.*`. The lettering uses Blender's built-in font converted to mesh. Project terms apply to the model. No separate redistribution license is granted.

## Puerto Solís arrival sound

The studio generated the aircraft cabin ambience (`assets/audio/ambience/solis_cabin.wav`) and runway pass (`assets/audio/sfx/solis_landing.wav`) using OpenAI Sound for this game. Project terms apply. No separate redistribution license is granted.

## Valley opening effects

The studio generated `assets/audio/sfx/valley_impact.wav` and `assets/audio/sfx/valley_burst.wav` with OpenAI Sound for this project. Project terms apply. No separate redistribution license is granted.

## Valley rain pond

The studio made `cinematics/opening/environment/valley_pond.glb` in Blender from original geometry and materials. The editable source and build script are in the game-studio repository at `projects/requiem/work/valley_pond.blend` and `projects/requiem/work/valley_pond.py`. Project terms apply.

### Wilhelm’s bungalow studio pass

The fitted scene `assets/kits/home/wilhelm_home.glb` combines original project carpentry, lighting layout, trim, tilework and framed artwork with Quaternius Ultimate House Interior Pack (June 2020) components under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The source models are Kitchen_Oven, Kitchen_Sink, Kitchen_Cabinet1, Bathroom_Sink, Bathroom_Toilet, Bathroom_Mirror1, Bathroom_Bathtub, Bathroom_Towel, Light_Ceiling1, Light_Desk, Carpet_2, Houseplant_3 and Curtains_Double. They were resized, positioned and recolored using Blender 5.3. Editable source and conversion script live in the game-studio repository under `projects/requiem/work/wilhelm_home/`. Project-authored additions retain the project’s existing terms.

### Solís tabletop and seating collection

The solis_radio, solis_frame, solis_sofa, solis_armchair and solis_dining_chair GLBs under assets/props are original project models made in Blender 5.3. They retain the project’s existing terms. Source recipes and Blender scenes are in game-studio/projects/requiem/work/wilhelm_home. The frame displays the existing registered home-screen landscape at runtime.

The accompanying solis_phone, solis_coffee_table, solis_bench, solis_cafe, solis_mangoes and solis_panel_truck models are original project assets under the same terms. The café assembly reuses the project’s dining chairs. See neighborhood.py and prop_tools.py in the same Studio folder.

## Workshop spanner

`assets/props/shop_spanner.glb` is original project artwork generated with Blender by `tools/forge_spanner.py`. Project rights reserved. No third-party components.

## Field boot sounds

The eight `assets/audio/sfx/field_walk_0.wav` through `field_walk_3.wav` and `field_run_0.wav` through `field_run_3.wav` effects are original project foley synthesized by `tools/audio/field_boots.py`. Project rights reserved. No third-party samples.

## The War Within — 1976 Morality Reward Props
- `assets/props/prop_fruit_basket_1976.glb`, `assets/props/prop_produce_crate_1976.glb`, `assets/props/prop_hibiscus_tea_1976.glb`, `assets/props/prop_homemade_meal_1976.glb`, and `assets/props/prop_thank_you_letter_1976.glb` are original studio procedural 3D assets generated in Blender 5.3 via `tools/blender/build_morality_reward_props.py` for Requiem to Die For.

## Title and menu identity

- `assets/ui/identity/requiem_wordmark.svg`: original hand-constructed vector lettering for Requiem to Die For; no imported game logos or third-party letter outlines.
- `assets/ui/identity/long_way_home.webp`: original OpenAI ImageGen-generated artwork from the approved project concept, edited to remove all UI and lettering and converted to WebP. Project use subject to applicable OpenAI terms. Not a screenshot of the engine.
- Barlow Condensed Regular and Bold by The Barlow Project Authors (https://github.com/jpt/barlow), included under SIL Open Font License 1.1. See `assets/ui/fonts/Barlow-OFL.txt`.

## Grounded gameplay fleet and arsenal
- `assets/kits/vehicles/{Cop,NormalCar2,SUV,SportsCar,SportsCar2}.glb`: Quaternius Realistic Car Pack (November 2018), user-supplied OBJ archive with included CC0 1.0 Universal public domain dedication. Body-only conversion using Blender 4.3.2; procedural wheels remain independent. Existing NormalCar1 and Taxi registrations are unchanged.
- `assets/weapons/{baseball_bat,crowbar,kabar,machete,fire_axe,sledgehammer,m1911,revolver,m3,m16,akm,shotgun,hunting_rifle,m79,m67}.glb` and `assets/props/tropical_gazebo_1976.glb`: Original Project Assets generated using `tools/build_1976_arsenal.py` from original low-poly geometry; no third-party meshes, textures or proprietary artwork copied. Project rights reserved.

## Valley opening effects

The studio generated `assets/audio/sfx/valley_impact.wav` and `assets/audio/sfx/valley_burst.wav` with OpenAI Sound for this project. Project terms apply. No separate redistribution license is granted.

## Valley rain pond

The studio made `cinematics/opening/environment/valley_pond.glb` in Blender from original geometry and materials. The editable source and build script are in the game-studio repository at `projects/requiem/work/valley_pond.blend` and `projects/requiem/work/valley_pond.py`. Project terms apply.

## Field boot sounds

The eight `assets/audio/sfx/field_walk_0.wav` through `field_walk_3.wav` and `field_run_0.wav` through `field_run_3.wav` effects are original project foley synthesized by `tools/audio/field_boots.py`. Project rights reserved. No third-party samples.

## Village and homesteads

Quaternius, CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/
User-supplied Farm Buildings, Furniture, Ultimate House Interior, Ultimate Food, Ultimate Animated Animals, Ultimate Modular Men and Women, and Sushi Restaurant Kit (https://quaternius.com/packs/sushirestaurantkit.html). See ASSET_REGISTRY.json for source paths. Selected OBJ/MTL pairs converted to GLB in Blender 4.3 and embedded glTF buffers repacked as GLB. Godot extracts the embedded sushi atlas PNGs during import.

## Stage 2 water traversal (2026-12-30)

The runtime Puerto Solís beach ramp mesh and collision in `scripts/world/puerto_solis.gd` and the procedural treading pose in `scripts/character/field_pose.gd` are Original Project Assets. They reuse existing project materials and the previously licensed character rig, respectively. No new third-party asset binaries were imported. The proposed private `shiven24k/game-studio` collection is not currently accessible from the workspace; its inclusion and licensing are unverified. The new inventory utility reports candidate files and does not infer permission.

## Stage 2 climbing pilot (2026-12-30)

The timber practice tower, collision-backed deck, fixed ladder and fixed rope in `scripts/world/climb_training.gd` are Original Project Assets generated as Godot meshes. The authored climb route and alternating grip/foot trajectories in `scripts/world/climb_route.gd` and associated procedural pose in `scripts/character/field_pose.gd` are original code using the previously licensed rig. No external asset binaries are included in this checkpoint.

## Training zipline

The split rear railing in scripts/world/climb_training.gd and the frames, cable, trolley and grip in scripts/world/zipline.gd are Original Project Assets generated in Godot. No new external files were imported.

## Sierra del Viento
Rock Face by Greg Zaal (photography) and Dario Barresi (processing), [Poly Haven](https://polyhaven.com/a/rock_face), [CC0](https://polyhaven.com/license). Original 1K JPEG diffuse, OpenGL normal and roughness maps in assets/textures/pbr/rock_face. All three downloads matched the file API checksums. The ridge height function, segmented slope materials and trail posts are original procedural project work.

## Isla Libre vegetation and terrain detail (5.1–5.3)

The following files in `assets/environment/isla/` were normalized, recolored and vertex-painted with `tools/build_island_flora.py`. The user supplied the packs with CC0 1.0 Universal dedications. See https://creativecommons.org/publicdomain/zero/1.0/.

- Quaternius, Ultimate Nature Pack (Jun 2019), OBJ sources for CommonTree_1.glb, CommonTree_4.glb, PalmTree_1.glb and Plant_3.glb.
- Kay Lousberg, KayKit Forest Nature Pack 1.0 FREE, glTF source for Bush_1_A_Color1.glb.
- Kenney, Nature Kit 2.1, GLB source for rock_largeA.glb.

Cosindra 6 Free Heightmaps supplied the mountain-pass and river-valley inputs for viento_detail.png. The pack README allows personal and commercial projects without attribution and prohibits resale or standalone redistribution of the files. Only the combined, downsampled local deviations are included in the game. Original maps are excluded.

The island terrain and vegetation scripts, placement, collision generation and wind and ground shaders are original project work. The cliff textures retain the previously documented Poly Haven license.

## Río Esperanza (5.4–5.5)

Original Project Assets include the authored channel and lake cross-sections, procedural bridge and driftwood meshes, waterfall and river geometry, spray, mist, shader effects and synthesized filtered noise. These are generated at runtime by scripts/world/esperanza.gd, river_reach.gd, river_surface.gdshader and island_sea.gdshader. The revised terrain, bank material and scatter reuse the existing Poly Haven, Cosindra, Kenney, KayKit and Quaternius inputs documented above. No additional third-party models, recordings or source packs are distributed.

## Stage 5.6 — Isla Libre coast

The sea grid, two travelling wave components, tidal beach material, eastern headland and floating branches are Original Project Assets generated in scripts/world/island_ocean.gd, island_sea.gdshader, island_geography.gd, island_ground.gdshader and island_terrain.gd. Shore rock scatter reuses the registered Kenney rock_largeA model under CC0. Existing Poly Haven textures retain their documented license. No new third-party files were imported.

### Shared asset sources

The five character albedos live in `assets/characters/textures/`. Workshop and stucco surfaces share Poly Haven Anti Slip Concrete maps in `assets/textures/pbr/workshop_concrete/` (CC0). The two MakeHuman OBJ source meshes retain their CC0 header terms.

## Opening branch — Retrograde Studio
The new original mark `assets/ui/identity/retrograde_emblem.svg` is editable geometric SVG created for this game. No third-party media or font was newly acquired. The opening keeps the existing font, score and scene assets subject to their original terms. See `Asset_Manifest.md` and `Licenses/Opening_Asset_Terms.md` for the new asset and inherited licensing limitations. Do not use the delta as evidence of clearance for an entire redistributable game.

## Pause Menu & 1976 Car Radio Music (CC0 1.0 Public Domain)

All four music tracks below are dedicated under **CC0 1.0 Universal (Public Domain)** (`https://creativecommons.org/publicdomain/zero/1.0/`):
- `assets/audio/music/pause_sanctuary_cc0.mp3`: Trimmed 2:15 acoustic excerpt from *The Dust That Rises* by Daniel William Lawrence (`https://archive.org/details/the-dust-that-rises-full-album`, CC0 1.0).
- `assets/audio/music/radio_folk_1976_cc0.mp3`: Trimmed 2:15 acoustic folk excerpt from *Ghostman Blues* by Daniel William Lawrence (`https://archive.org/details/ghostman-blues-full-album`, CC0 1.0).
- `assets/audio/music/radio_bossa_1976_cc0.mp3`: `water-bossa-music-169547.mp3` by `cl0udn0te` (`https://archive.org/details/brazilian-instrumental-music-bossa-nova-samba-lounge-jazz-lo-fi`, CC0 1.0).
- `assets/audio/music/radio_lounge_1976_cc0.mp3`: `lovely-morning-90-199840.mp3` by `cl0udn0te` (`https://archive.org/details/brazilian-instrumental-music-bossa-nova-samba-lounge-jazz-lo-fi`, CC0 1.0).


## Bloodshot Procedural Asset Pipeline (MIT)

Procedural 1976 assets in `assets/bloodshot_generated/` are authored in `game-studio/phase7b/bloodshot_assets/` using the [anomalyco/bloodshot](https://github.com/anomalyco/bloodshot) pipeline (MIT License) and deterministic Blender 5.3 OpenPBR baking.

## Coastal transit

Poly Haven • Brown Leather and Metal Plate 02 by Rob Tuytel, Rubber Tiles by Amal Kumar. All nine texture maps use CC0 1.0 Universal. See [sources](Licenses/Transit.md) and [full legal code](Licenses/Transit-CC0-1.0.txt). No changes to prior asset terms.
