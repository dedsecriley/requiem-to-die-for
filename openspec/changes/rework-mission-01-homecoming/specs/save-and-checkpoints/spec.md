# Spec Delta

## MODIFIED Requirements

### Requirement: Continue resumes at the saved phase
Continue SHALL resume the saved mission at its saved phase: replaying the saved prologue scene for a prologue save, the epilogue for an epilogue save, the completion screen for a completed mission, and the exact gameplay checkpoint for a gameplay save.

#### Scenario: Gameplay checkpoint
- **WHEN** the player continues a save taken during gameplay
- **THEN** Wilhelm, Mateo and the sedan are at their saved positions and facing, the camera view is restored, and fuel, damage, time of day and weather match the save

#### Scenario: Older checkpoint format
- **WHEN** the player continues a save from before workshop autosaves were added
- **THEN** the mission resumes at a valid checkpoint instead of failing

#### Scenario: Prologue scene checkpoint
- **WHEN** the player quits during the Mission 01 therapy scene and continues
- **THEN** the therapy scene plays from its start

#### Scenario: Save from the old Mission 01
- **WHEN** the player continues an unfinished Mission 01 save whose checkpoint names a scene or gameplay step that no longer exists
- **THEN** Mission 01 restarts at its first prologue scene with relationships and flags from the save kept

#### Scenario: Completed Mission 01 from the old story
- **WHEN** the player continues a save in which Mission 01 was already completed
- **THEN** Mission 01 stays completed and no reward is granted again
