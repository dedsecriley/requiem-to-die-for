# Spec Delta

## Purpose

Defines how campaign progress is saved, validated and restored so the player can continue exactly where they left off, and how replays stay isolated from saved progress.

## ADDED Requirements

### Requirement: Saves are written atomically
A save SHALL record game state, mission state, health and world state with a schema version and timestamp, and SHALL replace the previous save only after the new file is completely written.

#### Scenario: Interrupted write
- **WHEN** writing a save fails partway
- **THEN** the previous save file is still intact and readable

### Requirement: Invalid saves are rejected without side effects
Loading a save that is missing, unparseable or missing required sections SHALL return nothing and SHALL leave the current game state unchanged.

#### Scenario: Corrupted save file
- **WHEN** the player continues with a save file containing invalid JSON
- **THEN** the home screen is shown and no game state changes

### Requirement: Continue resumes at the saved phase
Continue SHALL resume the saved mission at its saved phase: replaying the opening or prologue cinematic for a prologue save, the epilogue for an epilogue save, the completion screen for a completed mission, and the exact gameplay checkpoint for a gameplay save.

#### Scenario: Gameplay checkpoint
- **WHEN** the player continues a save taken during gameplay
- **THEN** Wilhelm, Mateo and the sedan are at their saved positions and facing, the camera view is restored, and fuel, damage, time of day and weather match the save

#### Scenario: Older checkpoint format
- **WHEN** the player continues a save from before workshop autosaves were added
- **THEN** the mission resumes at a valid checkpoint instead of failing

### Requirement: Continue is available only with a save
The home screen Continue option SHALL be disabled when no save exists.

#### Scenario: Fresh install
- **WHEN** the game starts with no save file
- **THEN** Continue is disabled

### Requirement: Replays never change saved progress
Replaying a completed mission's prologue or epilogue SHALL NOT modify the save file, campaign progress, relationships or health, and SHALL return to the completion screen when finished or skipped.

#### Scenario: Replaying the epilogue
- **WHEN** the player replays Mission 02's epilogue to the end
- **THEN** the save file content is unchanged and the completion screen is shown again
