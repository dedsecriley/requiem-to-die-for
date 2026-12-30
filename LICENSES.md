# LICENSES.md — Requiem to Die For Asset & Dependency Provenance

Every external, procedural, and generated asset in this repository is tracked in `ASSET_REGISTRY.json` and documented here.

## Code & Original Narrative
- **Original GDScript, Tools, Screenplays (Missions 01 & 02), and Design Documents**: Original work created for **Requiem to Die For**.

## Procedural 3D & Synthesized Music Assets
- All procedurally generated 3D characters, vehicles, workshop equipment, and acoustic music cues produced by `tools/blender/` and `tools/audio/` are original studio assets.

## Offline Neural Voice Acting
- **44 OGG Voice Lines** synthesized locally using open-source **Rhasspy Piper** (`en_US-ryan-medium`, `en_US-amy-medium`, `en_US-joe-medium`), peak-limited to `-1.5 dBFS` via `ffmpeg`, with browser **Web Speech API** fallback.

## Puerto Solís environment kits

- **Downtown City MegaKit Standard** by Quaternius. The supplied License_Standard.txt dedicates the models to [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Six models use replacement materials. Two road markings share the original decal atlas in assets/kits/downtown.
- **Auto Garage & Gas Station Kit Sampler**. The supplied LICENSE.txt specifies [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Four recolored models in assets/kits/garage retain the original animations. The game adds a period meter.

## Third-Party Open-Source / CC0 Assets
| Asset ID | Source | Author | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `monsoon_rain_cc` | [Wikimedia Commons Open API](https://commons.wikimedia.org/wiki/File:Rain_and_thunder.ogg) | User:Caesar | Public domain | Audio field recording, peak-limited to -1.5 dBFS |
| `door_latch_cc` | [Wikimedia Commons Open API](https://commons.wikimedia.org/wiki/File:E3-2000_door_open%26close.ogg) | Hitachi-Train (talk) | CC BY-SA 3.0 | Audio field recording, peak-limited to -1.5 dBFS |
| `pbr_stucco_wall` | [Poly Haven: Anti Slip Concrete](https://polyhaven.com/a/anti_slip_concrete) | Charlotte Baglioni | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_painted_concrete` | [Poly Haven: Concrete Wall 004](https://polyhaven.com/a/concrete_wall_004) | Charlotte Baglioni and Dario Barresi | CC0 1.0 Public Domain | 2K albedo and 1K normal and roughness from 4K sources |
| `pbr_coastal_asphalt` | [Poly Haven: Aerial Asphalt 01](https://polyhaven.com/a/aerial_asphalt_01) | Rob Tuytel | CC0 1.0 Public Domain | 2K albedo and 1K normal and roughness from 4K sources |
| `pbr_coastal_sand` | [Poly Haven: Aerial Beach 01](https://polyhaven.com/a/aerial_beach_01) | Rob Tuytel | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_wood_planks` | [Poly Haven: Black Painted Planks](https://polyhaven.com/a/black_painted_planks) | Dimitrios Savva | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_workshop_concrete` | [Poly Haven: Anti Slip Concrete](https://polyhaven.com/a/anti_slip_concrete) | Charlotte Baglioni | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |

## Chapter I dialogue and props

The four airport audio files in `assets/audio/voice/chapter_01/` are temporary Piper 1.9.2 syntheses of the supplied Chapter I script. The [Joe medium model card](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/joe/medium/MODEL_CARD) identifies CC0 source data for the taxi driver (01, 03). The [Bryce medium model card](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/bryce/medium/MODEL_CARD) identifies public domain data for Wilhelm (02, 04). No model weights are bundled. The Godot canvas bag and terminal geometry are original project code.

The remaining 66 lines use the same Piper version. Wilhelm uses Bryce, Mateo uses [John medium](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/john/medium/MODEL_CARD) with public domain source data and Dr. Ruiz uses [Kathleen medium](https://huggingface.co/rhasspy/piper-voices/blob/main/en/en_US/kathleen/medium/MODEL_CARD) with CC0 source data. The visitor and customer use Joe with different delivery rates. These are temporary performances of the supplied script.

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

## The War Within — 1976 Morality Reward Props
- `assets/props/prop_fruit_basket_1976.glb`, `assets/props/prop_produce_crate_1976.glb`, `assets/props/prop_hibiscus_tea_1976.glb`, `assets/props/prop_homemade_meal_1976.glb`, and `assets/props/prop_thank_you_letter_1976.glb` are original studio procedural 3D assets generated in Blender 5.3 via `tools/blender/build_morality_reward_props.py` for Requiem to Die For.

## Title and menu identity

- `assets/ui/identity/requiem_wordmark.svg`: original hand-constructed vector lettering for Requiem to Die For; no imported game logos or third-party letter outlines.
- `assets/ui/identity/long_way_home.webp`: original OpenAI ImageGen-generated artwork from the approved project concept, edited to remove all UI and lettering and converted to WebP. Project use subject to applicable OpenAI terms. Not a screenshot of the engine.
- Barlow Condensed Regular and Bold by The Barlow Project Authors (https://github.com/jpt/barlow), included under SIL Open Font License 1.1. See `assets/ui/fonts/Barlow-OFL.txt`.

## Valley opening effects

The studio generated `assets/audio/sfx/valley_impact.wav` and `assets/audio/sfx/valley_burst.wav` with OpenAI Sound for this project. Project terms apply. No separate redistribution license is granted.

## Valley rain pond

The studio made `cinematics/opening/environment/valley_pond.glb` in Blender from original geometry and materials. The editable source and build script are in the game-studio repository at `projects/requiem/work/valley_pond.blend` and `projects/requiem/work/valley_pond.py`. Project terms apply.

## Field boot sounds

The eight `assets/audio/sfx/field_walk_0.wav` through `field_walk_3.wav` and `field_run_0.wav` through `field_run_3.wav` effects are original project foley synthesized by `tools/audio/field_boots.py`. Project rights reserved. No third-party samples.

## Village and homesteads

Quaternius, CC0 1.0 Universal, https://creativecommons.org/publicdomain/zero/1.0/
User-supplied Farm Buildings, Furniture, Ultimate House Interior, Ultimate Food, Ultimate Animated Animals, Ultimate Modular Men and Women, and Sushi Restaurant Kit (https://quaternius.com/packs/sushirestaurantkit.html). See ASSET_REGISTRY.json for source paths. Selected OBJ/MTL pairs converted to GLB in Blender 4.3 and embedded glTF buffers repacked as GLB. Godot extracts the embedded sushi atlas PNGs during import.
