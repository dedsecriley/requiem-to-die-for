# Spec Delta

## Purpose

Defines how non-player characters behave toward Wilhelm, guaranteeing that no NPC starts an offensive encounter before the player authorizes combat.

## ADDED Requirements

### Requirement: NPCs cannot start combat without player authorization
No NPC SHALL initiate offensive combat against Wilhelm unless the player has authorized combat. Combat SHALL be unauthorized by default and in every mission that declares no compulsory combat.

#### Scenario: NPC attempts combat by default
- **WHEN** any NPC attempts to start an offensive encounter in a new game
- **THEN** the attempt is refused

### Requirement: Ambient NPCs respond courteously
Interacting with an ambient NPC SHALL turn the NPC toward Wilhelm, play a conversation animation and show an exchange in which Wilhelm replies courteously.

#### Scenario: Greeting a neighbour
- **WHEN** the player greets a neighbour
- **THEN** the neighbour faces Wilhelm and an exchange with Wilhelm's polite reply is shown

### Requirement: Mateo follows during Mission 01 gameplay
During Mission 01 gameplay Mateo SHALL follow Wilhelm on foot, ride along unseen while Wilhelm drives, and reappear beside the sedan when Wilhelm exits.

#### Scenario: Leaving the sedan
- **WHEN** Wilhelm exits the sedan during Mission 01
- **THEN** Mateo appears next to the car
