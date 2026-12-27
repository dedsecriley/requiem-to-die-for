# LICENSES.md — Requiem to Die For Asset & Dependency Provenance

Every external, procedural, and generated asset in this repository is tracked in `ASSET_REGISTRY.json` and documented here.

## Code & Original Narrative
- **Original GDScript, Tools, Screenplays, and Design Documents**: Original work created for **Requiem to Die For**.

## Procedural 3D & Synthesized Audio Assets
- All procedurally generated meshes, rigs, animations, PBR materials, and synthesized acoustic music cues produced by `tools/blender/` and `tools/audio/` are original studio assets with full redistribution rights.

## Third-Party Open-Source / CC0 Audio Assets
| Asset ID | Source | Author | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `monsoon_rain_cc` | [Wikimedia Commons Open API](https://commons.wikimedia.org/wiki/File:Rain_and_thunder.ogg) | User:Caesar | Public domain | Converted & peak-limited to -1.5 dBFS |
| `door_latch_cc` | [Wikimedia Commons Open API](https://commons.wikimedia.org/wiki/File:E3-2000_door_open%26close.ogg) | Hitachi-Train (talk) | CC BY-SA 3.0 | Converted & peak-limited to -1.5 dBFS |

## Voice Synthesis Status
- **WebGL2 Browser Build**: Uses the open-standard **Web Speech API** (`window.speechSynthesis`) via Godot `JavaScriptBridge` for live spoken dialogue with per-character pitch/rate profiles.
- **Desktop Build**: Retains full synchronized subtitles and facial expression/lip-sync hooks without fabricating pre-recorded voice files.
