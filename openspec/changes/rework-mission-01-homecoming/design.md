# Design

## Context

See proposal.md for motivation. Mission 01 today runs `opening_memory.json` (8 beats, wartime memory with the APC and collapsing wall) → `prologue.json` (24 beats: ferry terminal, taxi, house, nightmare, waking, morning, therapy, Mateo reunion) → neighbourhood gameplay → drive to the overlook → `epilogue.json` (13 beats). `main.gd` only supports one optional "opening" sequence before a single "prologue". Mateo's sedan is right-hand drive. Tests name `m01_opening_memory`, `m01_prologue`, and lines `m01_open_001/002`, `m01_pro_001`, `m01_epi_013`. Voices are generated locally (Piper/Chatterbox via `tools/generate_voices.py`); Piper is not installed on this machine yet.

## Goals / Non-Goals

**Goals:**
- Ship the owner's three-scene outline as the new Mission 01 with the same quality bar: in-engine cinematics, skip, subtitles, replay, exact checkpoint restore, zero compulsory combat.
- Reuse existing scenes, characters and beats wherever the outline allows.
- Give the game-studio pipeline its first concrete asset list.

**Non-Goals:**
- Reworking Mission 02 around custom cars (later change).
- A full countryside district. Only the shop, beach, road and house needed for this mission.

## Decisions

### Prologue as an ordered scene list in the manifest
Mission 01 runtime lists `"prologue": ["arrival", "nightmare", "therapy", "reunion"]`, each a file under `data/cinematics/mission_01/`. `main.gd` plays them in order, saves a checkpoint naming each scene as it starts, and enters gameplay after the last. Missions without a list keep a single `prologue` file, so Mission 02 is untouched. Alternative: one long prologue file. Rejected because skip would discard the whole 15-minute prologue and Continue could not resume mid-prologue.

### Reuse before building
| New scene | Source |
|---|---|
| arrival | Prologue beats 1–2 (taxi, house), terminal re-dressed as a small 1976 airport, new taxi-route camera beats and photo close-ups |
| nightmare | `opening_memory.json` unchanged in content, plus prologue beats 3–4 (nightmare, waking) |
| therapy | Prologue beat 6, rewritten to the outline: reconnect with friends, rebuild a life, recognise combat fatigue |
| reunion | Prologue beat 7 rewritten, moved to Mateo's shop |
| epilogue | New, at Mateo's home; the old overlook epilogue is retired from Mission 01 |

Prologue beat 5 (quiet morning) is cut; it falls between waking and therapy and the outline does not ask for it. Existing dialogue ids that survive keep their ids so voice files and tests stay valid. New lines get new ids.

### City reveal is a real drive
The taxi ride is cinematic beats that move the taxi actor along waypoints through the existing streets with tracking cameras, not a matte painting or video, satisfying the in-engine rule. If actor commands cannot move along waypoints yet, add a `move_path` command to the cinematic director.

### Melancholy instrumental
Use, in order: an existing project track if one fits; a CC0 or CC-BY instrumental in a 1970s Caribbean guitar or bolero style; an original composition made with local tools. Instrumental only, so there are no lyric or performer rights to clear. Logged in `ASSET_REGISTRY.json` before use.

### Walk-and-talk on the beach
A small companion-line player in the Mission 01 world plays optional Mateo lines at beach trigger points through the dialogue manager, with subtitles, fading out beyond 15 m or on entering the sedan. It never changes the player mode.

### Left-hand drive by re-export, not mirroring
Mirror the sedan in Blender and re-export, then move cockpit and passenger cameras and the exit order. Alternative: negative X scale in Godot. Rejected because it mirrors licence plates and trim text and can flip face culling.

### Locations along the existing coastal highway
Mateo's shop, the beach below it and his house sit off the existing coastal highway so no new road network is needed. The beach-to-house drive should take about one to two minutes at normal speed. World design picks exact positions, keeping groves and scenery off the road as the baseline world spec requires.

### Old saves
Unfinished old Mission 01 saves restart at the arrival scene, keeping flags and relationships. Completed Mission 01 stays completed. Mission 02 saves are unaffected.

### Who does what
| Work | Role | Agent |
|---|---|---|
| Screenplay and dialogue drafts | Narrative / Producer | Claude Code, using BMad `gds-create-narrative`; owner approves |
| Canon doc updates | Producer | Claude Code; owner approves |
| Manifest, sequencing, world triggers, tests | Gameplay | Codex with the Godot MCP, or Claude Code |
| Airport dressing, shop, beach, house, photos, LHD sedan | Modeling / World design | game-studio pipeline with Blender MCP |
| Music and voice acquisition | Acquisition | Local tools only; no voice cloning of real people |
| Captures, playthrough, coverage | QA | Claude Code or Codex; owner approves gameplay |

## Risks / Trade-offs

- [Prologue becomes long before the player gets control] → Each scene is skippable and checkpointed; target total prologue under 10 minutes and measure it in QA.
- [Falling asleep reads as passing out from drink] → Scene shows travel exhaustion explicitly (long flight, untouched glass of water, duffel unopened); canon check in validation.
- [Nightmare content near trauma] → Keep existing accessibility scaling (reduced motion, nightmare intensity), fictional memory only.
- [New voice lines in an inconsistent voice] → Generate all new Wilhelm lines with the same local voice model and settings as existing ones; until then subtitles play and the gap is logged, never filled with fabricated audio.
- [Mission 02 continuity] → Mission 02 still opens at Warsaw Motor Works the next morning, which fits; any line referring to the overlook is listed for the Mission 02 change.

## Migration Plan

1. Archive `establish-baseline-specs` so the baseline specs exist.
2. Land data and sequencing behind the manifest switch; keep the old cinematic files until the new ones pass tests, then delete them in the same commit that updates tests.
3. Rollback: revert the manifest runtime and restore the old cinematic files; saves remain loadable because checkpoint names fall back to the first scene.

## Open Questions

- Mateo's shop type: assumed a countryside colmado (general store) where he restores an old car out back, which motivates the garage idea. Easy to change in the screenplay.
- Mission title stays "Prelude Before Storm" unless the owner renames it.
