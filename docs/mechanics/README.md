# Gameplay mechanics — implementation index

**Branch: `gameplay-mechanics`**. This is the single cumulative development branch for gameplay mechanics, built from the title/UI/atlas baseline. Each increment gets a numbered design document, linked implementation, and a dedicated regression test. New mechanics are committed to this branch, not separate feature branches. Main remains independent until a deliberate merge.

## Mechanics roadmap

| No. | Mechanic | Status | Design / QA |
|---|---|---|---|
| 01 | The War Within — Humanity, Regression & Community Bonds | Implemented; 40/40 headless integration checks passed, native visual review pending | [Design and QA](01-community-bonds.md) · [test](../../tests/run_community_bonds.gd) |
| 02 | Hand-to-hand combat: movement, defense, stamina and hit reactions | Timing drill only | [Design and QA](02-hand-to-hand-combat.md) |
| 03 | NPC emotions, memories, schedules and relationships | Planned | — |
| 04 | Authorized weapon gameplay, damage, injuries and recovery | Planned | — |
| 05 | Vehicles, driving, pursuits and vehicle damage | Planned expansion of the existing foundation | — |
| 06 | Flight and airborne traversal | Planned | — |
| 07 | Factions, territory, gang-war escalation and community assistance | Planned | — |
| 08 | Open-world activities, economy, exploration and consequences | Planned expansion | — |

The order after 02 is provisional. Each feature must preserve the protagonist's established character, the 1976 setting, the combat authorization rule, the campaign, existing saves and the atlas.

## Folder and runtime organization

- `docs/mechanics/NN-mechanic-name.md` — the plan, state machine, acceptance criteria, integration notes, limitations and QA.
- `scripts/` — runtime scripts stay organized by subsystem, so Godot scene/resource references are preserved.
- `data/` — mechanic configuration where appropriate.
- `tests/` — integration and regression scripts; each mechanic's test is linked above.
- `PROGRESS.md` — completed development checkpoints and actual test results.
- `TEST_PLAN.md` — project-level regression instructions.

Before each new increment: inspect the project, write the next numbered plan, implement a playable slice, validate that mechanic and regressions, state any graphical/performance limitations, and commit to the shared branch.

### Local overnight extension
The overnight branch includes partial 02 (timing drill and crate contact), 03 (local activity, conversations, visual and audible danger), 04 (optional island projectile practice, injuries and effects) and 05 (NPC bicycle prototype). See [review route](../../OVERNIGHT_LOG.md) and [regressions](../../TEST_PLAN.md). These slices do not complete the broader roadmap.
