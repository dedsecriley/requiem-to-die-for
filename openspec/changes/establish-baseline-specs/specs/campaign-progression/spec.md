# Spec Delta

## Purpose

Defines how the 16-mission campaign is described, how each playable mission moves through its fixed cinematic-gameplay-cinematic phases, and how completion grants rewards and hands off to the next mission.

## ADDED Requirements

### Requirement: Campaign manifest defines every mission
The campaign SHALL be described by a single manifest listing all 16 missions in order, each with an id, number, title, act, dependencies and a compulsory-combat flag. A mission SHALL be playable only when its manifest entry includes runtime data.

#### Scenario: Manifest lists sixteen missions
- **WHEN** the game loads the campaign manifest
- **THEN** it reports 16 missions in campaign order

#### Scenario: Mission without runtime data cannot start
- **WHEN** a start is requested for a mission whose entry has no runtime data, such as Mission 03
- **THEN** the active mission and phase stay unchanged

### Requirement: Missions follow prologue, gameplay, epilogue, complete
Every playable mission SHALL start in the prologue phase and advance only in the order prologue, gameplay, epilogue, complete. Each phase SHALL set the visible objective and current checkpoint from the mission's runtime data.

#### Scenario: Prologue finishing starts gameplay
- **WHEN** a mission's prologue cinematic finishes or is skipped
- **THEN** the phase becomes gameplay, the objective becomes the mission's gameplay objective, and a checkpoint is saved

#### Scenario: Epilogue finishing completes the mission
- **WHEN** a mission's epilogue cinematic finishes or is skipped
- **THEN** the phase becomes complete and a checkpoint is saved

### Requirement: Completion rewards apply once
Completing a mission SHALL record it as completed, set its completion flag, its listed story flags, relationship adjustments and business effects exactly once, no matter how many times the completion state is reached or replayed.

#### Scenario: Replaying a completed mission grants nothing extra
- **WHEN** a completed mission's prologue or epilogue is replayed
- **THEN** relationships, flags and business state are identical before and after

### Requirement: Completion offers the next mission
When a mission completes, the game SHALL show a completion screen naming the next mission in manifest order, with options to continue, replay the prologue, replay the epilogue or return home.

#### Scenario: Mission 01 completion points to Mission 02
- **WHEN** Mission 01 reaches complete
- **THEN** the completion screen names Mission 02 "Rust and Daylight" as next

### Requirement: Chapter select lists playable missions
The home screen chapter select SHALL list every mission that has runtime data and SHALL start the chosen mission from its prologue behind a loading screen.

#### Scenario: Selecting Mission 02 from chapter select
- **WHEN** the player selects Mission 02 in chapter select
- **THEN** a loading screen appears and Mission 02's prologue begins
