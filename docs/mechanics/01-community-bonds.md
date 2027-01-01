# Mechanic 01 — The War Within: Humanity, Regression & Community Bonds

## Goal
Turn existing morality configuration and Doña Rosa's favor into a repeatable **design pattern**, not a repeatable farming loop. The first new full encounter is an optional delivery at Café Solís in the 1976 Puerto Solís neighborhood. No new mandatory story beats, firearms, enemy AI or forced confrontations.

## Player loop and acceptance criteria

1. In an on-foot gameplay section, approach Tomás at Café Solís (31, 0, 31 in local town coordinates). Interact with him to request a delivery; he explains where to collect it. The task has its own journal entry and never replaces the main campaign objective.
2. Approach the supply crate near the resident by the market lane (25, 0, 23). E opens a native, keyboard/mouse/controller-menu-compatible choice modal with simulation paused. Walk away/Esc leaves all state unchanged.
3. Explain that Tomás sent Wilhelm, or pressure the resident into releasing the crate. The peaceful route does not count as completed until the actual delivery. The coercive route records exactly one intimidation event (+10 Regression), reduces trust based on the existing configured action and creates a direct NPC memory. No physical violence is necessary.
4. The existing original wooden crate model attaches to Wilhelm with a two-arm procedural carry pose on the modular rig, reduced walk speed and no sprint/jump. G returns it to its original pickup (a convenience reset, not a simulated walk-back). Either resolved route may collect it again without repeating the decision. The carry object is hidden in cinematic/vehicle modes; a task can remain pending rather than blocking the campaign.
5. Deliver at Tomás's café (approximately 31.8, 0, 30). A peaceful delivery awards +10 Humanity, +5 community trust and a physical bottle/juice gift. The gift must be picked up and can be consumed once through J, the journal, to restore health/stamina (base 12/40, actual increase bounded by existing health caps). A coerced delivery forfeits the gift and awards no Humanity. Tomás learns about the incident from its direct participant and responds accordingly. NPCs without evidence do not learn about it.
6. Journal and pause journal show the current delivery state, Humanity, Regression and actual decisions. Notification text reports the points actually gained. The existing Doña Rosa favor continues to reward a physical fruit basket; it now uses local witness sampling and responds to restored save state.
7. During safe on-foot Chapter I task stages, the favor, collection and consumption save at a valid campaign checkpoint without advancing mission stage or overwriting a manual slot. Legacy saves and replay restoration rehydrate world props. Interrupted/unsafe scenes retain the existing checkpoint rules. No task can award twice from a single timeline.

## State machine

| State | Transition | Persistent effect |
|---|---|---|
| Unrequested | Talk to Tomás | requested |
| requested | Cancel / walk away | no change |
| requested | Explain | carrying_kind |
| requested | Pressure | carrying_coerced + one intimidation event |
| carrying_kind / carrying_coerced | G | ready_kind / ready_coerced; no reversal of prior choices |
| ready_kind / ready_coerced | E at pickup | matching carrying state |
| carrying_kind | E at café | completed_kind + one help event + pending refreshment |
| carrying_coerced | E at café | completed_coerced + sourced report; no reward |
| completed_kind | E at gift | physical reward claimed once |
| Claimed gift | Consume via journal | health/stamina and ledger count, once |

## Technical design
- `community_delivery.gd`: finite quest controller, two real world endpoints, carry prop and pose, interaction range, modal resolution, stable event identifiers, stage-specific presentation.
- `community_choice.gd`: modal decision owns and restores pause/mouse state, defaults focus to cancellation and uses shared title/pause theme.
- `mission_01_world.gd`: integrates live positions, civilian witnesses from radius (10 m), visibility and physics raycast occlusion. Direct participant is recorded independently; reports require an actual direct/witness memory. No indiscriminate instant citywide rumor propagation for these encounters.
- `GameState.story_flags`: serialized delivery state; existing processed morality events, NPC memories, relationships, pending/claimed reward and ledger remain the canonical records. Restore signals resynchronize physical pickups and carry state after loading or cinematic preview.
- `MoralityManager.get_authorized_combat_stats()`: future combat-facing adapter; Regression never authorizes combat by itself, base damage unchanged; speeds/ability availability activate only when the game has authorized combat. Existing projected values remain available for the journal. The actual weapon system will be implemented separately.
- Existing original assets reused: wooden crate, hibiscus tea/juice and fruit-basket props; no new art provenance required.

## Boundaries and follow-up
The carry pose and placement are procedural and must receive graphical review; G is keyboard-only and returns the crate immediately rather than simulating a walk-back. This is one new complete favor with a meaningful branch; future distinct favors, threatened NPC animations, advanced relationship schedules and gang-war assistance remain separate feature increments. It deliberately does not enable assault, killing civilians, firearm handling or war progression before the combat authorization layer exists. No real-world violence is modeled.

## QA
Run in a disposable profile:

```sh
XDG_DATA_HOME=$(mktemp -d) godot --headless --path . --fixed-fps 60 --script tests/run_community_bonds.gd
```

The test drives real Chapter I E/G input, buttons, checkpoints and both paths, checks carry pose/sprint restriction, physical gift, consumption, no farming, witness distance/occlusion, report validation and authorization-gated stat lookup. Manual checks: in Godot F5, New Game then proceed to the on-foot town section, visit Café Solís and the market lane, inspect carry hands/crate against model and camera, check controller navigation, side-task journal and reward handover. Do not claim visual performance from headless tests.
