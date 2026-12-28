# Spec Delta

## Purpose

Defines the playable 1976 Puerto Solís locations and the constraints that keep the town period-accurate and its roads drivable.

## ADDED Requirements

### Requirement: Mission locations exist in one connected world
The world SHALL contain the coastal terminal, Wilhelm's house, the memory space, Dr. Ruiz's clinic, the neighbourhood with market and café, the coastal highway, Warsaw Motor Works and the scenic viewpoint, reachable from each other without loading screens.

#### Scenario: Driving from the neighbourhood to the workshop
- **WHEN** the player drives the sedan north along the coastal highway from the market
- **THEN** Warsaw Motor Works and then the scenic viewpoint are reached without a load

### Requirement: Scenery never blocks driving
Decorative scenery on the coastal route SHALL have no collision, and tree groves SHALL stay clear of the driving lanes and the workshop forecourt.

#### Scenario: Roadside foliage
- **WHEN** scenery is generated along the coastal route
- **THEN** no grove sits in the driving lanes or workshop apron and none adds a collision body

### Requirement: Highway markings end before the overlook
The centre-line markings SHALL run along the coastal highway and stop before the scenic overlook.

#### Scenario: Approaching the overlook
- **WHEN** the player drives toward the viewpoint
- **THEN** the centre line ends before the overlook area

### Requirement: World stays within 1976
Visible buildings, vehicles, signs, props and technology SHALL be plausible for 1976, with no modern screens, logos or post-1976 vehicles.

#### Scenario: Art review
- **WHEN** reviewers compare captures against the visual style guide
- **THEN** no post-1976 object is visible
