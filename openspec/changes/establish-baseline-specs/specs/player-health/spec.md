# Spec Delta

## Purpose

Defines Wilhelm's physical health and recovery, keeping injuries recoverable without alcohol or stimulants and never turning psychological distress into physical harm.

## ADDED Requirements

### Requirement: Physical damage with impact cooldown
Physical damage SHALL reduce health but never below 1, and a second impact within 0.65 s of the last one SHALL be ignored.

#### Scenario: Two hits in quick succession
- **WHEN** two impacts arrive 0.3 s apart
- **THEN** only the first reduces health

### Requirement: Nightmares never cause physical damage
Damage caused by nightmares or psychological distress SHALL never reduce health.

#### Scenario: Nightmare damage request
- **WHEN** damage with a nightmare cause is applied
- **THEN** health is unchanged

### Requirement: Delayed, gradual regeneration
Health SHALL start regenerating only 15 s after the last damage, at a gradual rate. After a major injury (health below 60), passive regeneration SHALL stop at 60.

#### Scenario: Major injury
- **WHEN** health drops to 40 and 60 s pass without damage
- **THEN** health rises gradually and stops at 60

### Requirement: Canonical rest restores full health
Resting at home, sleeping, the clinic or first aid SHALL restore full health and stamina and clear major injury.

#### Scenario: Resting at home
- **WHEN** Wilhelm rests at home with 45 health
- **THEN** health and stamina are full

### Requirement: Simulation is frame-rate independent
Health and stamina results SHALL match within 0.25 when the same time passes at 30, 60 or 120 frames per second.

#### Scenario: Different frame rates
- **WHEN** the same damage and recovery are simulated at 30, 60 and 120 FPS
- **THEN** final health differs by less than 0.25
