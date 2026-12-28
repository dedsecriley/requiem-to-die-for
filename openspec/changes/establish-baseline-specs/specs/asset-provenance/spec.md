# Spec Delta

## Purpose

Ensures every shipped asset has a recorded source and license so the game contains no proprietary or unlicensed material.

## ADDED Requirements

### Requirement: Every shipped asset is registered
Every file under the assets folder SHALL have an entry in the asset registry with its path, source and license, and every registry entry SHALL point to a file that exists.

#### Scenario: New model added without registration
- **WHEN** a model file is added under assets without a registry entry
- **THEN** the project validator reports it as unregistered

### Requirement: Licenses are documented
Every license named in the registry SHALL be described in the licenses document, and credits SHALL be viewable from the home screen.

#### Scenario: Opening credits
- **WHEN** the player opens Credits & Licenses on the home screen
- **THEN** the credited sources and licenses are listed

### Requirement: Referenced assets exist
Every asset path referenced by scenes, scripts and data SHALL exist in the project, or the reference SHALL be listed as a known gap.

#### Scenario: Missing voice file
- **WHEN** a dialogue file references a recording that does not exist
- **THEN** the gap is recorded in the asset review until a recording is added
