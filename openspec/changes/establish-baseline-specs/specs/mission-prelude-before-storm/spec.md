# Spec Delta

## Purpose

Defines Mission 01, Prelude Before Storm: Wilhelm's homecoming, his wartime memory and therapy, the walk with Mateo, and the drive to the scenic viewpoint, with no compulsory combat.

## ADDED Requirements

### Requirement: Opening memory precedes the prologue
Starting Mission 01 SHALL play the opening wartime-memory cinematic first and then the main prologue cinematic. Skipping the opening SHALL continue to the prologue.

#### Scenario: New game plays opening then prologue
- **WHEN** the player starts Mission 01 from the home screen
- **THEN** the opening memory cinematic plays, and when it finishes or is skipped the prologue cinematic starts

### Requirement: Neighbourhood gameplay starts beside Mateo
When gameplay begins, Wilhelm SHALL stand in the neighbourhood facing Mateo's parked sedan, Mateo SHALL follow him, and the objective SHALL direct the player to walk with Mateo to the sedan by the corner market.

#### Scenario: Gameplay start positions
- **WHEN** the Mission 01 prologue finishes
- **THEN** Wilhelm is on foot near the market corner, Mateo is following, the sedan is parked and stationary, and the objective reads "Walk with Mateo to his sedan by the corner market"

### Requirement: Reaching the scenic viewpoint triggers the epilogue
During Mission 01 gameplay, arriving within 14 m of the scenic viewpoint SHALL start the epilogue exactly once, whether Wilhelm arrives driving or on foot. If he is driving, he SHALL be taken out of the sedan first.

#### Scenario: Driving into the viewpoint
- **WHEN** the player drives the sedan to within 14 m of the viewpoint
- **THEN** Wilhelm exits the sedan, Mateo stops following and the epilogue starts once

#### Scenario: Stopping short of the viewpoint
- **WHEN** the sedan stops 15 m or more from the viewpoint
- **THEN** the epilogue does not start

### Requirement: Mission 01 completion outcomes
Completing Mission 01 SHALL set the flag that Wilhelm agreed to visit the workshop and SHALL raise Mateo's relationship by 10.

#### Scenario: First completion
- **WHEN** the Mission 01 epilogue finishes for the first time
- **THEN** the agreed-to-visit-workshop flag is set and Mateo's relationship rises by 10

### Requirement: Mission 01 contains no compulsory combat
No part of Mission 01 SHALL require the player to fight, and no NPC SHALL start a fight with Wilhelm.

#### Scenario: Completing the mission peacefully
- **WHEN** the player completes Mission 01 without any combat input
- **THEN** the mission reaches complete
