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
| `pbr_coastal_asphalt` | [Poly Haven: Aerial Asphalt 01](https://polyhaven.com/a/aerial_asphalt_01) | Rob Tuytel | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_coastal_sand` | [Poly Haven: Aerial Beach 01](https://polyhaven.com/a/aerial_beach_01) | Rob Tuytel | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_wood_planks` | [Poly Haven: Black Painted Planks](https://polyhaven.com/a/black_painted_planks) | Dimitrios Savva | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
| `pbr_workshop_concrete` | [Poly Haven: Anti Slip Concrete](https://polyhaven.com/a/anti_slip_concrete) | Charlotte Baglioni | CC0 1.0 Public Domain | 1K PBR albedo, normal, roughness maps |
