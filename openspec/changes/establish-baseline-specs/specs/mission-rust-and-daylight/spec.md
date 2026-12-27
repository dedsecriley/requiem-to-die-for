# Spec Delta

## Purpose

Defines Mission 02, Rust and Daylight: opening Warsaw Motor Works, diagnosing the stalled delivery truck, collecting parts in town and completing the first repair.

## ADDED Requirements

### Requirement: Mission 02 requires Mission 01 in campaign order
Mission 02 SHALL be listed as depending on Mission 01 and SHALL follow it as the next mission.

#### Scenario: Next mission after Mission 01
- **WHEN** the next mission after Mission 01 is requested
- **THEN** Mission 02 is returned

### Requirement: Workshop repair proceeds in three steps
Mission 02 gameplay SHALL advance through inspecting the truck, collecting the parts crate at the market, and installing the parts on the truck. Only the station for the current step SHALL be interactable, and each step SHALL update the objective.

#### Scenario: Inspecting the truck
- **WHEN** the player interacts with the truck bay at the inspection step
- **THEN** the diagnosis is shown, the objective sends the player to the market crate, and the truck bay stops being interactable

#### Scenario: Collecting the parts
- **WHEN** the player interacts with the parts crate at the collection step
- **THEN** the objective sends the player back to the workshop and the truck bay becomes interactable again

#### Scenario: Out-of-order interaction
- **WHEN** the player is at the inspection step
- **THEN** the parts crate is not interactable

### Requirement: Each repair step saves a checkpoint
Completing the inspection and collection steps SHALL each save a checkpoint that restores the step, the tool chest state, and the positions of Wilhelm, Mateo and the sedan.

#### Scenario: Reloading after collecting parts
- **WHEN** the player saves at the install step and later continues
- **THEN** the install step is active, the tool chest is open, and Wilhelm, Mateo and the sedan are where they were saved

### Requirement: Installing parts completes the repair
Installing the parts on the truck SHALL start the Mission 02 epilogue. Completing Mission 02 SHALL mark Warsaw Motor Works as founded, count one completed contract, and raise Mateo's relationship by 8 and the community's by 6, once.

#### Scenario: Finishing the repair
- **WHEN** the player installs the parts and the epilogue finishes
- **THEN** the business is founded with one completed contract and the next mission is Mission 03
