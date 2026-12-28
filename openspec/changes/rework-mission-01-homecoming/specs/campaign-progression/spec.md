# Spec Delta

## MODIFIED Requirements

### Requirement: Missions follow prologue, gameplay, epilogue, complete
Every playable mission SHALL start in the prologue phase and advance only in the order prologue, gameplay, epilogue, complete. A prologue SHALL consist of one or more scenes played in the order listed in the mission's runtime data. Each phase SHALL set the visible objective and current checkpoint from the mission's runtime data.

#### Scenario: Prologue finishing starts gameplay
- **WHEN** the last scene of a mission's prologue finishes or is skipped
- **THEN** the phase becomes gameplay, the objective becomes the mission's gameplay objective, and a checkpoint is saved

#### Scenario: Epilogue finishing completes the mission
- **WHEN** a mission's epilogue cinematic finishes or is skipped
- **THEN** the phase becomes complete and a checkpoint is saved

## ADDED Requirements

### Requirement: Prologue scenes skip and save one at a time
Skipping a prologue scene SHALL end only that scene, apply its end state and start the next scene. Starting each prologue scene SHALL save a checkpoint naming that scene.

#### Scenario: Skipping the nightmare
- **WHEN** the player skips the Mission 01 nightmare scene
- **THEN** the therapy scene starts and the saved checkpoint names the therapy scene
