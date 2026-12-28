# Design

## Context

See proposal.md for motivation. The behaviour described in the specs was read from the current code at commit `fc61021`: autoloads (mission, save, cinematic, dialogue, health, accessibility, game state), `scripts/main/main.gd`, `scripts/missions/mission_01_world.gd`, the vehicle and player controllers, and `data/campaign/campaign_manifest.json`. Automated checks today are `tests/run_tests.gd` (63), `tests/run_physics_tests.gd` (80), `tests/run_campaign_tests.gd` (52) and `tools/validate_project.mjs`. The game-studio repo adds a scripted route probe (`phase1/probe.sh`) and role briefs (`phase1/roles.json`) under its own OpenSpec change `plan-local-game-studio`.

## Goals / Non-Goals

**Goals:**
- Every scenario in the specs has a recorded verification source: automated check, studio probe, manual playtest step, or **untested**.
- Every disagreement between code, specs, AGENTS.md and the bibles is recorded as a gap with a proposed follow-up change.

**Non-Goals:**
- Writing new tests or fixing gaps. Those are follow-up changes so this one stays reviewable and code-free.
- Specifying content that is still only planned (Missions 03–16, endings).

## Decisions

### One capability per mission, shared systems separate
Missions are content that each future change adds (Mission 03 becomes `mission-harbor-timetable`). Systems such as driving or saving are shared by every mission and change independently. Alternative considered: one `missions` capability. Rejected because every mission change would modify the same large spec and conflict.

### Specs describe observed behaviour; gaps live in the coverage matrix
Where the code falls short of AGENTS.md (for example, chapter select ignoring mission dependencies), the spec states what the game does today and the gap is recorded in `coverage.md`. Alternative considered: write the intended behaviour and mark it failing. Rejected because archived specs would then claim behaviour the game does not have.

### Verification sources, strongest first
1. Assertion in a repo test suite or the validator.
2. Game-studio route probe log.
3. A short manual playtest step with the expected observation.
4. Untested.

Headless tests do not prove rendering, feel or performance. Scenarios about visuals or handling feel must name a manual step even when a headless check exists.

### Agent ownership mirrors the studio roles
Task groups name the studio role that owns them (Gameplay, QA, World design, Acquisition, Producer) so the same briefs from `phase1/roles.json` can be used by Claude Code or Codex. Only the human owner approves gameplay. Agents never push, publish or deploy.

### Link between the two OpenSpec roots
The game repo owns behaviour specs. The game-studio repo owns pipeline and tooling changes. Studio tasks that change the game must cite the game capability they affect (for example, studio 7.6 vehicle tuning cites `vehicle-driving`). No shared store is introduced: the repos have different owners, and a store would mix tooling plans with game behaviour.

## Known gaps found while drafting

| # | Gap | Capability | Proposed follow-up |
|---|---|---|---|
| G1 | Chapter select starts any mission with runtime data, ignoring `requires`. Mission 02 can start before Mission 01 is completed. | campaign-progression | Decide whether chapter select is gated by completion |
| G2 | `m01_open_001.ogg` and `m01_open_002.ogg` are missing. On desktop, missing recordings are silent with subtitles only; speech synthesis exists only in the web build. | dialogue-and-voice, asset-provenance | Record the two lines with the established Wilhelm voice |
| G3 | The sedan model is right-hand drive (wheel and cockpit camera on the right). A 1974 sedan in Puerto Solís would normally be left-hand drive. | vehicle-driving, puerto-solis-world | Owner decision, then mirror model and cockpit cameras |
| G4 | Before `fc61021` the sedan drove backward; only direction, braking, mass and damage are tested. Steering side, exit placement, cameras, surface grip while driving and the speed cap are untested. | vehicle-driving | Add driving behaviour tests |
| G5 | The viewpoint trigger is covered only by the studio probe; repo tests start the epilogue directly. | mission-prelude-before-storm | Port the probe check into the campaign suite |
| G6 | Settings persistence and subtitles-off behaviour have no automated check. | accessibility-settings | Add round-trip test |
| G7 | Unregistered asset files are only a validator warning, not a failure. | asset-provenance | Make it an error |
| G8 | The whole world loads at once and there is no rendered performance baseline (studio task 1.5). | puerto-solis-world | Baseline first, then district streaming |

## Risks / Trade-offs

- [Specs encode accidental behaviour as intended] → Each spec is reviewed by the owner before archive; anything doubtful moves to the gap table instead.
- [Numbers in specs (speeds, radii) block tuning] → Values are part of the current contract; a tuning change modifies the requirement through its own change.
- [Manual steps are skipped] → Coverage matrix records who ran each manual step, on which commit, with a capture link.

## Migration Plan

Archive after review. Archiving creates `openspec/specs/<capability>/spec.md` for the 13 capabilities. Rolling back means deleting those folders; no game files change.
