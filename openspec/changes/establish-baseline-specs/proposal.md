# Proposal

## Why

The game has two playable missions and 195 passing checks, but no written contract for how it behaves. Agents working from the game repo and the game-studio pipeline have to infer rules from code. The sedan drove backwards for several releases because nothing stated what "forward" meant and no test drove it. Mission 03 and the studio's district work both need a stable baseline to change against.

## What Changes

- Record the current, observed behaviour of the game as baseline specs. No game code or data changes.
- Map every requirement scenario to an existing automated check, a manual playtest step, or mark it **untested**.
- Record known gaps (behaviour that is missing, partial or contrary to AGENTS.md) so they become follow-up changes rather than silent assumptions.

## Capabilities

### New Capabilities

- `campaign-progression`: mission phases, manifest-driven runtime, one-time rewards, completion and next-mission handoff, chapter select.
- `mission-prelude-before-storm`: Mission 01 opening memory, prologue, neighbourhood gameplay, viewpoint arrival, epilogue.
- `mission-rust-and-daylight`: Mission 02 workshop inspection, parts collection, repair and business founding.
- `vehicle-driving`: entering, driving, braking, steering, cameras, damage and exiting Mateo's sedan.
- `player-locomotion`: on-foot movement speeds, stamina use, crouch, camera and nearest-object interaction.
- `player-health`: damage, delayed regeneration, injury caps, rest recovery and nightmare safety.
- `save-and-checkpoints`: save slot format, validation, continue routing and replay isolation.
- `cinematics`: in-engine sequence playback, skip with deterministic end state, replay and reduced motion.
- `dialogue-and-voice`: dialogue lines, subtitles, voice playback and fallback, ambient NPC exchanges.
- `accessibility-settings`: subtitle, audio, nightmare-intensity and motion settings and their persistence.
- `npc-conduct`: combat authorization and ambient NPC interaction rules.
- `asset-provenance`: registry and license coverage for every shipped asset.
- `puerto-solis-world`: locations, scenery and route constraints of the 1976 town.

### Modified Capabilities

None. `openspec/specs/` is empty.

## Impact

- Adds `openspec/specs/**` on archive, plus a coverage matrix in this change.
- No changes to `scripts/`, `scenes/`, `data/` or `assets/`.
- Gives Mission 03 and the game-studio OpenSpec change (`plan-local-game-studio`) named capabilities to reference.
- Out of scope: fixing the gaps found, adding new tests, restructuring the root Markdown docs. Each becomes its own change.
