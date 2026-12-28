# Puerto Solís asset checklist

![Godot captures of the tool chest, fuel pump, service lot, avenue, market and skyline](solis-kits.jpg)

![Crosswalk, coastal road, workshop approach and vegetation](coastal-route.jpg)

## Missing references

The dialogue files reference 46 recordings. There are 44 OGG files. The two
unresolved paths are in `data/dialogue/mission_01/opening_memory.json`. Both
are Wilhelm in the bedroom awakening. The web speech fallback is separate
from recorded dialogue.

| File expected by the current game | Line | Delivery |
| --- | --- | --- |
| `assets/audio/voices/m01_open_001.ogg` | Just the room. | Quiet, catching his breath |
| `assets/audio/voices/m01_open_002.ogg` | I'm home. | Soft relief |

Use the established Wilhelm voice, mono Vorbis, 24 kHz, with no background
music. The opening JSON uses the plural `voices/` directory. Most older
recordings use `voice/mission_01/`. Match the JSON or change the paths and
voice manifest together. Register the source and license when adding files.

## What to add next

These suggestions address visible gaps. None is required to launch the game.

| Priority | Suggested pack | Where it helps |
| --- | --- | --- |
| 1 | Caribbean broadleaf trees, irregular limestone rocks and detailed sea grape foliage | Improve close views of the current low-detail roadside planting. The distant hills are scenery. |
| 2 | Puerto Rican or Caribbean 1950s–1970s stucco houses, shutters, iron balconies, awnings, utility poles and wires | Fill the spaces between the clinic, market and taller brick buildings. |
| 3 | Period service canopy, painted price board, hose reel, steel air compressor, belts, hand tools and engine hoist | Dress the empty bay and back wall. The lift, bench, chest, jack and fuel dispenser already exist. |
| 4 | Pre-1977 pickup, station wagon, compact car and delivery van with separate wheels | Add parked street variety alongside the existing sedan, taxi and truck. |
| 5 | Timber pier, small fishing boat, mooring hardware, rope coils, nets and fish crates | Prepare the harbor for Mission 03. |
| 6 | Workshop room tone, ratchet, jack and tire sounds, gulls and market ambience | Add local sound cues. Supply separate clean recordings with usage terms. |

Prefer self-contained GLB, metre scale, ground-level pivots, separate moving
parts and embedded materials. Include a license and author/source record with
each pack. Avoid digital displays, recent branding and modern vehicles.

## What was applied

- All four CC0 garage models retain seven animation clips. The lid opens after
  truck inspection and restores with the checkpoint. The jack, nozzles and
  dumpster are scenery. The pump has a static register and does not sell fuel.
- The Quaternius Standard pack has 153 Godot glTF entries. All external files
  referenced by those entries were present. Two buildings, four street props and two road markings
  are in use. The buildings use tinted opaque windows, simple exterior
  collisions and no playable interiors. The other 145 entries are available
  locally, including street sections, road paint, doors, roofs and trim.
- The coastal route reuses the existing foliage cluster with a shared mesh and
  deterministic placements. Grass, shrubs and hills are generated in Godot.
  The highway paint stops before the overlook. The crossing sits on the market
  side of the intersection. These visual additions have no gameplay collision.
- The market now uses the existing mango crates. The older alternative palm
  and streetlight were left unused to keep the existing silhouettes consistent.

## Rebuilding

This checkout keeps the original source directories intact under the ignored
`art/inbox/`. Only the selected derivatives in `assets/kits/` ship. The
unrelated workspace export is excluded. Do not commit the inbox.

With the two original packs in the inbox, run from the project root

```sh
python3 tools/prepare_solis_kits.py
node tools/sync_asset_registry.mjs
node tools/validate_project.mjs
```

Import in Godot 4.8 and run the three headless suites. The existing committed
GLBs work without the original packs.
